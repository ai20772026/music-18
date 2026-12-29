import SwiftUI

/// Round-robin keeps several liked-song seeds represented, rather than taking
/// every recommendation from whichever network request finished first.
enum HomeSongSuggestionSelection {
    /// Prefer unused seeds; only reuse the previous batch for small libraries.
    static func seeds(from candidates: [Int], avoiding previous: Set<Int>, limit: Int = 3) -> [Int] {
        guard limit > 0 else { return [] }
        var seen = Set<Int>()
        let unique = candidates.filter { seen.insert($0).inserted }
        return Array((unique.filter { !previous.contains($0) } + unique.filter { previous.contains($0) }).prefix(limit))
    }

    static func select(_ groups: [[Track]], excluding excluded: Set<Int>, limit: Int = 36) -> [Track] {
        guard limit > 0 else { return [] }
        var seen = excluded
        var result: [Track] = []
        for index in 0..<(groups.map(\.count).max() ?? 0) {
            for group in groups where group.indices.contains(index) {
                let track = group[index]
                if seen.insert(track.id).inserted { result.append(track) }
                if result.count == limit { return result }
            }
        }
        return result
    }
}

@MainActor
final class HomeSongSuggestionsModel: ObservableObject {
    static let shared = HomeSongSuggestionsModel()

    struct Context: Hashable {
        /// Identifies the signed-in account of any provider; nil when signed out.
        let accountKey: String?
        /// NetEase user ID for play records; other providers read their own session.
        let uid: Int?
        let likedIDs: [Int]

        @MainActor
        static func current(_ account: AccountStore) -> Context {
            let key = account.accountKey
            return .init(accountKey: key, uid: account.authenticatedAccountID,
                         likedIDs: key == nil ? [] : account.likedTrackIDs.sorted())
        }
    }

    @Published private(set) var likedTracks: [Track] = []
    @Published private(set) var songTracks: [Track] = []
    @Published private(set) var artistTracks: [Track] = []
    @Published private(set) var seed: Track?
    @Published private(set) var isLoading = false
    @Published private(set) var hasCompletedLoad = false
    @Published private(set) var likedError: String?
    @Published private(set) var songError: String?
    @Published private(set) var artistError: String?
    private var generation = UUID()
    private var previousSeeds: Set<Int> = []
    private var seedAccountID: String?
    private var hasLoaded = false
    private var fetchedAt: Date?
    private var loadedContext: Context?
    private var requestedContext: Context?

    /// Sidebar navigation reuses the current batch; manual refresh always calls `load`.
    func loadIfNeeded(context: Context, currentTrack: Track?) async {
        // A request started before the liked library arrived cannot produce liked
        // suggestions, so it must not hold back the request that can.
        if isLoading, let requestedContext, requestedContext.accountKey == context.accountKey,
           requestedContext.likedIDs.isEmpty == context.likedIDs.isEmpty { return }
        if loadedContext == context, hasLoaded, let fetchedAt, Date().timeIntervalSince(fetchedAt) < 300 { return }
        await load(context: context, currentTrack: currentTrack)
    }

    func load(context: Context, currentTrack: Track?) async {
        let request = UUID()
        generation = request
        requestedContext = context
        let authentication = MusicProviderContext.shared.authenticationKey
        isLoading = true
        likedError = nil
        songError = nil
        artistError = nil
        // Keep the previous batch visible during a refresh in the same account.
        // Account changes must never display another user's recommendations.
        if seedAccountID != context.accountKey {
            likedTracks = []
            songTracks = []
            artistTracks = []
            seed = nil
            hasLoaded = false
        }
        defer { if generation == request { isLoading = false; hasCompletedLoad = true } }

        if seedAccountID != context.accountKey {
            previousSeeds = []
            seedAccountID = context.accountKey
        }
        let seeds = HomeSongSuggestionSelection.seeds(from: context.likedIDs.shuffled(), avoiding: previousSeeds)
        let provider = MusicProviderContext.shared.current
        let supportsSimilarSongs = provider.supports(.personalizedSuggestions)
        let supportsSimilarArtists = provider.supports(.similarArtists) && provider.supports(.artistDetail)
        async let liked = supportsSimilarSongs ? Self.likedSuggestions(ids: seeds) : (groups: [[Track]](), failed: false)
        async let song = Self.songSuggestions(context: context, currentTrack: currentTrack,
                                              supportsSimilarSongs: supportsSimilarSongs)
        let (likedResult, songResult) = await (liked, song)
        let artistResult = supportsSimilarArtists
            ? await Self.artistSuggestions(seed: songResult.seed, excluding: Set(context.likedIDs))
            : (tracks: [Track](), failed: false)
        guard !Task.isCancelled, generation == request,
              authentication == MusicProviderContext.shared.authenticationKey else { return }
        hasLoaded = !likedResult.failed && !songResult.failed && !artistResult.failed
        loadedContext = context
        fetchedAt = Date()
        if !likedResult.failed { previousSeeds = Set(seeds) }
        likedTracks = HomeSongSuggestionSelection.select(likedResult.groups, excluding: Set(context.likedIDs))
        likedError = likedResult.failed ? String(localized: "推荐加载失败，请重试") : nil
        seed = songResult.seed
        songTracks = HomeSongSuggestionSelection.select([songResult.tracks], excluding: Set([songResult.seed?.id].compactMap { $0 }))
        songError = songResult.failed ? String(localized: "推荐加载失败，请重试") : nil
        artistTracks = HomeSongSuggestionSelection.select([artistResult.tracks],
                                                           excluding: Set(context.likedIDs).union([songResult.seed?.id].compactMap { $0 }))
        artistError = artistResult.failed ? String(localized: "推荐加载失败，请重试") : nil
    }

    private static func likedSuggestions(ids: [Int]) async -> (groups: [[Track]], failed: Bool) {
        guard !ids.isEmpty else { return ([], false) }
        struct IndexedTracks { let index: Int; let tracks: [Track]? }
        return await withTaskGroup(of: IndexedTracks.self) { group in
            for (index, id) in ids.enumerated() {
                group.addTask { IndexedTracks(index: index, tracks: try? await MusicLibrary.similarSongs(id: id, limit: 12)) }
            }
            var results: [Int: [Track]] = [:]
            for await item in group {
                if let tracks = item.tracks { results[item.index] = tracks }
            }
            return (ids.indices.compactMap { results[$0] }, results.isEmpty)
        }
    }

    private static func songSuggestions(context: Context, currentTrack: Track?,
                                        supportsSimilarSongs: Bool) async -> (seed: Track?, tracks: [Track], failed: Bool) {
        var source = currentTrack
        if source == nil, context.accountKey != nil {
            source = try? await MusicLibrary.playRecords(uid: context.uid ?? 0, week: true).first?.song
        }
        if source == nil, let id = context.likedIDs.first {
            source = try? await MusicLibrary.songDetails(ids: [id]).songs.first
        }
        guard let source else { return (nil, [], false) }
        guard supportsSimilarSongs else { return (source, [], false) }
        do {
            return (source, try await MusicLibrary.similarSongs(id: source.id, limit: 12), false)
        } catch {
            return (source, [], true)
        }
    }

    private static func artistSuggestions(seed: Track?, excluding excluded: Set<Int>) async
        -> (tracks: [Track], failed: Bool) {
        guard let artistID = seed?.artists.first?.id else { return ([], false) }
        do {
            let artists = try await MusicLibrary.similarArtists(id: artistID)
            guard !artists.isEmpty else { return ([], false) }
            struct IndexedTracks {
                let index: Int
                let tracks: [Track]?
            }
            let result = await withTaskGroup(of: IndexedTracks.self) { group in
                for (index, artist) in artists.prefix(3).enumerated() {
                    group.addTask {
                        IndexedTracks(index: index, tracks: try? await MusicLibrary.artist(id: artist.id).hotSongs)
                    }
                }
                var tracksByIndex: [Int: [Track]] = [:]
                for await item in group {
                    if let tracks = item.tracks { tracksByIndex[item.index] = tracks }
                }
                return artists.indices.prefix(3).compactMap { tracksByIndex[$0] }
            }
            return (HomeSongSuggestionSelection.select(result, excluding: excluded, limit: 24),
                    result.isEmpty)
        } catch {
            return ([], true)
        }
    }
}
