// CUSTOM: coda02-port - provider recommendation cards are built only from registered
// capabilities and data returned by the active platform/plugin.
import Foundation

enum ProviderRecommendationCatalog {
    static func exploreOtherCategories(for provider: MusicProvider) -> [String] {
        []
    }

    static func exploreChartNames(for provider: MusicProvider) -> [String] {
        []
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
