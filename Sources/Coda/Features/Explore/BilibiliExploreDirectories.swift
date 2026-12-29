import SwiftUI

enum BilibiliExploreDirectories {
    static let playlists = [
        "热门华语新歌", "2026 热歌榜", "抖音 BGM 合集", "全网高分单曲",
        "循环不腻，深夜治愈", "通勤单曲循环", "睡前轻音乐", "开车专用",
        "自习专注", "微醺氛围感", "独处慢歌", "华语流行",
        "R&B", "复古 disco", "citypop", "独立民谣", "日系 ACG",
        "韩流", "欧美摇滚", "lofi hiphop", "纯音乐 OST",
        "无损高音质", "现场 live 合集", "acoustic 不插电", "remix 混音",
        "纯伴奏", "老歌重制", "精选无损歌单", "高音质合集", "官方正版音源合集"
    ]

    static let charts = [
        "热歌榜", "原创榜", "新歌榜", "音乐区热门榜", "综合热门榜",
        "国创音乐榜", "翻唱榜", "电音榜", "演奏榜", "音乐现场榜", "VOCALOID 榜",
        "原创音乐分区榜", "翻唱分区榜", "电音分区榜", "演奏分区榜",
        "音乐现场分区榜", "VOCALOID 分区榜", "音乐教学分区榜", "乐评分区榜", "音乐综合分区榜"
    ]
}

struct BilibiliPlaylistCategoriesView: View {
    let provider: MusicProvider
    private var categories: [String] { BilibiliExploreDirectories.playlists }

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.small) {
                ForEach(categories, id: \.self) { category in
                    NavigationLink(value: searchDestination(category)) {
                        directoryRow(category)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, Theme.Spacing.component)
                }
                PlayerClearanceSpacer()
            }
            .padding(.top, Theme.Spacing.component)
        }
        .navigationTitle("其他歌单")
    }

    private func searchDestination(_ query: String) -> Destination {
        .searchKind(SearchKindRoute(query: query, kind: .songs, source: .platform(provider)))
    }

    private func directoryRow(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(Theme.Typography.body)
                .foregroundStyle(.primary)
                .lineLimit(2)
            Spacer(minLength: 0)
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
}

struct BilibiliChartsView: View {
    let provider: MusicProvider

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.small) {
                ForEach(BilibiliExploreDirectories.charts, id: \.self) { chart in
                    NavigationLink(value: searchDestination(chart)) {
                        HStack {
                            Text(chart)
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
                PlayerClearanceSpacer()
            }
            .padding(.top, Theme.Spacing.component)
        }
        .navigationTitle("排行榜")
    }

    private func searchDestination(_ query: String) -> Destination {
        .searchKind(SearchKindRoute(query: query, kind: .songs, source: .platform(provider)))
    }
}
