import Combine
import Foundation

/// One enabled platform's recommendations on the aggregated home page.
@MainActor
final class AggregateProviderHome: ObservableObject, Identifiable {
    /// The user ID of a platform browsed without an account.
    nonisolated static let guestID = "guest"
    let provider: MusicProvider
    let userID: String
    /// Personal modules (daily songs, radars) need an account.
    var isSignedIn: Bool { userID != Self.guestID }
    nonisolated let id: String
    let discovery = HomeDiscoveryModel()
    let suggestions = HomeSongSuggestionsModel()
    @Published private(set) var daily: [Track] = []
    @Published private(set) var radars: [RadarPlaylist] = []
    @Published private(set) var isLoadingDaily = false
    /// Parts of the featured row that have answered once, successfully or not.
    @Published private(set) var settledParts: Set<FeaturedPart> = []
    enum FeaturedPart { case daily, radars }
    @Published private(set) var dailyError: String?
    private let dailyGate = PanelRefreshGate()
    private let radarGate = PanelRefreshGate()
    @Published private(set) var albums: [AlbumSummary] = []
    @Published private(set) var artists: [ArtistSummary] = []
    @Published private(set) var isLoadingCatalog = false
    @Published private(set) var didLoadCatalog = false
    @Published private(set) var catalogError: String?
    private let catalogGate = PanelRefreshGate()
    @Published private(set) var scenes: [QishuiListeningScene] = []
    /// Until the first answer, successful or not. The last known modes show meanwhile.
    @Published private(set) var isLoadingScenes: Bool
    @Published private(set) var scenesError: String?
    private let scenesGate = PanelRefreshGate()

    init(provider: MusicProvider, userID: String) {
        self.provider = provider
        self.userID = userID
        id = "\(provider.rawValue):\(userID)"
        let saved = provider.homeModules.contains(.scenes) ? QishuiSceneCache.load(userID: userID) : []
        scenes = saved
        isLoadingScenes = saved.isEmpty
        if SettingsManager.shared.homeSnapshotCacheEnabled {
            let cacheKey = id
            Task { @MainActor [weak self] in
                let snapshot = await Task.detached(priority: .userInitiated) {
                    HomeSnapshotCache.load(key: cacheKey)
                }.value
                guard let self, let snapshot else { return }
                if self.daily.isEmpty { self.daily = snapshot.daily }
                if self.radars.isEmpty { self.radars = snapshot.radars }
                if self.albums.isEmpty { self.albums = snapshot.albums.map(\.model) }
                if self.artists.isEmpty { self.artists = snapshot.artists.map(\.model) }
                self.discovery.hydrateSnapshot(playlists: snapshot.discoveryPlaylists, songs: snapshot.discoverySongs)
            }
        }
    }

    var dailyTitle: String { Self.dailyTitle(of: provider) }

    /// Bodian calls its daily songs 「潮趣日推」.
    nonisolated static func dailyTitle(of provider: MusicProvider) -> String {
        provider.homeDailyTitle
    }

    /// A module's playlists, without the one the daily card already plays.
    func playlists(in slot: HomeDiscoverySlot) -> [PlaylistSummary] {
        guard case .playlists(let items) = discovery.contents[slot] else { return [] }
        let feed = provider.platform as? any PlatformHomeFeed
        return items.filter { feed?.isDailyPlaylist($0.id) != true }
    }

    /// The platform's playlist shelves, personal ones first.
    var featuredPlaylists: [PlaylistSummary] { featuredSlots.flatMap(playlists) }

    private var featuredSlots: [HomeDiscoverySlot] {
        provider.homeDiscoverySlots.filter { !provider.showsSongRows($0) && $0 != .radios }
    }

    /// Not cancelled by the page that asked for it: a page that restarts its load
    /// while the accounts settle would otherwise drop requests already under way,
    /// and the gates would turn the second attempt away.
    func load(force: Bool) async {
        // Every request below reads this platform as the current one.
        await MusicProviderContext.scope(provider) {
            await Task {
                async let songs: Void = loadDaily(force: force)
                async let shelves: Void = discovery.load(loggedIn: isSignedIn, force: force)
                async let similar: Void = loadSuggestions(force: force)
                async let radar: Void = loadRadars(force: force)
                async let catalog: Void = loadCatalog(force: force)
                async let modes: Void = loadScenes(force: force)
                _ = await (songs, shelves, similar, radar, catalog, modes)
            }.value
        }
        persistHomeSnapshotIfNeeded()
    }

    private func persistHomeSnapshotIfNeeded() {
        guard SettingsManager.shared.homeSnapshotCacheEnabled else { return }
        let disc = discovery.exportSnapshot()
        guard !daily.isEmpty || !radars.isEmpty || !albums.isEmpty || !artists.isEmpty
                || !disc.playlists.isEmpty || !disc.songs.isEmpty else { return }
        let snapshot = HomeSnapshotCache.Snapshot(
            daily: Array(daily.prefix(40)),
            radars: Array(radars.prefix(12)),
            albums: albums.prefix(24).map(HomeSnapshotCache.CachedAlbum.init),
            artists: artists.prefix(100).map(HomeSnapshotCache.CachedArtist.init),
            discoveryPlaylists: disc.playlists,
            discoverySongs: disc.songs,
            savedAt: Date()
        )
        HomeSnapshotCache.save(snapshot, key: id)
    }

    var awaitsDaily: Bool {
        isSignedIn && provider.supports(.dailySongs) && daily.isEmpty && !settledParts.contains(.daily)
    }
    var awaitsRadars: Bool {
        isSignedIn && provider.supports(.radarPlaylists) && radars.isEmpty && !settledParts.contains(.radars)
    }
    /// Whether playlists for the featured row may still arrive.
    var awaitsFeaturedPlaylists: Bool {
        featuredSlots.contains { discovery.contents[$0] == nil && discovery.loadingSlots.contains($0) }
    }

    private func loadDaily(force: Bool) async {
        guard isSignedIn, provider.supports(.dailySongs) else { return }
        let key = "\(MusicProviderContext.shared.authenticationKey ?? ""):\(SidebarResources.dailyPeriod())"
        guard let ticket = dailyGate.begin(key: key, lifetime: 1800, force: force) else { return }
        isLoadingDaily = true
        var success = false
        defer {
            if dailyGate.isCurrent(ticket) { isLoadingDaily = false; settledParts.insert(.daily) }
            dailyGate.finish(ticket, success: success)
        }
        do {
            let tracks = try await MusicLibrary.dailyRecommendSongs()
            guard dailyGate.accepts(ticket) else { return }
            daily = tracks
            dailyError = nil
            success = true
        } catch {
            guard dailyGate.accepts(ticket) else { return }
            dailyError = error.localizedDescription
        }
    }

    func loadCatalog(force: Bool) async {
        await MusicProviderContext.scope(provider) {
            await loadCatalogInProviderScope(force: force)
        }
    }

    private func loadCatalogInProviderScope(force: Bool) async {
        guard provider.supports(.newAlbums) || provider.supports(.topArtists),
              let ticket = catalogGate.begin(key: MusicProviderContext.shared.authenticationKey ?? "", lifetime: 1800, force: force) else { return }
        var success = false
        isLoadingCatalog = true
        defer {
            if catalogGate.isCurrent(ticket) {
                isLoadingCatalog = false
                didLoadCatalog = true
            }
            catalogGate.finish(ticket, success: success)
        }
        let provider = provider
        async let newAlbums = provider.supports(.newAlbums) ? try? await MusicLibrary.newAlbums(limit: 30) : []
        async let topArtists = provider.supports(.topArtists) ? try? await MusicLibrary.topArtists(limit: 100) : []
        let (freshAlbums, freshArtists) = await (newAlbums, topArtists)
        guard catalogGate.accepts(ticket) else { return }
        // A failed half keeps its previous content and is asked again next time.
        if let freshAlbums { albums = freshAlbums }
        if let freshArtists { artists = freshArtists }
        catalogError = provider.supports(.topArtists) && freshArtists == nil
            ? String(localized: "推荐歌手加载失败，请重试")
            : nil
        success = freshAlbums != nil && freshArtists != nil
    }

    private func loadScenes(force: Bool) async {
        guard provider.homeModules.contains(.scenes),
              let feed = provider.platform as? any PlatformQishuiFeed,
              let ticket = scenesGate.begin(key: MusicProviderContext.shared.authenticationKey ?? "", lifetime: 900, force: force) else {
            if provider.homeModules.contains(.scenes) { isLoadingScenes = false }
            return
        }
        isLoadingScenes = scenes.isEmpty
        var success = false
        defer {
            if scenesGate.isCurrent(ticket) { isLoadingScenes = false }
            scenesGate.finish(ticket, success: success)
        }
        do {
            let fresh = try await feed.listeningScenes()
            guard scenesGate.accepts(ticket) else { return }
            scenesError = nil
            if fresh != scenes {
                scenes = fresh
                QishuiSceneCache.save(fresh, userID: userID)
            }
            success = true
        } catch {
            scenesError = error.localizedDescription
        }
    }

    func replaceDaily(_ rejected: Track, with replacement: Track) {
        daily.replaceRecommendation(rejected, with: replacement)
    }

    /// Song modules the featured row does not already cover.
    var songSlots: [HomeDiscoverySlot] {
        var shown = [Set(daily.map(\.id))]
        return provider.homeDiscoverySlots.filter { slot in
            // A block that is not a home module of its own (QQ's trending feed is its 「猜你喜欢」 card).
            guard provider.showsSongRows(slot), provider.homeModules.contains(.discovery(slot)) else { return false }
            guard case .songs(let tracks) = discovery.contents[slot] else { return true }
            let ids = Set(tracks.map(\.id))
            guard !Self.repeats(ids, of: shown) else { return false }
            shown.append(ids)
            return true
        }
    }

    /// Whether at least half of a module was already offered by one before it.
    nonisolated static func repeats(_ ids: Set<Int>, of shown: [Set<Int>]) -> Bool {
        !ids.isEmpty && shown.contains { $0.intersection(ids).count * 2 >= ids.count }
    }

    /// Playlist shelves without the cards in the featured row or an earlier shelf.
    func playlistShelves(excluding featured: Set<Int>) -> [(slot: HomeDiscoverySlot, playlists: [PlaylistSummary])] {
        var seen = featured
        return provider.homeDiscoverySlots.compactMap { slot in
            guard !provider.showsSongRows(slot) else { return nil }
            let fresh = playlists(in: slot).filter { seen.insert($0.id).inserted }
            return fresh.isEmpty ? nil : (slot, fresh)
        }
    }

    private func loadRadars(force: Bool) async {
        guard isSignedIn, provider.supports(.radarPlaylists),
              let ticket = radarGate.begin(key: MusicProviderContext.shared.authenticationKey ?? "", lifetime: 900, force: force) else { return }
        var success = false
        defer {
            if radarGate.isCurrent(ticket) { settledParts.insert(.radars) }
            radarGate.finish(ticket, success: success)
        }
        guard let fresh = try? await MusicLibrary.radarPlaylists(), radarGate.accepts(ticket) else { return }
        radars = fresh
        success = true
    }

    func loadSuggestions(force: Bool) async {
        guard isSignedIn,
              provider.supports(.personalizedSuggestions)
                || (provider.supports(.similarArtists) && provider.supports(.artistDetail)) else { return }
        let liked = AggregateMode.shared.likedIDs(of: provider)
        let current = PlayerService.shared.currentTrack.flatMap { $0.provider == provider ? $0 : nil }
        guard !liked.isEmpty || current != nil else { return }
        let context = HomeSongSuggestionsModel.Context(accountKey: id, uid: Int(userID), likedIDs: liked.sorted())
        await MusicProviderContext.scope(provider) {
            if force { await suggestions.load(context: context, currentTrack: current) }
            else { await suggestions.loadIfNeeded(context: context, currentTrack: current) }
        }
    }
}

/// What a featured card opens.
enum AggregateFeatureAction: Hashable {
    case open(Destination)
    case fm(MusicProvider)
    case qqScene
    case qishuiScene(QishuiListeningScene)
}

struct AggregateFeature: Identifiable, Equatable {
    let id: String
    let provider: MusicProvider
    let coverURL: URL?
    let headline: String
    let caption: String
    let detail: String
    let action: AggregateFeatureAction
    /// Songs behind the card, when they are already loaded.
    var tracks: [Track] = []

    var playlistID: Int? {
        switch action {
        case .open(.playlist(let id)), .open(.radarPlaylist(let id)): return id
        default: return nil
        }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.provider == rhs.provider && lhs.coverURL == rhs.coverURL
            && lhs.headline == rhs.headline && lhs.caption == rhs.caption && lhs.detail == rhs.detail
            && lhs.action == rhs.action && lhs.tracks.map(\.id) == rhs.tracks.map(\.id)
    }
}

/// A place in the featured row: its card, or where one is about to arrive.
enum AggregateFeatureSlot: Identifiable, Equatable {
    case card(AggregateFeature)
    case placeholder(id: String)

    var id: String {
        switch self {
        case .card(let feature): return feature.id
        case .placeholder(let id): return "placeholder:" + id
        }
    }

    var feature: AggregateFeature? { if case .card(let feature) = self { return feature } else { return nil } }
}

enum HomeRecommendationPage: Hashable {
    case recommendation
}

enum HomeRecommendationModuleType: Hashable {
    case dailyRecommendation
    case personalizedPlayback
    case listeningMode
    case radio
    case similarSongs
    case similarArtists
}

enum HomeRecommendationAction: Hashable {
    case openPage(Destination)
    case playQueue
    case playPlaylist(id: Int, title: String)
    case startHeartbeat(MusicProvider)
    case startPersonalFM(MusicProvider)
    case startQQScene
    case playQishuiScene(QishuiListeningScene)
}

enum HomeRecommendationPlaybackMethod: Hashable {
    case nativeQueue
    case nativePlatformStream
    case navigation
}

enum HomeRecommendationClickBehavior: Hashable {
    case play
    case navigate
}

enum HomeRecommendationDataSource: Hashable {
    case platformAPI(String)
}

enum HomeRecommendationLoadState: Equatable {
    case loading
    case ready
    case empty
    case failed(String)
}

enum HomeRecommendationPlaybackState: Equatable {
    case idle
    case loading
    case playing
    case failed(String)
}

struct HomeRecommendationCard: Identifiable, Equatable {
    let id: String
    let platform: MusicProvider
    let page: HomeRecommendationPage
    let moduleType: HomeRecommendationModuleType
    let title: String
    let subtitle: String
    let cover: URL?
    let action: HomeRecommendationAction
    let dataSource: HomeRecommendationDataSource
    var loadState: HomeRecommendationLoadState = .ready
    var tracks: [Track] = []

    var clickBehavior: HomeRecommendationClickBehavior {
        if case .openPage = action { return .navigate }
        return .play
    }

    var playbackMethod: HomeRecommendationPlaybackMethod {
        switch action {
        case .openPage: .navigation
        case .playQueue, .playPlaylist, .startHeartbeat: .nativeQueue
        case .startPersonalFM, .startQQScene, .playQishuiScene: .nativePlatformStream
        }
    }

    var destination: Destination? {
        guard case .openPage(let destination) = action else { return nil }
        return destination
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.platform == rhs.platform && lhs.page == rhs.page
            && lhs.moduleType == rhs.moduleType && lhs.title == rhs.title && lhs.subtitle == rhs.subtitle
            && lhs.cover == rhs.cover && lhs.action == rhs.action && lhs.dataSource == rhs.dataSource
            && lhs.loadState == rhs.loadState && lhs.tracks.map(\.id) == rhs.tracks.map(\.id)
    }
}

@MainActor
final class AggregateHomeModel: ObservableObject {
    static let shared = AggregateHomeModel()
    @Published private(set) var homes: [AggregateProviderHome] = []
    private var observations: [String: AnyCancellable] = [:]
    private var cachedFeatureSlots: [AggregateFeatureSlot]?
    private var libraryObservation: AnyCancellable?

    private init() {
        // A card may borrow its cover from the account's playlists, which arrive after the page.
        libraryObservation = AggregateMode.shared.$libraries.dropFirst()
            .map { $0.mapValues { $0.playlists.lazy.compactMap(\.coverURL).first } }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.cachedFeatureSlots = nil
                self?.objectWillChange.send()
            }
    }

    /// Keeps each platform's loaded page; a changed account starts over.
    func sync() {
        let mode = AggregateMode.shared
        let next = mode.browsingProviders.map { provider -> AggregateProviderHome in
            let userID = mode.userID(of: provider) ?? AggregateProviderHome.guestID
            return homes.first { $0.provider == provider && $0.userID == userID }
                ?? AggregateProviderHome(provider: provider, userID: userID)
        }
        guard next.map(\.id) != homes.map(\.id) else { return }
        cachedFeatureSlots = nil
        homes = next
        let ids = Set(next.map(\.id))
        observations = observations.filter { ids.contains($0.key) }
        for home in next where observations[home.id] == nil {
            // Several slots finish together; redraw the page once for each burst.
            observations[home.id] = Publishers.Merge3(home.objectWillChange, home.discovery.objectWillChange,
                                                      home.suggestions.objectWillChange)
                .throttle(for: .milliseconds(120), scheduler: DispatchQueue.main, latest: true)
                .sink { [weak self] _ in
                    self?.cachedFeatureSlots = nil
                    self?.objectWillChange.send()
                }
        }
    }

    func home(of provider: MusicProvider) -> AggregateProviderHome? { homes.first { $0.provider == provider } }

    func recommendationCards(for home: AggregateProviderHome) -> [HomeRecommendationCard] {
        let provider = home.provider
        var cards: [HomeRecommendationCard] = []
        if !home.daily.isEmpty {
            cards.append(HomeRecommendationCard(
                id: "daily:\(home.id)", platform: provider, page: .recommendation,
                moduleType: .dailyRecommendation, title: home.dailyTitle,
                subtitle: String(localized: "查看平台每日推荐"),
                cover: home.daily.first?.album.picUrl?.resizedImageURL(512),
                action: .openPage(.aggregate(.daily(provider))),
                dataSource: .platformAPI("recommendations.getDailySongs"),
                tracks: home.daily
            ))
        }

        if home.isSignedIn, provider.supports(.intelligenceList),
           !AggregateMode.shared.likedIDs(of: provider).isEmpty,
           AggregateMode.shared.playlists(of: provider).contains(where: \.isLikedSongsList) {
            cards.append(HomeRecommendationCard(
                id: "heartbeat:\(home.id)", platform: provider, page: .recommendation,
                moduleType: .personalizedPlayback, title: String(localized: "心动模式"),
                subtitle: String(localized: "从喜欢的歌曲生成平台推荐"),
                cover: AggregateMode.shared.playlists(of: provider)
                    .first(where: \.isLikedSongsList)?.coverURL?.resizedImageURL(512),
                action: .startHeartbeat(provider),
                dataSource: .platformAPI("recommendations.getIntelligenceList")
            ))
        }

        switch provider.homeContinuousMix {
        case .scenes where provider == .qishui:
            let scenes = QishuiListeningScene.preferences
                + home.scenes.filter { scene in
                    !QishuiListeningScene.preferences.contains(where: { $0.id == scene.id })
                }
            cards.append(contentsOf: scenes.map { scene in
                HomeRecommendationCard(
                    id: "scene:\(home.id):\(scene.id)", platform: provider, page: .recommendation,
                    moduleType: .listeningMode, title: scene.title,
                    subtitle: String(localized: "平台听歌模式"),
                    cover: home.suggestions.seed?.album.picUrl?.resizedImageURL(512),
                    action: .playQishuiScene(scene),
                    dataSource: .platformAPI("coda.home.getSceneFeed")
                )
            })
        case .scenes, nil:
            break
        case .guessYouLike where home.isSignedIn:
            cards.append(HomeRecommendationCard(
                id: "mix:\(home.id)", platform: provider, page: .recommendation,
                moduleType: .personalizedPlayback, title: String(localized: "猜你喜欢"),
                subtitle: String(localized: "平台个性化连续推荐"),
                cover: home.suggestions.seed?.album.picUrl?.resizedImageURL(512),
                action: .startQQScene,
                dataSource: .platformAPI("recommendations.getPersonalFm")
            ))
        case .personalFM where home.isSignedIn:
            cards.append(HomeRecommendationCard(
                id: "mix:\(home.id)", platform: provider, page: .recommendation,
                moduleType: .personalizedPlayback,
                title: provider == .netease ? String(localized: "私人漫游") : String(localized: "私人 FM"),
                subtitle: String(localized: "平台个性化连续推荐"),
                cover: home.suggestions.seed?.album.picUrl?.resizedImageURL(512),
                action: .startPersonalFM(provider),
                dataSource: .platformAPI("recommendations.getPersonalFm")
            ))
        case .guessYouLike, .personalFM:
            break
        }

        if provider.homeDiscoverySlots.contains(.radios),
           case .playlists(let radios) = home.discovery.contents[.radios] {
            cards.append(contentsOf: radios.map { radio in
                HomeRecommendationCard(
                    id: "radio:\(home.id):\(radio.id)", platform: provider, page: .recommendation,
                    moduleType: .radio, title: radio.name,
                    subtitle: radio.copywriter ?? provider.name,
                    cover: radio.coverURL?.resizedImageURL(512),
                    action: .playPlaylist(id: radio.id, title: radio.name),
                    dataSource: .platformAPI("coda.home.getHomeFeed:radios")
                )
            })
        }

        for slot in home.songSlots {
            guard case .songs(let tracks) = home.discovery.contents[slot], !tracks.isEmpty else { continue }
            cards.append(HomeRecommendationCard(
                id: "feed:\(home.id):\(slot.rawValue)", platform: provider, page: .recommendation,
                moduleType: .personalizedPlayback, title: provider.homeTitle(for: slot),
                subtitle: String(localized: "平台个性化推荐"),
                cover: tracks.first?.album.picUrl?.resizedImageURL(512),
                action: .playQueue,
                dataSource: .platformAPI("coda.home.getHomeFeed:\(slot.rawValue)"),
                tracks: tracks
            ))
        }

        if !home.suggestions.songTracks.isEmpty {
            cards.append(HomeRecommendationCard(
                id: "similar-songs:\(home.id)", platform: provider, page: .recommendation,
                moduleType: .similarSongs, title: String(localized: "相似歌曲"),
                subtitle: String(localized: "根据你的听歌偏好推荐"),
                cover: home.suggestions.songTracks.first?.album.picUrl?.resizedImageURL(512),
                action: .playQueue,
                dataSource: .platformAPI("catalog.getSimilarSongs"),
                tracks: home.suggestions.songTracks
            ))
        }

        if !home.suggestions.artistTracks.isEmpty {
            cards.append(HomeRecommendationCard(
                id: "similar-artists:\(home.id)", platform: provider, page: .recommendation,
                moduleType: .similarArtists, title: String(localized: "相似艺人"),
                subtitle: String(localized: "播放相似艺人的热门歌曲"),
                cover: home.suggestions.artistTracks.first?.album.picUrl?.resizedImageURL(512),
                action: .playQueue,
                dataSource: .platformAPI("catalog.getSimilarArtists+catalog.getArtistDetail"),
                tracks: home.suggestions.artistTracks
            ))
        }
        return cards
    }

    func load(force: Bool) async {
        sync()
        await withTaskGroup(of: Void.self) { group in
            for home in homes { group.addTask { await home.load(force: force) } }
        }
    }

    /// Cards take turns by platform, so every platform appears near the start of the row.
    /// Cards still loading keep their place, so nothing moves as they arrive.
    var featureSlots: [AggregateFeatureSlot] {
        if let cachedFeatureSlots { return cachedFeatureSlots }
        let groups = homes.map(featureSlots)
        let slots = (0..<(groups.map(\.count).max() ?? 0)).flatMap { index in
            groups.compactMap { $0.indices.contains(index) ? $0[index] : nil }
        }
        cachedFeatureSlots = slots
        return slots
    }

    private func featureSlots(of home: AggregateProviderHome) -> [AggregateFeatureSlot] {
        let provider = home.provider
        var mixes: [AggregateFeature] = []
        // Neither card has artwork of its own: the daily songs lend theirs, and the
        // continuous mix takes another album's, so the two never look alike.
        var seenCovers = Set<String>()
        let dailyCovers = home.daily.compactMap(\.album.picUrl).filter { !$0.isEmpty && seenCovers.insert($0).inserted }
        let dailyCover = dailyCovers.first?.resizedImageURL(512)
        // Playlists past the fourth have no card of their own in this row.
        let continuousCover = (dailyCovers.dropFirst().first ?? home.featuredPlaylists.dropFirst(4).first?.coverURL
            ?? dailyCovers.first ?? home.featuredPlaylists.first?.coverURL
            // Qishui recommends neither songs nor playlists here; use the account's own.
            ?? AggregateMode.shared.playlists(of: provider).lazy.compactMap(\.coverURL).first)?.resizedImageURL(512)
        if !home.daily.isEmpty {
            mixes.append(.init(id: "daily:\(home.id)", provider: provider, coverURL: dailyCover,
                               headline: home.dailyTitle, caption: String(localized: "专属推荐"),
                               detail: Self.artists(in: home.daily),
                               action: .open(.aggregate(.daily(provider))), tracks: home.daily))
        }
        // Continuous recommendations follow the account's taste.
        switch home.isSignedIn ? provider.homeContinuousMix : nil {
        case .scenes:
            mixes.append(.init(id: "scene:\(home.id)", provider: provider, coverURL: continuousCover,
                               headline: String(localized: "汽水推荐"), caption: String(localized: "连续推荐"),
                               detail: String(localized: "根据你的口味，一首接一首"),
                               action: .qishuiScene(.defaultRecommendation)))
        case .guessYouLike:
            mixes.append(.init(id: "fm:\(home.id)", provider: provider, coverURL: continuousCover,
                               headline: String(localized: "猜你喜欢"), caption: String(localized: "连续推荐"),
                               detail: String(localized: "根据你的口味，一首接一首"), action: .qqScene))
        case .personalFM:
            mixes.append(.init(id: "fm:\(home.id)", provider: provider, coverURL: continuousCover,
                               headline: String(localized: "私人漫游"), caption: String(localized: "连续推荐"),
                               detail: String(localized: "根据你的口味，一首接一首"), action: .fm(provider)))
        case nil: break
        }
        var covers = home.radars.prefix(3).map { radar in
            AggregateFeature(id: "radar:\(radar.id)", provider: provider,
                             coverURL: radar.coverURL?.resizedImageURL(512), headline: radar.title,
                             caption: String(localized: "专属雷达"),
                             detail: radar.subtitle ?? String(localized: "为你推荐的专属雷达"),
                             action: .open(.radarPlaylist(radar.id)))
        }
        let known = Set(home.radars.map(\.id))
        covers += home.featuredPlaylists.filter { !known.contains($0.id) }.prefix(max(0, 4 - covers.count)).map { playlist in
            AggregateFeature(id: "playlist:\(playlist.id)", provider: provider,
                             coverURL: playlist.coverURL?.resizedImageURL(512), headline: playlist.name,
                             caption: String(localized: "推荐歌单"),
                             detail: playlist.copywriter ?? playlist.creator?.nickname ?? provider.name,
                             action: .open(.playlist(playlist.id)))
        }
        var mixSlots = mixes.map(AggregateFeatureSlot.card)
        if home.awaitsDaily { mixSlots.insert(.placeholder(id: "daily:\(home.id)"), at: 0) }
        // Radars come before playlists: until they answer, no cover has a settled place.
        var coverSlots = home.awaitsRadars ? [] : covers.map(AggregateFeatureSlot.card)
        if home.awaitsRadars || home.awaitsFeaturedPlaylists {
            for index in coverSlots.count..<max(coverSlots.count, 4) {
                coverSlots.append(.placeholder(id: "cover\(index):\(home.id)"))
            }
        }
        // Recommended songs, playlist, recommended songs, playlist…
        var result: [AggregateFeatureSlot] = []
        for index in 0..<max(mixSlots.count, coverSlots.count) {
            if mixSlots.indices.contains(index) { result.append(mixSlots[index]) }
            if coverSlots.indices.contains(index) { result.append(coverSlots[index]) }
        }
        return result
    }

    static func artists(in tracks: [Track], limit: Int = 6) -> String {
        var seen = Set<String>()
        let names = tracks.flatMap { $0.artists.map(\.name) }
            .flatMap { $0.components(separatedBy: " / ") }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
        guard names.count > limit else { return names.joined(separator: "、") }
        return String(localized: "\(names.prefix(limit).joined(separator: "、"))以及其他")
    }
}
