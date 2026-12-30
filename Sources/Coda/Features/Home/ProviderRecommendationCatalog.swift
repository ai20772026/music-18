// CUSTOM: coda02-port - provider recommendation cards are built only from registered
// capabilities and data returned by the active platform/plugin.
import Foundation

enum ProviderRecommendationCatalog {
    static func otherModeNames(for provider: MusicProvider) -> [String] {
        switch provider.rawValue {
        case "netease":
            return ["元气通勤", "运动健身", "深夜治愈", "学习专注", "放松冥想", "开车兜风", "做家务", "咖啡馆", "散步漫游"]
        case "qq", "kugou", "qishui", "bodian":
            return ["运动", "睡眠", "学习", "通勤", "开车", "放松", "聚会", "治愈", "怀旧", "说唱", "摇滚", "电子", "民谣"]
        case "kuwo", "migu":
            return ["流行", "摇滚", "电子", "民谣", "说唱", "古典", "通勤", "运动", "睡眠", "学习", "开车", "放松", "治愈", "怀旧"]
        case "spotify":
            return ["Home推荐流", "AI DJ", "Radio", "Daylist", "Time Capsule", "Your Daily Drive", "Blend"]
        case "youtube-music", "youtube":
            return ["My Mix", "Artist Mix", "Genre Mix", "运动", "专注", "放松", "睡眠", "通勤", "Radio", "Samples"]
        case "applemusic":
            return ["Get Up! Mix", "个人电台", "Apple Music 1电台", "类型电台", "音乐回忆/Replay年度月度回顾"]
        default:
            return []
        }
    }

    static func exploreOtherCategories(for provider: MusicProvider) -> [String] {
        switch provider.rawValue {
        case "netease":
            return ["雷达歌单", "歌单广场", "分类歌单", "精品歌单", "宝藏歌单", "场景歌单", "语种歌单", "情绪歌单"]
        case "qq":
            return ["歌单广场", "分类歌单", "AI歌单", "场景歌单", "语种歌单", "情绪歌单", "主题歌单", "编辑精选歌单", "艺人歌单"]
        case "kugou":
            return ["歌单广场", "分类歌单", "场景歌单", "语种歌单", "情绪歌单", "主题歌单", "编辑精选歌单", "DJ歌单", "古风歌单", "影视歌单"]
        case "qishui":
            return ["歌单推荐", "歌单广场", "分类歌单", "场景歌单", "语种歌单", "情绪歌单", "主题歌单", "编辑精选歌单"]
        case "kuwo":
            return ["歌单广场", "分类歌单", "主题歌单", "场景歌单", "编辑精选歌单", "新歌歌单", "语种歌单", "情绪歌单", "影视歌单", "经典怀旧歌单"]
        case "bodian":
            return ["歌单广场", "分类歌单", "主题歌单", "场景歌单", "新歌歌单", "编辑推荐歌单", "语种歌单", "情绪歌单", "影视歌单"]
        case "migu":
            return ["歌单广场", "分类歌单", "风格歌单", "语种歌单", "场景歌单", "心情歌单", "主题歌单", "编辑精选歌单", "影视歌单", "经典歌单"]
        case "spotify":
            return ["Browse分类歌单", "Genre流派歌单", "Mood情绪歌单", "Activity场景歌单", "编辑精选歌单", "艺人歌单", "厂牌歌单", "用户创作歌单"]
        case "youtube-music", "youtube":
            return ["流派歌单", "情绪歌单", "场景歌单", "活动歌单", "编辑精选歌单", "艺人歌单", "厂牌歌单", "用户歌单", "MV合集"]
        case "applemusic":
            return ["编辑精选歌单", "流派歌单", "情绪歌单", "场景歌单", "New Music Daily", "艺人歌单", "厂牌歌单", "主题歌单", "影视原声歌单"]
        case "bilibili":
            return ["推荐歌单", "音乐合集", "精选音乐", "宝藏音乐推荐"]
        default:
            return []
        }
    }

    static func exploreChartNames(for provider: MusicProvider) -> [String] {
        switch provider.rawValue {
        case "netease":
            return ["热歌榜", "新歌榜", "飙升榜", "原创榜", "听歌识曲榜", "华语榜", "欧美榜", "日韩榜", "民谣榜", "电子榜", "摇滚榜", "古典榜", "说唱榜"]
        case "qq":
            return ["热歌榜", "新歌榜", "飙升榜", "流行指数榜", "内地榜", "港台榜", "欧美榜", "日韩榜", "说唱榜", "摇滚榜", "电子榜", "民谣榜", "影视金曲榜", "MV榜"]
        case "kugou":
            return ["热歌榜", "新歌榜", "飙升榜", "内地榜", "港台榜", "欧美榜", "日韩榜", "DJ舞曲榜", "古风榜", "说唱榜", "摇滚榜", "影视金曲榜", "MV榜"]
        case "qishui":
            return ["热歌榜", "新歌榜", "飙升榜", "华语榜", "欧美榜", "日韩榜", "说唱榜", "电子榜", "摇滚榜", "民谣榜"]
        case "kuwo":
            return ["热歌榜", "新歌榜", "飙升榜", "先锋榜", "流行榜", "影视榜", "语种榜", "内地榜", "港台榜", "欧美榜", "日韩榜", "说唱榜", "电子榜", "古风榜"]
        case "bodian":
            return ["热歌榜", "新歌榜", "飙升榜", "华语榜", "欧美榜", "日韩榜", "说唱榜", "摇滚榜", "电子榜"]
        case "migu":
            return ["尖叫热歌榜", "尖叫新歌榜", "原创榜", "内地榜", "港台榜", "欧美榜", "日韩榜", "彩铃榜", "KTV榜", "网络榜", "MV榜", "新专辑榜"]
        case "spotify":
            return ["Top Charts全球榜", "各国家/地区榜", "Virals病毒榜", "New Music Friday新歌榜", "各流派榜"]
        case "youtube-music", "youtube":
            return ["全球Top Charts", "各国家/地区榜", "热门歌曲榜", "MV榜", "趋势榜", "新歌榜"]
        case "applemusic":
            return ["Top 100全球榜", "各地区榜", "流派榜", "新歌榜", "年度榜单", "MV榜"]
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
            guard seen.insert(id).inserted,
                  !result.contains(where: { $0.headline == title }) else { return }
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

        if provider.isBilibiliSearchProvider {
            let entries = [
                ("每日音乐推荐", "每日音乐推荐"),
                ("宝藏音乐推荐", "宝藏音乐推荐"),
                ("热门歌曲", "热门歌曲"),
                ("宝藏歌曲", "宝藏歌曲"),
                ("音乐合集", "音乐合集"),
                ("精选音乐", "精选音乐")
            ]
            for (title, query) in entries where provider.supports(.searchSongs) {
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
            return result
        }

        switch provider.rawValue {
        case "netease":
            add(id: "core:default", title: "默认模式", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:familiar", title: "熟悉模式", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:explore", title: "探索模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "qq":
            add(id: "core:default", title: "默认模式", caption: "直接播放", action: .qqScene)
            add(id: "core:familiar", title: "熟悉模式", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:explore", title: "探索模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "kugou":
            add(id: "core:default", title: "默认模式", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:familiar", title: "熟悉模式", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:fresh", title: "尝鲜模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "bodian":
            add(id: "core:default", title: "默认模式", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:familiar", title: "熟悉模式", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:explore", title: "探索模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "kuwo":
            add(id: "core:default", title: "默认模式", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:familiar", title: "熟悉模式", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:explore", title: "探索模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "migu":
            add(id: "core:default", title: "默认模式", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:familiar", title: "熟悉模式", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:explore", title: "探索模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "spotify":
            add(id: "core:daily-mix", title: "Daily Mix", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:discover-weekly", title: "Discover Weekly", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "core:release-radar", title: "Release Radar", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "youtube-music", "youtube":
            add(id: "core:supermix", title: "Supermix", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "core:discover-mix", title: "Discover Mix", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "core:new-release-mix", title: "New Release Mix", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        case "applemusic":
            add(id: "core:favorites-mix", title: "Favorites Mix", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "core:new-music-mix", title: "New Music Mix", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "core:chill-mix", title: "Chill Mix", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "other-modes", title: "其他模式", caption: "进入独立页", action: .open(.aggregate(.qishuiModes(provider))))
        default:
            break
        }

        switch provider.rawValue {
        case "qq":
            add(id: "shortcut:guess", title: "猜你喜欢", caption: "直接播放", action: .qqScene)
            add(id: "shortcut:daily30", title: "每日30首", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:collected", title: "百万收藏", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "shortcut:artist", title: "歌手漫游", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:new", title: "新歌推荐", caption: "直接播放", action: .roamingMode(provider, "daily"))
        case "kugou":
            add(id: "shortcut:guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:daily", title: "每日推荐", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:collected", title: "百万收藏", caption: "直接播放", action: .roamingMode(provider, "familiar"))
        case "qishui":
            add(id: "shortcut:guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:daily", title: "每日推荐", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:radio", title: "私人电台", caption: "直接播放", action: .roamingMode(provider, "fm:default"))
            add(id: "shortcut:new", title: "新歌推荐", caption: "直接播放", action: .roamingMode(provider, "daily"))
        case "kuwo":
            add(id: "shortcut:guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:daily", title: "每日推荐", caption: "进入独立页", action: .open(.aggregate(.daily(provider))))
            add(id: "shortcut:private-fm", title: "私人FM", caption: "直接播放", action: .roamingMode(provider, "fm:default"))
            add(id: "shortcut:radio", title: "个性电台", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:new", title: "新歌推荐", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:similar-songs", title: "相似歌曲", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
        case "bodian":
            add(id: "shortcut:guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:daily", title: "每日歌单", caption: "进入独立页", action: .open(.aggregate(.daily(provider))))
            add(id: "shortcut:radio", title: "场景电台", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:new", title: "新歌推荐", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:similar-songs", title: "相似歌曲", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
        case "migu":
            add(id: "shortcut:private-fm", title: "私人FM", caption: "直接播放", action: .roamingMode(provider, "fm:default"))
            add(id: "shortcut:ai", title: "AI听荐模式", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:daily", title: "每日推荐", caption: "进入独立页", action: .open(.aggregate(.daily(provider))))
            add(id: "shortcut:guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:youle", title: "YOU乐电台", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:addicted", title: "上瘾电台", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:different", title: "听见不同", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:treasure", title: "宝藏歌曲", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "shortcut:individual", title: "个推单曲", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:similar-songs", title: "相似歌曲", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
        case "spotify":
            add(id: "shortcut:dj", title: "AI DJ", caption: "进入连续播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:radio", title: "Radio", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:daylist", title: "Daylist", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:capsule", title: "Time Capsule", caption: "直接播放", action: .roamingMode(provider, "familiar"))
            add(id: "shortcut:drive", title: "Your Daily Drive", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:similar-songs", title: "相似歌曲", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
        case "youtube-music", "youtube":
            add(id: "shortcut:my-mix", title: "My Mix", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            add(id: "shortcut:artist-mix", title: "Artist Mix", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:genre-mix", title: "Genre Mix", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:activity-mix", title: "场景活动Mix", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:radio", title: "Radio", caption: "直接播放", action: .roamingMode(provider, "fm:default"))
            add(id: "shortcut:samples", title: "Samples", caption: "进入短视频发现流", action: .open(.searchKind(SearchKindRoute(
                query: "Samples", kind: .songs, source: .platform(provider)))))
            add(id: "shortcut:similar-songs", title: "相似歌曲", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
        case "applemusic":
            add(id: "shortcut:get-up", title: "Get Up! Mix", caption: "直接播放", action: .roamingMode(provider, "daily"))
            add(id: "shortcut:personal-radio", title: "个人电台", caption: "直接播放", action: .roamingMode(provider, "fm:default"))
            add(id: "shortcut:radio", title: "Apple Music 1及类型电台", caption: "直接播放", action: .roamingMode(provider, "explore"))
            add(id: "shortcut:replay", title: "音乐回忆/Replay", caption: "进入独立页", action: .open(.providerPlaylistCategories(provider)))
            add(id: "shortcut:similar-songs", title: "相似歌曲", caption: "直接播放", action: .roamingMode(provider, "similar"))
            add(id: "shortcut:similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
        default:
            break
        }

        if provider == .qishui {
            for scene in AggregateRecommendationModes.preferredScenes(for: provider, available: home.scenes) {
                add(
                    id: "scene:\(scene.id)",
                    title: scene.title,
                    caption: "听歌模式",
                    action: .qishuiScene(scene)
                )
            }
            if !home.scenes.isEmpty,
               home.scenes.count > AggregateRecommendationModes.preferredScenes(for: provider, available: home.scenes).count {
                add(
                    id: "other-modes:\(provider.rawValue)",
                    title: "其他模式",
                    caption: "平台返回的其他场景",
                    action: .open(.aggregate(.qishuiModes(provider)))
                )
            }
        } else if provider == .netease {
            if home.isSignedIn, provider.supports(.intelligenceList) {
                add(id: "heartbeat", title: "心动模式", caption: "智能推荐", action: .roamingMode(provider, "heartbeat"))
            }
            if provider.supports(.personalFM), !home.scenes.isEmpty {
                for scene in AggregateRecommendationModes.preferredScenes(for: provider, available: home.scenes) {
                    add(
                        id: "scene:\(scene.id)",
                        title: scene.title,
                        caption: "私人漫游",
                        action: .platformScene(provider, scene)
                    )
                }
                let extraSceneCount = home.scenes.count - Set(AggregateRecommendationModes
                    .preferredScenes(for: provider, available: home.scenes)
                    .map(\.id)).count
                if extraSceneCount > 0 {
                    add(
                        id: "other-modes:\(provider.rawValue)",
                        title: "其他模式",
                        caption: "平台返回的私人漫游场景",
                        action: .open(.aggregate(.qishuiModes(provider)))
                    )
                }
            }
            if provider.supports(.dailySongs), !home.daily.isEmpty {
                add(
                    id: "daily:\(home.id)",
                    title: home.dailyTitle,
                    caption: "每日推荐",
                    action: .open(.aggregate(.daily(provider))),
                    tracks: home.daily
                )
            }
            if provider.supports(.recommendedSongs) {
                add(id: "guess", title: "猜你喜欢", caption: "直接播放", action: .roamingMode(provider, "recommended"))
            }
            if provider.supports(.personalizedSuggestions), !home.suggestions.likedTracks.isEmpty {
                add(
                    id: "similar-songs",
                    title: "相似歌曲",
                    caption: "直接播放",
                    action: .open(.aggregate(.liked(provider))),
                    tracks: home.suggestions.likedTracks
                )
            }
            if provider.supports(.similarArtists), provider.supports(.artistDetail) {
                add(id: "similar-artists", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }
        } else {
            if provider.homeModules.contains(.scenes), !home.scenes.isEmpty {
                let preferred = AggregateRecommendationModes.preferredScenes(for: provider, available: home.scenes)
                let preferredIDs = Set(preferred.map(\.id))
                for scene in preferred {
                    add(
                        id: "scene:\(provider.rawValue):\(scene.id)",
                        title: scene.title,
                        caption: "推荐模式",
                        action: .platformScene(provider, scene)
                    )
                }
                if home.scenes.contains(where: { !preferredIDs.contains($0.id) }) {
                    add(
                        id: "other-modes:\(provider.rawValue)",
                        title: "其他模式",
                        caption: "平台返回的全部场景",
                        action: .open(.aggregate(.qishuiModes(provider)))
                    )
                }
            }
            if provider == .qq, provider.supports(.personalFM) {
                add(id: "guess:\(provider.rawValue)", title: "猜你喜欢", caption: "直接播放", action: .qqScene)
            }
            if provider.supports(.dailySongs), !home.daily.isEmpty {
                add(
                    id: "daily:\(home.id)",
                    title: home.dailyTitle,
                    caption: "每日推荐",
                    action: .open(.aggregate(.daily(provider))),
                    tracks: home.daily
                )
            }
            if provider.supports(.personalizedSuggestions), !home.suggestions.likedTracks.isEmpty {
                add(
                    id: "similar-songs:\(provider.rawValue)",
                    title: "相似歌曲",
                    caption: "直接播放",
                    action: .open(.aggregate(.liked(provider))),
                    tracks: home.suggestions.likedTracks
                )
            }
            if provider.supports(.similarArtists), provider.supports(.artistDetail) {
                add(id: "similar-artists:\(provider.rawValue)", title: "相似艺人", caption: "直接播放", action: .similarArtists(provider))
            }

            for slot in home.songSlots {
                guard case .songs(let tracks) = home.discovery.contents[slot], !tracks.isEmpty else { continue }
                add(
                    id: "home-songs:\(provider.rawValue):\(slot.rawValue)",
                    title: provider.homeTitle(for: slot),
                    caption: "推荐歌曲",
                    action: .open(.aggregate(.discovery(provider, slot))),
                    tracks: tracks
                )
            }
        }

        return result
    }
}
