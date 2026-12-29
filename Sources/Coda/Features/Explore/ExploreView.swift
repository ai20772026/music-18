import SwiftUI

struct ExploreView: View {
    @ObservedObject private var catalog = ExploreCatalog.shared
    private var phoneLayout = PhonePageLayout()

    private var providers: [MusicProvider] { ExploreCatalog.providers }
    private var hasToplists: Bool { providers.contains { $0.supports(.toplists) } }

    var body: some View {
        ScenePreservingScrollView {
            VStack(alignment: .leading, spacing: HomeLayout.sectionSpacing) {
                AppTabRootTitleHeader(pageGapBelow: HomeLayout.sectionSpacing + 8)
                    .padding(.horizontal, phoneLayout.contentInset)

                if providers.isEmpty {
                    EmptyStateView(
                        icon: "safari",
                        title: "没有可探索的平台",
                        subtitle: "启用平台后，这里会按平台展示可用歌单和排行榜"
                    )
                    .frame(maxWidth: .infinity, minHeight: 280)
                } else if (catalog.isLoading || !catalog.hasLoaded)
                    && catalog.categories.isEmpty && !hasToplists {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 280)
                } else if catalog.hasLoaded && catalog.categories.isEmpty && !hasToplists {
                    EmptyStateView(
                        icon: "music.note.list",
                        title: "平台暂未提供歌单或榜单",
                        subtitle: "仅展示平台接口实际返回的探索内容"
                    )
                    .frame(maxWidth: .infinity, minHeight: 280)
                } else {
                    ExploreShelves()
                }

                PlayerClearanceSpacer()
            }
            .pageHeaderTopPadding(phoneLayout.contentInset)
            .appTabRootTitleLift(pageTopPadding: phoneLayout.contentInset)
        }
        .appTabRootNavigationTitle(String(localized: "探索"))
        .task { await catalog.load() }
    }
}
