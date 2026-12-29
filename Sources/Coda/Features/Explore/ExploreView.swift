import SwiftUI

// CUSTOM: coda02-port — five-tab Explore cards use provider capabilities and Coda-17 routes, including installed script providers.
struct ExploreView: View {
    @ObservedObject private var aggregate = AggregateMode.shared
    @ObservedObject private var catalog = ExploreCatalog.shared
    private var phoneLayout = PhonePageLayout()

    private var providers: [MusicProvider] { aggregate.browsingProviders }

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: HomeLayout.sectionSpacing) {
                AppTabRootTitleHeader(pageGapBelow: HomeLayout.sectionSpacing + 8)
                ForEach(providers) { provider in
                    providerSection(provider)
                }
                if providers.isEmpty {
                    EmptyStateView(
                        icon: "safari",
                        title: "没有可探索的平台",
                        subtitle: "启用平台后，这里会按平台展示推荐歌单和排行榜"
                    )
                    .frame(maxWidth: .infinity, minHeight: 280)
                }
                PlayerClearanceSpacer()
            }
            .padding(.horizontal, phoneLayout.contentInset)
            .pageHeaderTopPadding(phoneLayout.contentInset)
            .appTabRootTitleLift(pageTopPadding: phoneLayout.contentInset)
        }
        .appTabRootNavigationTitle(String(localized: "探索"))
        .task { await catalog.load() }
    }

    private func providerSection(_ provider: MusicProvider) -> some View {
        if provider.isBilibiliSearchProvider {
            return AnyView(bilibiliSection(provider))
        }
        let shelves = catalog.shelves(of: provider)
        let playlistSlots = provider.homeDiscoverySlots.filter {
            !provider.showsSongRows($0) && $0 != .radios
        }
        let recommendationTitle = playlistSlots.first.map {
            LocalizedStringKey(provider.homeTitle(for: $0))
        } ?? LocalizedStringKey("推荐歌单")
        let recommendationDestination: Destination?
        if let slot = playlistSlots.first {
            recommendationDestination = .aggregate(AggregatePage.discovery(provider, slot))
        } else if let shelf = shelves.first(where: {
            $0.feed == .recommended || $0.tier == .recommended
        }) {
            recommendationDestination = .providerPlaylistCategory(provider, shelf.title, shelf.feed)
        } else if provider.supports(.recommendedPlaylists) {
            recommendationDestination = .providerPlaylistCategory(provider, "推荐歌单", .recommended)
        } else {
            recommendationDestination = nil
        }
        let otherShelves = shelves.contains { $0.tier != .recommended }

        return AnyView(VStack(alignment: .leading, spacing: Theme.Spacing.control) {
            Text(provider.name)
                .font(Theme.Typography.sectionTitle)
                .lineLimit(1)

            HStack(spacing: Theme.Spacing.control) {
                if let recommendationDestination {
                    browseCard(recommendationTitle, icon: "sparkles", destination: recommendationDestination)
                }
                if otherShelves {
                    browseCard("其他歌单", icon: "music.note.list", destination: .providerPlaylistCategories(provider))
                }
                if provider.supports(.toplists) {
                    browseCard("排行榜", icon: "chart.bar", destination: .providerToplists(provider))
                }
            }
            if recommendationDestination == nil && !otherShelves && !provider.supports(.toplists) {
                Text("该平台暂未声明可用的歌单分类或排行榜")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.white.opacity(0.82))
            }
        }
        .padding(Theme.Spacing.component)
        .foregroundStyle(.white)
        .background {
            GeometryReader { geometry in
                MusicAccountCardBackground(style: .flowing(provider), size: geometry.size)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                .strokeBorder(.white.opacity(0.24), lineWidth: 0.5)
        }
        .accessibilityIdentifier("explore-provider-\(provider.rawValue)")
        )
    }

    private func bilibiliSection(_ provider: MusicProvider) -> some View {
        let canSearchVideos = provider.supports(.searchSongs)
        let canSearchPlaylists = provider.supports(.searchPlaylists)
        let shelves = catalog.shelves(of: provider)
        let recommendedKind: SearchViewModel.Tab = canSearchPlaylists ? .playlists : .songs
        return AnyView(
            VStack(alignment: .leading, spacing: Theme.Spacing.control) {
                Text(provider.name)
                    .font(Theme.Typography.sectionTitle)
                    .lineLimit(1)

                HStack(spacing: Theme.Spacing.control) {
                    if canSearchVideos || canSearchPlaylists {
                        browseCard(
                            "推荐歌单",
                            icon: "sparkles",
                            destination: .searchKind(SearchKindRoute(
                                query: "推荐歌单",
                                kind: recommendedKind,
                                source: .platform(provider)
                            ))
                        )
                    }
                    if shelves.contains(where: { $0.tier != .recommended }) || canSearchPlaylists || canSearchVideos {
                        browseCard(
                            "其他歌单",
                            icon: "music.note.list",
                            destination: .providerPlaylistCategories(provider)
                        )
                    }
                    if provider.supports(.toplists) {
                        browseCard("排行榜", icon: "chart.bar", destination: .providerToplists(provider))
                    } else if canSearchVideos {
                        browseCard(
                            "排行榜",
                            icon: "chart.bar",
                            destination: .providerBilibiliCharts(provider)
                        )
                    }
                }
                if !canSearchVideos && !provider.supports(.toplists) && !canSearchPlaylists {
                    Text("该插件尚未提供视频搜索或排行榜能力")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(.white.opacity(0.82))
                }
            }
            .padding(Theme.Spacing.component)
            .foregroundStyle(.white)
            .background {
                GeometryReader { geometry in
                    MusicAccountCardBackground(style: .flowing(provider), size: geometry.size)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                    .strokeBorder(.white.opacity(0.24), lineWidth: 0.5)
            }
            .accessibilityIdentifier("explore-bilibili-\(provider.rawValue)")
        )
    }

    private func browseCard(_ title: LocalizedStringKey, icon: String, destination: Destination) -> some View {
        NavigationLink(value: destination) {
            VStack(alignment: .leading, spacing: Theme.Spacing.control) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                Text(title)
                    .font(Theme.Typography.secondary.weight(.medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.component)
            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

private struct ProviderBilibiliChartsView: View {
    let provider: MusicProvider

    private let chartSearches = [
        "热歌榜", "原创榜", "新歌榜", "音乐区热门榜", "综合热门榜",
        "原创音乐区", "翻唱区", "VOCALOID·UTAU区", "电音区", "演奏区", "音乐现场区",
    ]

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.small) {
                Text("此插件未提供榜单接口，以下入口按榜单或分区名称搜索视频")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Theme.Spacing.page)
                ForEach(chartSearches, id: \.self) { title in
                    NavigationLink(value: Destination.searchKind(SearchKindRoute(
                        query: title,
                        kind: .songs,
                        source: .platform(provider)
                    ))) {
                        HStack {
                            Text(title).font(Theme.Typography.body).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(Theme.Typography.caption)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, Theme.Spacing.page)
                        .frame(minHeight: 56)
                        .background(.ultraThinMaterial,
                                    in: RoundedRectangle(cornerRadius: Theme.Radius.standard, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, Theme.Spacing.component)
                }
                PlayerClearanceSpacer()
            }
            .padding(.top, Theme.Layout.contentInset)
        }
        .navigationTitle("排行榜")
    }
}
