import SwiftUI

struct ProviderPlaylistCategoriesView: View {
    let provider: MusicProvider
    @ObservedObject private var catalog = ExploreCatalog.shared

    private var categories: [ExploreCategory] { catalog.otherCategories(of: provider) }
    private var bilibiliFallbackCategories: [String] {
        guard provider.isBilibiliSearchProvider,
              provider.supports(.searchPlaylists) || provider.supports(.searchSongs) else { return [] }
        return ["歌单广场", "分类歌单", "主题歌单", "场景歌单", "新歌歌单", "编辑精选"]
    }
    private var fallbackSearchKind: SearchViewModel.Tab {
        provider.supports(.searchPlaylists) ? .playlists : .songs
    }

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.small) {
                ForEach(categories) { category in
                    if let feed = category.sources.first?.feed {
                        NavigationLink(value: Destination.providerPlaylistCategory(provider, category.title, feed)) {
                            HStack {
                                Text(category.title)
                                    .font(Theme.Typography.body)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.horizontal, Theme.Spacing.page)
                            .frame(minHeight: 56)
                            .contentShape(Rectangle())
                            .background(.ultraThinMaterial,
                                        in: RoundedRectangle(cornerRadius: Theme.Radius.standard, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Theme.Spacing.component)
                    }
                }

                if categories.isEmpty, !bilibiliFallbackCategories.isEmpty {
                    ForEach(bilibiliFallbackCategories, id: \.self) { title in
                        NavigationLink(value: Destination.searchKind(SearchKindRoute(
                            query: title,
                            kind: fallbackSearchKind,
                            source: .platform(provider)
                        ))) {
                            HStack {
                                Text(title)
                                    .font(Theme.Typography.body)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.horizontal, Theme.Spacing.page)
                            .frame(minHeight: 56)
                            .contentShape(Rectangle())
                            .background(.ultraThinMaterial,
                                        in: RoundedRectangle(cornerRadius: Theme.Radius.standard, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Theme.Spacing.component)
                    }
                } else if categories.isEmpty {
                    EmptyStateView(icon: "music.note.list",
                                   title: provider.platform is any PlatformExplore
                                     ? "暂无其他公开歌单分类" : "该平台暂未提供歌单分类接口")
                        .padding(.vertical, Theme.Spacing.section)
                }
                PlayerClearanceSpacer()
            }
        }
        .navigationTitle("其他歌单")
        .task { await catalog.load() }
    }
}

struct ProviderPlaylistCategoryView: View {
    let provider: MusicProvider
    let title: String
    private let category: ExploreCategory
    private var phoneLayout = PhonePageLayout()
    @StateObject private var model: ExploreCategoryModel

    init(provider: MusicProvider, title: String, feed: ExploreFeed) {
        self.provider = provider
        self.title = title
        category = ExploreCategory(title: title, sources: [.init(provider: provider, feed: feed)])
        _model = StateObject(wrappedValue: ExploreCategoryModel())
    }

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.section) {
                CardGrid {
                    ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                        NavigationLink(value: Destination.playlist(item.playlist.id)) {
                            PlaylistCoverCard(playlist: item.playlist, badge: item.provider) {
                                Task { await ExplorePlayback.play(item.playlist) }
                            }
                        }
                        .buttonStyle(.cardPress)
                        .staggeredAppearance(index: index % 10,
                                             id: "provider-explore-\(provider.rawValue)-\(item.id)")
                    }
                }
                .padding(.horizontal, phoneLayout.contentInset)
                .pageHeaderTopPadding(8)

                if model.isLoading {
                    ProgressView().controlSize(.small)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Theme.Spacing.phonePage)
                } else if let error = model.errorMessage {
                    ErrorStateView(message: error) { Task { await model.loadMore() } }
                } else if model.hasMore {
                    Color.clear.frame(height: 1)
                        .onAppear { Task { await model.loadMore() } }
                } else if model.items.isEmpty, model.isSettled {
                    EmptyStateView(icon: "music.note.list", title: "暂无歌单")
                        .padding(.vertical, Theme.Spacing.section)
                }
                PlayerClearanceSpacer()
            }
        }
        .navigationTitle(LocalizedStringKey(title))
        .task(id: ExploreCategoryModel.refreshKey(of: category)) { await model.refresh(category) }
    }
}
