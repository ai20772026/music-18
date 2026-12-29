import Foundation

enum ProviderRecommendationCatalog {
    static func exploreOtherCategories(for provider: MusicProvider) -> [String] {
        switch provider.rawValue {
        case "netease":
            return ["雷达歌单", "歌单广场", "分类歌单", "精品歌单", "官方榜单", "热歌榜", "新歌榜", "飙升榜"]
        case "qq":
            return ["歌单广场", "分类歌单", "AI 歌单"]
        case "kugou":
            return ["歌单广场", "分类歌单"]
        case "qishui":
            return ["歌单推荐", "歌单广场", "分类歌单"]
        case "kuwo":
            return ["歌单广场", "分类歌单", "主题歌单", "场景歌单", "编辑精选歌单", "新歌歌单"]
        case "bodian":
            return ["歌单广场", "分类歌单", "主题歌单", "场景歌单", "新歌歌单", "编辑推荐歌单"]
        case "migu":
            return ["歌单广场", "分类歌单", "风格歌单", "语种歌单", "场景歌单", "心情歌单", "主题歌单", "编辑精选歌单"]
        case "spotify":
            return ["Browse 分类歌单", "Genre 歌单", "Mood 歌单", "Activity 歌单", "编辑精选歌单", "艺人歌单", "厂牌歌单", "用户歌单"]
        case "youtube_music", "youtube":
            return ["流派歌单", "情绪歌单", "场景歌单", "活动歌单", "编辑精选歌单", "艺人歌单", "厂牌歌单"]
        case "apple_music", "apple":
            return ["编辑精选歌单", "流派歌单", "情绪歌单", "场景歌单", "New Music Daily", "艺人歌单", "厂牌歌单"]
        default:
            return []
        }
    }

    static func exploreChartNames(for provider: MusicProvider) -> [String] {
        switch provider.rawValue {
        case "netease":
            return ["热歌榜", "新歌榜", "飙升榜", "原创榜", "云音乐ACG榜", "民谣榜", "摇滚榜", "电子榜", "影视金曲榜", "欧美热歌榜"]
        case "qq":
            return ["热歌榜", "飙升榜", "新歌榜", "原创榜", "流行指数榜", "内地榜", "港台榜", "欧美榜", "韩国榜", "日本榜"]
        case "kugou":
            return ["热歌榜", "飙升榜", "新歌榜", "TOP500", "酷狗说唱榜", "校园榜", "欧美榜", "网络红歌榜"]
        case "qishui":
            return ["热歌榜", "飙升榜", "新歌榜", "原创榜", "华语榜", "欧美榜", "说唱榜", "抖音热歌榜"]
        case "kuwo":
            return ["热歌榜", "新歌榜", "飙升榜", "先锋榜", "流行榜", "影视榜", "华语榜", "欧美榜", "日韩榜"]
        case "bodian":
            return ["热歌榜", "新歌榜", "飙升榜", "华语榜", "欧美榜", "日韩榜"]
        case "migu":
            return ["尖叫热歌榜", "尖叫新歌榜", "原创榜", "内地榜", "港台榜", "欧美榜", "日韩榜", "彩铃榜", "KTV 榜", "网络榜", "MV 榜", "新专辑榜"]
        case "spotify":
            return ["Top Charts", "全球榜", "地区榜", "Virals", "New Music Friday"]
        case "youtube_music", "youtube":
            return ["全球 Top Charts", "地区榜", "热门歌曲榜", "MV 榜", "趋势榜"]
        case "apple_music", "apple":
            return ["Top 100", "地区榜", "流派榜", "新歌榜", "年度榜"]
        default:
            return []
        }
    }

    @MainActor
    static func features(for home: AggregateProviderHome) -> [AggregateFeature] {
        let provider = home.provider
        var result: [AggregateFeature] = []
        var seen = Set<String>()

        func add(
            id: String,
            title: String,
            caption: String,
            action: AggregateFeatureAction,
            tracks: [Track] = []
        ) {
            guard seen.insert(id).inserted else { return }
            result.append(AggregateFeature(
                id: id,
                provider: provider,
                coverURL: nil,
                headline: title,
                caption: caption,
                detail: provider.name,
                action: action,
                tracks: tracks
            ))
        }

        func addDirect(id: String, title: String, mode: String? = nil, tracks: [Track] = []) {
            let action: AggregateFeatureAction
            if let mode {
                action = .roamingMode(provider, mode)
            } else {
                action = .open(.aggregate(.daily(provider)))
            }
            add(id: id, title: title, caption: "连续推荐", action: action, tracks: tracks)
        }

        switch provider.rawValue {
        case "netease":
            if home.isSignedIn, provider.supports(.intelligenceList) {
                add(id: "heartbeat", title: "心动模式", caption: "精准相似", action: .roamingMode(provider, "heartbeat"))
            }
            if provider.supports(.personalFM) {
                add(id: "default", title: "默认模式", caption: "私人漫游", action: .roamingMode(provider, "fm:default"))
                add(id: "familiar", title: "熟悉模式", caption: "私人漫游", action: .roamingMode(provider, "familiar"))
                add(id: "explore", title: "探索模式", caption: "私人漫游", action: .roamingMode(provider, "similar"))
            }
            add(id: "other-modes", title: "其他模式", caption: "私人漫游全部场景", action: .open(.aggregate(.qishuiModes(provider))))
            if !home.daily.isEmpty {
                add(id: "daily", title: "每日推荐", caption: "独立推荐页", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            if provider.supports(.recommendedSongs) {
                add(id: "guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            }
            if provider.supports(.personalizedSuggestions) {
                add(id: "similar-songs", title: "相似歌曲", caption: "直接播放", action: .open(.aggregate(.liked(provider))), tracks: home.suggestions.likedTracks)
            }
            if provider.supports(.similarArtists) {
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        case "qq":
            add(id: "default", title: "默认模式", caption: "刷歌", action: .roamingMode(provider, "fm:default"))
            add(id: "familiar", title: "熟悉模式", caption: "刷歌", action: .roamingMode(provider, "familiar"))
            add(id: "explore", title: "探索模式", caption: "刷歌", action: .roamingMode(provider, "similar"))
            add(id: "other-modes", title: "其他模式", caption: "音乐风格与生活场景", action: .open(.aggregate(.qishuiModes(provider))))
            add(id: "guess", title: "猜你喜欢", caption: "直接播放", action: .qqScene)
            if !home.daily.isEmpty {
                add(id: "daily", title: "每日30首", caption: "直接播放", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            addDirect(id: "million", title: "百万收藏", mode: "recommended")
            add(id: "artist-roaming", title: "歌手漫游", caption: "直接播放", action: .similarArtists(provider))
            addDirect(id: "new-songs", title: "新歌推荐", mode: "daily")

        case "kugou":
            add(id: "default", title: "默认模式", caption: "刷歌", action: .roamingMode(provider, "fm:default"))
            add(id: "familiar", title: "熟悉模式", caption: "刷歌", action: .roamingMode(provider, "familiar"))
            add(id: "fresh", title: "尝鲜模式", caption: "刷歌", action: .roamingMode(provider, "similar"))
            add(id: "other-modes", title: "其他模式", caption: "切换全部场景", action: .open(.aggregate(.qishuiModes(provider))))
            addDirect(id: "guess", title: "猜你喜欢", mode: "recommended")
            if !home.daily.isEmpty {
                add(id: "daily", title: "每日推荐", caption: "直接播放", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            addDirect(id: "million", title: "百万收藏", mode: "liked")

        case "qishui":
            for scene in AggregateRecommendationModes.preferredScenes(for: provider, available: home.scenes) {
                add(
                    id: "scene:\(scene.id)",
                    title: scene.title,
                    caption: "听歌模式",
                    action: .qishuiScene(scene)
                )
            }
            add(id: "other-modes", title: "其他模式", caption: "发现页全部模式", action: .open(.aggregate(.qishuiModes(provider))))

        case "bodian":
            add(id: "heart-flow", title: "心流音乐推荐", caption: "沉浸式上下滑播放流", action: .roamingMode(provider, "fm:default"))
            for scene in AggregateRecommendationModes.preferredScenes(for: provider, available: home.scenes) {
                add(id: "scene:\(scene.id)", title: scene.title, caption: "推荐模式", action: .platformScene(provider, scene))
            }
            addDirect(id: "guess", title: "猜你喜欢", mode: "recommended")
            if !home.daily.isEmpty {
                add(id: "daily", title: "每日推荐", caption: "独立页面", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            addDirect(id: "new-songs", title: "新歌推荐", mode: "daily")
            if provider.supports(.similarArtists) {
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        case "kuwo":
            add(id: "default", title: "默认模式", caption: "酷我刷歌", action: .roamingMode(provider, "fm:default"))
            add(id: "familiar", title: "熟悉模式", caption: "酷我刷歌", action: .roamingMode(provider, "familiar"))
            add(id: "explore", title: "探索模式", caption: "酷我刷歌", action: .roamingMode(provider, "similar"))
            add(id: "other-modes", title: "全部模式", caption: "音乐风格、生活场景与情绪", action: .open(.aggregate(.qishuiModes(provider))))
            addDirect(id: "guess", title: "猜你喜欢", mode: "recommended")
            if !home.daily.isEmpty {
                add(id: "daily", title: "每日推荐", caption: "独立页面", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            addDirect(id: "fm", title: "私人 FM", mode: "fm:default")
            addDirect(id: "radio", title: "个性电台", mode: "recommended")
            addDirect(id: "new-songs", title: "新歌推荐", mode: "daily")
            if provider.supports(.similarArtists) {
                add(id: "similar-songs", title: "相似歌曲", caption: "直接播放", action: .open(.aggregate(.liked(provider))), tracks: home.suggestions.likedTracks)
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        case "migu":
            add(id: "default", title: "默认模式", caption: "畅听频道", action: .roamingMode(provider, "fm:default"))
            add(id: "familiar", title: "熟悉模式", caption: "畅听频道", action: .roamingMode(provider, "familiar"))
            add(id: "explore", title: "探索模式", caption: "畅听频道", action: .roamingMode(provider, "similar"))
            add(id: "other-modes", title: "全部模式", caption: "音乐风格、情绪、场景与语种", action: .open(.aggregate(.qishuiModes(provider))))
            addDirect(id: "fm", title: "私人 FM", mode: "fm:default")
            addDirect(id: "ai", title: "AI 听荐模式", mode: "recommended")
            if !home.daily.isEmpty {
                add(id: "daily", title: "每日推荐", caption: "独立页面", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            addDirect(id: "guess", title: "猜你喜欢", mode: "recommended")
            addDirect(id: "youle", title: "YOU 乐电台", mode: "recommended")
            addDirect(id: "addictive", title: "上瘾电台", mode: "similar")
            addDirect(id: "different", title: "听见不同", mode: "daily")
            addDirect(id: "treasure", title: "宝藏歌曲", mode: "recommended")
            addDirect(id: "push", title: "个推单曲", mode: "similar")
            if provider.supports(.similarArtists) {
                add(id: "similar-songs", title: "相似歌曲", caption: "直接播放", action: .open(.aggregate(.liked(provider))), tracks: home.suggestions.likedTracks)
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        case "spotify":
            add(id: "home", title: "Home 个性化推荐流", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            addDirect(id: "daily-mix", title: "Daily Mix", mode: "familiar")
            addDirect(id: "discover-weekly", title: "Discover Weekly", mode: "similar")
            addDirect(id: "release-radar", title: "Release Radar", mode: "daily")
            addDirect(id: "ai-dj", title: "AI DJ", mode: "fm:default")
            addDirect(id: "radio", title: "Radio", mode: "recommended")
            addDirect(id: "daylist", title: "Daylist", mode: "fresh")
            addDirect(id: "time-capsule", title: "Time Capsule", mode: "familiar")
            addDirect(id: "daily-drive", title: "Your Daily Drive", mode: "daily")
            if provider.supports(.similarArtists) {
                add(id: "similar-songs", title: "相似歌曲", caption: "直接播放", action: .open(.aggregate(.liked(provider))), tracks: home.suggestions.likedTracks)
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        case "youtube_music", "youtube":
            add(id: "home", title: "Home 个性化推荐流", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            addDirect(id: "supermix", title: "Supermix", mode: "fm:default")
            addDirect(id: "discover-mix", title: "Discover Mix", mode: "similar")
            addDirect(id: "new-release", title: "New Release Mix", mode: "daily")
            addDirect(id: "my-mix", title: "My Mix", mode: "familiar")
            addDirect(id: "artist-mix", title: "Artist Mix", mode: "similar")
            addDirect(id: "genre-mix", title: "Genre Mix", mode: "fresh")
            addDirect(id: "activity-mix", title: "Activity Mix", mode: "fresh")
            addDirect(id: "radio", title: "Radio", mode: "recommended")
            addDirect(id: "samples", title: "Samples", mode: "similar")
            if provider.supports(.similarArtists) {
                add(id: "similar-songs", title: "相似歌曲", caption: "直接播放", action: .open(.aggregate(.liked(provider))), tracks: home.suggestions.likedTracks)
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        case "apple_music", "apple":
            add(id: "home", title: "首页个性化推荐流", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            addDirect(id: "favorites", title: "Favorites Mix", mode: "familiar")
            addDirect(id: "new-music", title: "New Music Mix", mode: "daily")
            addDirect(id: "chill", title: "Chill Mix", mode: "fresh")
            addDirect(id: "get-up", title: "Get Up! Mix", mode: "similar")
            addDirect(id: "station", title: "个人电台或 Station", mode: "fm:default")
            addDirect(id: "radio", title: "Apple Music 1 及类型电台", mode: "recommended")
            add(id: "replay", title: "音乐回忆或 Replay", caption: "年度、月度回顾", action: .open(.aggregate(.qishuiModes(provider))))
            if provider.supports(.similarArtists) {
                add(id: "similar-songs", title: "相似歌曲", caption: "直接播放", action: .open(.aggregate(.liked(provider))), tracks: home.suggestions.likedTracks)
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

        default:
            if provider.isBilibiliSearchProvider {
                let entries = [
                    ("每日音乐推荐", "sun.max.fill", "每日音乐推荐"),
                    ("宝藏音乐推荐", "sparkles", "宝藏音乐推荐"),
                    ("热门歌曲", "flame.fill", "热门歌曲"),
                    ("宝藏歌曲", "music.note", "宝藏歌曲"),
                    ("音乐合集", "square.stack.fill", "音乐合集"),
                    ("精选音乐", "sparkles.rectangle.stack", "精选音乐")
                ]
                for (title, _, query) in entries {
                    add(
                        id: "bilibili-search:\(query)",
                        title: title,
                        caption: "视频搜索",
                        action: .open(.searchKind(SearchKindRoute(
                            query: query,
                            kind: .songs,
                            source: .platform(provider)
                        )))
                    )
                }
            } else {
            if provider.supports(.personalFM) {
                add(id: "fm", title: provider == .qq ? "随心听" : "私人 FM", caption: "直接播放", action: .fm(provider))
            }
            if !home.daily.isEmpty {
                add(id: "daily", title: home.dailyTitle, caption: "每日推荐", action: .open(.aggregate(.daily(provider))), tracks: home.daily)
            }
            if provider.supports(.recommendedSongs) {
                addDirect(id: "guess", title: "猜你喜欢", mode: "recommended")
            }
            if provider.supports(.similarArtists) {
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }
            }
        }

        return result
    }
}
