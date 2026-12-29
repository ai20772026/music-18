import SwiftUI

struct IOSAggregateRecommendationPage: View {
    @ObservedObject var model: AggregateHomeModel
    @ObservedObject private var mode = AggregateMode.shared
    @Environment(\.colorScheme) private var colorScheme
    private var phoneLayout = PhonePageLayout()

    init(model: AggregateHomeModel) {
        self.model = model
    }

    private var cardsByProvider: [MusicProvider: [HomeRecommendationCard]] {
        Dictionary(grouping: model.homes.flatMap { model.recommendationCards(for: $0) }, by: \.platform)
    }

    var body: some View {
        ScenePreservingScrollView {
            VStack(alignment: .leading, spacing: HomeLayout.sectionSpacing) {
                AppTabRootTitleHeader(pageGapBelow: HomeLayout.sectionSpacing + 8)
                LazyVStack(alignment: .leading, spacing: HomeLayout.sectionSpacing) {
                    if mode.browsingProviders.isEmpty {
                        EmptyStateView(
                            icon: "square.stack.3d.up.slash",
                            title: "还没有启用的平台",
                            subtitle: "启用音乐平台后，这里会显示平台实际提供的个性化播放功能"
                        )
                        .frame(maxWidth: .infinity, minHeight: 280)
                    } else {
                        ForEach(model.homes) { home in
                            IOSProviderRecommendationCard(
                                home: home,
                                cards: cardsByProvider[home.provider] ?? []
                            )
                        }
                    }
                    PlayerClearanceSpacer()
                }
                .padding(.horizontal, phoneLayout.contentInset)
            }
            .pageHeaderTopPadding(phoneLayout.contentInset - 8)
            .appTabRootTitleLift(pageTopPadding: phoneLayout.contentInset - 8)
            .padding(.bottom, phoneLayout.contentInset - 8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .environment(\.denseTrackRows, true)
        .environment(\.isRecommendationSurface, true)
        .background(CustomBackgroundPageSurface(fallback: Theme.LikedMusic.background(colorScheme), clearsOnMac: false))
        .onAppear { model.sync() }
    }
}

private struct IOSProviderRecommendationCard: View {
    let home: AggregateProviderHome
    let cards: [HomeRecommendationCard]

    @Environment(\.openDestination) private var openDestination
    @ObservedObject private var player = PlayerService.shared
    @State private var loadingActionID: String?
    @State private var actionErrors: [String: String] = [:]

    private var provider: MusicProvider { home.provider }

    private var loadingSongSlots: [HomeDiscoverySlot] {
        provider.homeDiscoverySlots.filter {
            provider.showsSongRows($0) && provider.homeModules.contains(.discovery($0))
        }
    }

    private var isLoadingRecommendations: Bool {
        let isLoadingDaily = home.awaitsDaily || home.isLoadingDaily
        let isLoadingFeed = home.discovery.isLoading
            && loadingSongSlots.contains { home.discovery.loadingSlots.contains($0) }
        let isLoadingScenes = provider.homeModules.contains(.scenes) && home.isLoadingScenes
        return isLoadingDaily || isLoadingFeed || isLoadingScenes || home.suggestions.isLoading
    }

    private var recommendationError: String? {
        if let error = home.dailyError { return error }
        if !home.discovery.failedSlots.isDisjoint(with: loadingSongSlots) {
            return String(localized: "平台推荐加载失败，请重试")
        }
        if let error = home.suggestions.songError { return error }
        if let error = home.suggestions.artistError { return error }
        if provider.homeModules.contains(.scenes), let error = home.scenesError { return error }
        return nil
    }

    private var listeningModes: [HomeRecommendationCard] {
        cards.filter { $0.moduleType == .listeningMode }
    }

    private var otherFeatures: [HomeRecommendationCard] {
        cards.filter { $0.moduleType != .listeningMode }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.control) {
            Text(provider.name)
                .font(Theme.Typography.cardTitle)
                .lineLimit(1)

            if cards.isEmpty {
                if isLoadingRecommendations {
                    skeletons
                } else if let error = recommendationError {
                    retryState(error)
                } else {
                    Text("平台暂未提供可用的个性化播放功能")
                        .font(Theme.Typography.secondary)
                        .foregroundStyle(.white.opacity(0.82))
                        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                }
            } else {
                if !listeningModes.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.small) {
                        Text("听歌模式")
                            .font(Theme.Typography.secondary.weight(.semibold))
                        featureGrid(listeningModes)
                    }
                }
                if !otherFeatures.isEmpty {
                    featureGrid(otherFeatures)
                }
                if let error = recommendationError {
                    retryButton(error)
                }
            }
        }
        .padding(Theme.Spacing.component)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
        .background {
            GeometryReader { proxy in
                MusicAccountCardBackground(style: .flowing(provider), size: proxy.size)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.cover, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.cover, style: .continuous)
                .strokeBorder(.white.opacity(0.28), lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("recommendation-provider-\(provider.rawValue)")
    }

    private func featureGrid(_ features: [HomeRecommendationCard]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                  spacing: Theme.Spacing.small) {
            ForEach(features) { card in recommendationCard(card) }
        }
    }

    private var skeletons: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                  spacing: Theme.Spacing.small) {
            ForEach(0..<4, id: \.self) { _ in
                SkeletonView(cornerRadius: Theme.Radius.standard)
                    .frame(height: 76)
            }
        }
        .accessibilityLabel("正在加载推荐")
    }

    private func retryState(_ error: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            Text(error)
                .font(Theme.Typography.secondary)
                .foregroundStyle(.white.opacity(0.82))
            retryButton(error)
        }
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
    }

    private func retryButton(_ error: String) -> some View {
        Button {
            Task { await home.load(force: true) }
        } label: {
            Label("重试", systemImage: "arrow.clockwise")
                .font(Theme.Typography.caption.weight(.medium))
                .foregroundStyle(.white)
                .padding(.vertical, Theme.Spacing.tight)
        }
        .accessibilityLabel("重试\(provider.name)推荐：\(error)")
    }

    private func recommendationCard(_ card: HomeRecommendationCard) -> some View {
        Button {
            activate(card)
        } label: {
            HStack(spacing: Theme.Spacing.small) {
                CachedAsyncImage(url: card.cover, animated: false) {
                    ZStack {
                        Color.white.opacity(0.16)
                        PlatformMark(provider: provider, size: 22)
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))

                VStack(alignment: .leading, spacing: Theme.Spacing.micro) {
                    Text(card.title)
                        .font(Theme.Typography.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(actionErrors[card.id] ?? card.subtitle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(.white.opacity(0.76))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                trailingState(for: card)
            }
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.small)
            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: Theme.Radius.standard))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.standard)
                    .strokeBorder(.white.opacity(0.16), lineWidth: 0.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.standard))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(provider.name)，\(card.title)，\(card.subtitle)")
    }

    @ViewBuilder
    private func trailingState(for card: HomeRecommendationCard) -> some View {
        switch playbackState(for: card) {
        case .loading:
            ProgressView()
                .controlSize(.small)
                .tint(.white)
        case .failed:
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(.white)
        case .playing:
            Image(systemName: "speaker.wave.2.fill")
                .foregroundStyle(.white)
        case .idle:
            Image(systemName: card.clickBehavior == .navigate ? "chevron.right" : "play.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
        }
    }

    private func playbackState(for card: HomeRecommendationCard) -> HomeRecommendationPlaybackState {
        if let error = actionErrors[card.id] { return .failed(error) }
        if loadingActionID == card.id || isLoading(card) { return .loading }
        if isPlaying(card) { return .playing }
        switch card.loadState {
        case .loading: return .loading
        case .failed(let error): return .failed(error)
        case .ready, .empty: return .idle
        }
    }

    private func isLoading(_ card: HomeRecommendationCard) -> Bool {
        guard player.showsPlaybackLoading else { return card.loadState == .loading }
        switch card.action {
        case .startHeartbeat:
            return false
        case .startPersonalFM(let provider):
            return MusicProviderContext.shared.fmProvider == provider
        case .startQQScene:
            return MusicProviderContext.shared.fmProvider == .qq
        case .playQishuiScene(let scene):
            return player.pendingQishuiScene == scene
        default:
            return card.loadState == .loading
        }
    }

    private func isPlaying(_ card: HomeRecommendationCard) -> Bool {
        guard player.isPlaying, let current = player.currentTrack else { return false }
        if card.tracks.contains(where: { $0.id == current.id }) { return true }
        switch card.action {
        case .startHeartbeat(let provider):
            return current.provider == provider && player.activePlaylist?.id == "builtin:heartbeat"
        case .startPersonalFM(let provider):
            return current.provider == provider && MusicProviderContext.shared.fmProvider == provider
        case .startQQScene:
            return current.provider == .qq && MusicProviderContext.shared.fmProvider == .qq
        case .playQishuiScene(let scene):
            guard let feed = player.source.qishuiFeed, case .scene(let active) = feed.kind else { return false }
            return active == scene
        case .openPage, .playQueue, .playPlaylist:
            return false
        }
    }

    private func activate(_ card: HomeRecommendationCard) {
        actionErrors[card.id] = nil
        switch card.action {
        case .openPage(let destination):
            openDestination(destination)
        case .playQueue:
            player.play(tracks: card.tracks, source: .none, isRecommendation: true)
        case .playPlaylist(let id, let title):
            player.play(context: .playlist(id: id, name: title), isRecommendation: true)
        case .startHeartbeat(let provider):
            startHeartbeat(provider: provider, cardID: card.id)
        case .startPersonalFM(let provider):
            player.startFM(provider: provider)
        case .startQQScene:
            player.startFM(provider: .qq, qqScene: .guessYouLike)
        case .playQishuiScene(let scene):
            player.playQishuiScene(scene)
        }
    }

    private func startHeartbeat(provider: MusicProvider, cardID: String) {
        Task { @MainActor in
            loadingActionID = cardID
            defer { loadingActionID = nil }
            guard let playlist = AggregateMode.shared.playlists(of: provider).first(where: \.isLikedSongsList),
                  let seed = AggregateMode.shared.likedIDs(of: provider).randomElement() else {
                let message = String(localized: "请先收藏歌曲后再开启心动模式")
                actionErrors[cardID] = message
                ToastCenter.shared.show(message)
                return
            }
            do {
                let tracks = try await MusicProviderContext.scope(provider) {
                    try await MusicLibrary.intelligenceList(songID: seed, playlistID: playlist.id)
                }
                guard !tracks.isEmpty else {
                    let message = String(localized: "心动模式暂时不可用")
                    actionErrors[cardID] = message
                    ToastCenter.shared.show(message)
                    return
                }
                player.play(tracks: tracks, source: .playlist(playlist.id), context: .heartbeat)
            } catch {
                actionErrors[cardID] = error.localizedDescription
                ToastCenter.shared.show(error.localizedDescription)
            }
        }
    }
}
