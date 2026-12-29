import SwiftUI

// CUSTOM: coda02-port — replace the iOS recommendation feed layout with Coda-02's provider cards while reusing Coda-17 services and routes.
struct IOSAggregateRecommendationPage: View {
    @ObservedObject var model: AggregateHomeModel
    @ObservedObject private var mode = AggregateMode.shared
    @Environment(\.colorScheme) private var colorScheme
    private var phoneLayout = PhonePageLayout()

    init(model: AggregateHomeModel) {
        self.model = model
    }

    private var featuresByProvider: [MusicProvider: [AggregateFeature]] {
        Dictionary(grouping: model.featureSlots.compactMap(\.feature), by: \.provider)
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
                            subtitle: "启用音乐平台后，这里会显示对应的推荐卡片"
                        )
                        .frame(maxWidth: .infinity, minHeight: 280)
                    } else {
                        ForEach(model.homes) { home in
                            IOSProviderRecommendationCard(
                                home: home,
                                features: featuresByProvider[home.provider] ?? []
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
    let features: [AggregateFeature]

    @Environment(\.openDestination) private var openDestination
    @ObservedObject private var player = PlayerService.shared

    private var provider: MusicProvider { home.provider }
    private var isLoadingOptions: Bool {
        !home.hasLoaded || home.isLoadingDaily || home.discovery.isLoading
            || home.isLoadingScenes || home.suggestions.isLoading || home.isLoadingCatalog
    }
    private var optionsError: String? {
        home.dailyError ?? home.scenesError ?? home.catalogError
            ?? home.suggestions.songError ?? home.suggestions.artistError ?? home.suggestions.likedError
            ?? (home.discovery.failedSlots.isEmpty ? nil : String(localized: "推荐加载失败，请重试"))
    }

    private var options: [AggregateFeature] {
        guard !provider.isBilibiliSearchProvider else { return bilibiliOptions }
        var result = features.map { feature in
            if case .open(.aggregate(.daily)) = feature.action,
               ["qq", "kugou"].contains(provider.rawValue), !feature.tracks.isEmpty {
                return AggregateFeature(
                    id: feature.id,
                    provider: feature.provider,
                    coverURL: feature.coverURL,
                    headline: dailyFeatureTitle,
                    caption: feature.caption,
                    detail: feature.detail,
                    action: .playTracks,
                    tracks: feature.tracks
                )
            }
            guard let id = feature.playlistID,
                  case .open(.playlist) = feature.action,
                  isDirectPlayPlaylist(feature.headline) else { return feature }
            return AggregateFeature(
                id: feature.id,
                provider: feature.provider,
                coverURL: feature.coverURL,
                headline: feature.headline,
                caption: feature.caption,
                detail: feature.detail,
                action: .playPlaylist(id, feature.headline),
                tracks: feature.tracks
            )
        }
        if let slot = provider.homeDiscoverySlots.first(where: {
            !provider.showsSongRows($0) && $0 != .radios
        }) {
            appendOption(
                title: provider.homeTitle(for: slot),
                id: "discovery:\(provider.rawValue):\(slot.rawValue)",
                destination: .aggregate(.discovery(provider, slot)),
                to: &result
            )
        } else if let shelf = ExploreCatalog.shared.shelves(of: provider).first(where: {
            $0.feed == .recommended || $0.tier == .recommended
        }) {
            appendOption(
                title: shelf.title,
                id: "playlists:\(provider.rawValue)",
                destination: .providerPlaylistCategory(provider, shelf.title, shelf.feed),
                to: &result
            )
        } else if provider.supports(.recommendedPlaylists) {
            appendOption(
                title: "推荐歌单",
                id: "playlists:\(provider.rawValue)",
                destination: .providerPlaylistCategory(provider, "推荐歌单", .recommended),
                to: &result
            )
        }
        if provider.supports(.dailySongs),
           !(["qq", "kugou"].contains(provider.rawValue) && home.daily.isEmpty) {
            appendAction(
                title: dailyFeatureTitle,
                id: "daily:\(home.id)",
                caption: "每日推荐",
                action: ["qq", "kugou"].contains(provider.rawValue)
                    ? .playTracks : .open(.aggregate(.daily(provider))),
                tracks: ["qq", "kugou"].contains(provider.rawValue) ? home.daily : [],
                to: &result
            )
        }
        if provider.homeModules.contains(.scenes) {
            result.removeAll {
                if case .listeningScene(let owner, _) = $0.action { return owner == provider }
                return false
            }
            let preferred = AggregateProviderHome.featuredListeningScenes(for: provider, available: home.scenes)
            result.append(contentsOf: preferred.map { scene in
                AggregateFeature(
                    id: "scene:\(provider.rawValue):\(scene.id)",
                    provider: provider,
                    coverURL: nil,
                    headline: scene.title,
                    caption: String(localized: "听歌模式"),
                    detail: provider.name,
                    action: .listeningScene(provider, scene)
                )
            })
            if !AggregateProviderHome.otherListeningScenes(for: provider, available: home.scenes).isEmpty
                || home.isLoadingScenes {
                appendAction(
                    title: "其他模式",
                    id: "other-scenes:\(provider.rawValue)",
                    caption: "更多听歌模式",
                    action: .open(.aggregate(.qishuiModes(provider))),
                    to: &result
                )
            }
        }
        if provider.homeContinuousMix == .personalFM && home.isSignedIn {
            appendAction(
                title: personalMixTitle,
                id: "fm:\(home.id)",
                caption: "连续推荐",
                action: .fm(provider),
                to: &result
            )
        } else if provider.homeContinuousMix == .guessYouLike && home.isSignedIn {
            appendAction(
                title: "猜你喜欢",
                id: "fm:\(home.id)",
                caption: "连续推荐",
                action: provider == .qq ? .qqScene : .fm(provider),
                to: &result
            )
        }
        if provider == .netease, provider.supports(.intelligenceList), home.isSignedIn,
           AggregateMode.shared.likedPlaylist(of: provider) != nil {
            appendAction(
                title: "心动模式",
                id: "heartbeat:\(home.id)",
                caption: "根据收藏歌曲连续推荐",
                action: .heartbeat(provider),
                to: &result
            )
        }
        for slot in home.songSlots {
            let tracks: [Track]
            if case .songs(let items) = home.discovery.contents[slot] {
                tracks = items
            } else {
                tracks = []
            }
            appendAction(
                title: provider.homeTitle(for: slot),
                id: "feed:\(provider.rawValue):\(slot.rawValue)",
                caption: "平台推荐",
                action: tracks.isEmpty ? .open(.aggregate(.discovery(provider, slot))) : .playTracks,
                tracks: tracks,
                to: &result
            )
        }
        if case .playlists(let radios) = home.discovery.contents[.radios] {
            for radio in radios {
                appendAction(
                    title: radio.name,
                    id: "radio:\(provider.rawValue):\(radio.id)",
                    caption: radio.copywriter ?? "电台",
                    action: .playPlaylist(radio.id, radio.name),
                    to: &result
                )
            }
        }
        if !home.suggestions.songTracks.isEmpty {
            appendAction(
                title: "相似歌曲",
                id: "similar-songs:\(home.id)",
                caption: "根据当前歌曲推荐",
                action: .playTracks,
                tracks: home.suggestions.songTracks,
                to: &result
            )
        } else if !home.suggestions.likedTracks.isEmpty {
            appendAction(
                title: "相似歌曲",
                id: "similar-songs:\(home.id)",
                caption: "根据喜爱的歌曲推荐",
                action: .playTracks,
                tracks: home.suggestions.likedTracks,
                to: &result
            )
        }
        if !home.suggestions.artistTracks.isEmpty {
            appendAction(
                title: "相似艺人",
                id: "similar-artists:\(home.id)",
                caption: "播放相似艺人的热门歌曲",
                action: .playTracks,
                tracks: home.suggestions.artistTracks,
                to: &result
            )
        }
        if provider.supports(.toplists) {
            appendOption(
                title: "排行榜",
                id: "toplists:\(provider.rawValue)",
                destination: .providerToplists(provider),
                to: &result
            )
        }
        for playlist in home.featuredPlaylists
        where isDirectPlayPlaylist(playlist.name) && !result.contains(where: { $0.playlistID == playlist.id }) {
            appendAction(
                title: playlist.name,
                id: "direct-playlist:\(provider.rawValue):\(playlist.id)",
                caption: playlist.copywriter ?? "平台推荐",
                action: .playPlaylist(playlist.id, playlist.name),
                to: &result
            )
        }
        return result
    }

    private var personalMixTitle: String {
        switch provider.rawValue {
        case "netease": return "私人漫游"
        case "kugou": return "私人漫游"
        case "spotify": return "AI DJ"
        case "youtube", "youtube_music": return "Radio"
        default: return "私人 FM"
        }
    }

    private var dailyFeatureTitle: String {
        provider == .qq ? "每日30首" : home.dailyTitle
    }

    private func isDirectPlayPlaylist(_ title: String) -> Bool {
        let terms: [String]
        switch provider.rawValue {
        case "spotify":
            terms = ["daily mix", "discover weekly", "release radar", "radio", "daylist", "time capsule", "daily drive", "ai dj"]
        case "youtube", "youtube_music":
            terms = ["supermix", "discover mix", "new release mix", "my mix", "artist mix", "genre mix", "activity mix", "radio"]
        case "apple_music":
            terms = ["favorites mix", "new music mix", "chill mix", "get up", "station", "radio", "apple music 1"]
        case "qq":
            terms = ["猜你喜欢", "每日30", "百万收藏", "歌手漫游", "新歌推荐"]
        case "kugou":
            terms = ["猜你喜欢", "每日推荐", "百万收藏", "热藏", "新歌推荐", "热歌", "私人漫游"]
        case "qishui":
            terms = ["场景电台", "新歌推荐", "猜你喜欢"]
        case "bodian":
            terms = ["猜你喜欢", "场景电台", "新歌推荐"]
        case "kuwo":
            terms = ["新歌推荐", "重温推荐", "私人 fm", "个性电台"]
        case "migu":
            terms = [
                "私人 fm", "ai 听荐", "ai听荐", "猜你喜欢", "电台", "宝藏歌曲",
                "you 乐电台", "上瘾电台", "听见不同", "个推单曲",
            ]
        default:
            return false
        }
        return terms.contains { title.localizedCaseInsensitiveContains($0) }
    }

    private var bilibiliOptions: [AggregateFeature] {
        guard provider.supports(.searchSongs) else { return [] }
        let entries = [
            ("每日音乐推荐", "sun.max.fill", "每日音乐推荐"),
            ("宝藏音乐推荐", "sparkles", "宝藏音乐推荐"),
            ("热门歌曲", "flame.fill", "热门歌曲"),
            ("宝藏歌曲", "music.note", "宝藏歌曲"),
            ("音乐合集", "square.stack.fill", "音乐合集"),
            ("精选音乐", "sparkles.rectangle.stack", "精选音乐")
        ]
        return entries.map { title, _, query in
            AggregateFeature(
                id: "bilibili-search:\(provider.rawValue):\(query)",
                provider: provider,
                coverURL: nil,
                headline: title,
                caption: String(localized: "视频搜索"),
                detail: provider.name,
                action: .open(.searchKind(SearchKindRoute(
                    query: query,
                    kind: .songs,
                    source: .platform(provider)
                )))
            )
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.control) {
            Text(provider.name)
                .font(Theme.Typography.cardTitle)
                .lineLimit(1)

            if options.isEmpty {
                if provider.isBilibiliSearchProvider {
                    Text("该插件尚未提供视频搜索能力")
                        .font(Theme.Typography.secondary)
                        .foregroundStyle(.white.opacity(0.82))
                        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                } else if isLoadingOptions {
                    VStack(spacing: Theme.Spacing.small) {
                        ForEach(0..<4, id: \.self) { _ in
                            SkeletonView(cornerRadius: Theme.Radius.standard)
                                .frame(height: 44)
                        }
                    }
                    .accessibilityLabel("正在加载推荐")
                } else {
                    VStack(spacing: Theme.Spacing.small) {
                        Text(optionsError ?? String(localized: "暂无推荐内容"))
                            .font(Theme.Typography.secondary)
                            .foregroundStyle(.white.opacity(0.82))
                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        if optionsError != nil {
                            Button("重试", systemImage: "arrow.clockwise") {
                                Task { await home.load(force: true) }
                            }
                            .font(Theme.Typography.caption.weight(.medium))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                          spacing: Theme.Spacing.small) {
                    ForEach(options) { feature in
                        option(feature)
                    }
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

    private func option(_ feature: AggregateFeature) -> some View {
        Button {
            if case .open(let destination) = feature.action {
                openDestination(destination)
            } else {
                play(feature)
            }
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.tight) {
                Image(systemName: icon(for: feature))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text(feature.headline)
                    .font(Theme.Typography.caption.weight(.medium))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.small)
            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: Theme.Radius.standard))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.standard)
                    .strokeBorder(.white.opacity(0.16), lineWidth: 0.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.standard))
        }
        .buttonStyle(.plain)
        .contextMenu {
            if canPlay(feature) {
                Button("播放", systemImage: "play.fill") { play(feature) }
            }
        }
        .accessibilityLabel("\(provider.name)，\(feature.headline)")
    }

    private func appendOption(
        title: String,
        id: String,
        destination: Destination,
        to options: inout [AggregateFeature]
    ) {
        guard !options.contains(where: { $0.id == id }) else { return }
        options.append(AggregateFeature(
            id: id,
            provider: provider,
            coverURL: nil,
            headline: title,
            caption: String(localized: "平台推荐"),
            detail: provider.name,
            action: .open(destination)
        ))
    }

    private func appendAction(
        title: String,
        id: String,
        caption: String,
        action: AggregateFeatureAction,
        tracks: [Track] = [],
        to options: inout [AggregateFeature]
    ) {
        guard !options.contains(where: { $0.id == id }) else { return }
        options.append(AggregateFeature(
            id: id,
            provider: provider,
            coverURL: tracks.first?.album.picUrl?.resizedImageURL(512),
            headline: title,
            caption: caption,
            detail: provider.name,
            action: action,
            tracks: tracks
        ))
    }

    private func canPlay(_ feature: AggregateFeature) -> Bool {
        switch feature.action {
        case .fm, .qqScene, .listeningScene, .heartbeat, .playPlaylist:
            return true
        case .playTracks:
            return !feature.tracks.isEmpty
        case .open:
            return !feature.tracks.isEmpty || feature.playlistID != nil
        }
    }

    private func play(_ feature: AggregateFeature) {
        switch feature.action {
        case .fm(let provider):
            player.startFM(provider: provider)
        case .qqScene:
            player.startFM(provider: .qq, qqScene: .guessYouLike)
        case .listeningScene(let provider, let scene):
            player.playListeningScene(scene, provider: provider)
        case .heartbeat(let provider):
            AggregateFeaturePlayback.startHeartbeat(provider: provider, player: player)
        case .playTracks:
            guard !feature.tracks.isEmpty else { return }
            player.play(tracks: feature.tracks, source: .none, isRecommendation: true)
        case .playPlaylist(let id, let title):
            player.play(context: .playlist(id: id, name: title), isRecommendation: true)
        case .open(let destination):
            if !feature.tracks.isEmpty {
                player.play(tracks: feature.tracks, source: .none, isRecommendation: true)
            } else if let id = feature.playlistID {
                player.play(context: .playlist(id: id, name: feature.headline), isRecommendation: true)
            } else {
                openDestination(destination)
            }
        }
    }

    private func icon(for feature: AggregateFeature) -> String {
        switch feature.action {
        case .fm, .qqScene, .listeningScene, .heartbeat: "waveform"
        case .playTracks, .playPlaylist: "play.fill"
        case .open(.aggregate(.daily)): "sun.max"
        case .open(.radarPlaylist): "dot.radiowaves.left.and.right"
        case .open(.providerToplists): "chart.bar"
        default: "music.note.list"
        }
    }
}
