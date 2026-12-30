import Foundation
import Testing
@testable import CodaCore

@MainActor @Suite struct AggregateRecommendationModesTests {
    @Test func dynamicScenePreferencesOnlyUseModesTheProviderActuallyOffers() {
        let scenes = [
            QishuiListeningScene(title: "默认", mode: "default", sceneID: 1),
            QishuiListeningScene(title: "熟悉", mode: "familiar", sceneID: 2),
            QishuiListeningScene(title: "新鲜", mode: "fresh", sceneID: 3),
            QishuiListeningScene(title: "跑步", mode: "running", sceneID: 4)
        ]
        let modes = AggregateRecommendationModes.preferredScenes(for: .netease, available: scenes)
        #expect(modes.map(\.title) == ["默认模式", "熟悉模式", "探索模式"])
        #expect(modes.map(\.mode) == ["default", "familiar", "fresh"])
    }

    @Test func missingProviderModesAreNotInvented() {
        let scenes = [QishuiListeningScene(title: "跑步", mode: "running", sceneID: 4)]
        #expect(AggregateRecommendationModes.preferredScenes(for: .netease, available: scenes).isEmpty)
    }

    @Test func nativeExploreCategoriesAndChartsAreNotLeftBlank() {
        let qq = MusicProvider(rawValue: "qq")!
        #expect(ProviderRecommendationCatalog.exploreOtherCategories(for: qq).isEmpty)
        #expect(ProviderRecommendationCatalog.exploreChartNames(for: qq).isEmpty)

        let spotify = MusicProvider(rawValue: "spotify")!
        #expect(ProviderRecommendationCatalog.otherModeNames(for: spotify).contains("AI DJ"))
        #expect(ProviderRecommendationCatalog.exploreChartNames(for: spotify).isEmpty)

        let netease = MusicProvider(rawValue: "netease")!
        #expect(ProviderRecommendationCatalog.otherModeNames(for: netease).contains("深夜治愈"))
        #expect(ProviderRecommendationCatalog.otherModeNames(for: netease).contains("散步漫游"))

        let bodian = MusicProvider(rawValue: "bodian")!
        #expect(ProviderRecommendationCatalog.otherModeNames(for: bodian).contains("City Walk"))
        #expect(ProviderRecommendationCatalog.otherModeNames(for: bodian).contains("自习室"))
    }
}
