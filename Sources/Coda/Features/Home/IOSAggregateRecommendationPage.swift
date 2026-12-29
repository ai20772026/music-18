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

    private var options: [AggregateFeature] {
        if provider.isBilibiliSearchProvider {
            return bilibiliOptions + features
        }
        var result = features
        // CUSTOM: coda02-port — replace the single generic Qishui mix with its four real scene actions.
        if provider.homeContinuousMix == .scenes {
            result.removeAll {
                if case .qishuiScene = $0.action { return true }
                return false
            }
            result.append(contentsOf: QishuiListeningScene.preferences.map { scene in
                AggregateFeature(
                    id: "scene:\(provider.rawValue):\(scene.id)",
                    provider: provider,
                    coverURL: nil,
                    headline: scene.title,
                    caption: String(localized: "听歌模式"),
                    detail: provider.name,
                    action: .qishuiScene(scene)
                )
            })
            result.append(AggregateFeature(
                id: "other-scenes:\(provider.rawValue)",
                provider: provider,
                coverURL: nil,
                headline: String(localized: "其他模式"),
                caption: String(localized: "更多听歌模式"),
                detail: provider.name,
                action: .open(.aggregate(.qishuiModes(provider)))
            ))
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
        } else {
            appendOption(
                title: "推荐歌单",
                id: "playlists:\(provider.rawValue)",
                destination: .platformPlaylists(provider),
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
        return result
    }

    private var bilibiliOptions: [AggregateFeature] {
        guard provider.supports(.searchSongs) else { return [] }
        let entries = [
            ("每日音乐推荐", "sun.max.fill", "每日音乐推荐"),
            ("宝藏音乐推荐", "sparkles", "宝藏音乐推荐"),
            ("热门歌曲", "flame.fill", "热门歌曲"),
            ("宝藏神曲", "music.note", "宝藏神曲"),
            ("音乐合集", "square.stack.fill", "音乐合集"),
            ("其他探索", "magnifyingglass", "音乐")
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
                } else {
                    VStack(spacing: Theme.Spacing.small) {
                        ForEach(0..<4, id: \.self) { _ in
                            SkeletonView(cornerRadius: Theme.Radius.standard)
                                .frame(height: 44)
                        }
                    }
                    .accessibilityLabel("正在加载推荐")
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                          spacing: Theme.Spacing.small) {
                    ForEach(options) { feature in
                        option(feature)
                    }
                }
            }

            if provider.supports(.topArtists) ||
                (provider.isBilibiliSearchProvider && provider.supports(.searchArtists)) {
                recommendedArtistsEntry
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

    private var recommendedArtistsEntry: some View {
        let destination: Destination = provider.isBilibiliSearchProvider
            ? .searchKind(SearchKindRoute(
                query: "推荐音乐UP主",
                kind: .artists,
                source: .platform(provider)
            ))
            : .aggregate(.artists(provider))
        return NavigationLink(value: destination) {
            HStack {
                Text(provider.isBilibiliSearchProvider ? "推荐 UP 主" : "推荐歌手")
                    .font(Theme.Typography.secondary.weight(.semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.small)
            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: Theme.Radius.standard))
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.standard))
        }
        .buttonStyle(.cardPress)
        .accessibilityLabel("\(provider.name)推荐歌手")
        .accessibilityIdentifier("recommendation-artists-\(provider.rawValue)")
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

    private func canPlay(_ feature: AggregateFeature) -> Bool {
        switch feature.action {
        case .fm, .qqScene, .qishuiScene(_):
            return true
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
        case .qishuiScene(let scene):
            player.playQishuiScene(scene)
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
        case .fm, .qqScene, .qishuiScene(_): "waveform"
        case .open(.aggregate(.daily)): "sun.max"
        case .open(.radarPlaylist): "dot.radiowaves.left.and.right"
        case .open(.providerToplists): "chart.bar"
        default: "music.note.list"
        }
    }
}
