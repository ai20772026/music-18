import Foundation
import Testing
@testable import CodaCore

@MainActor @Suite struct AggregateRecommendationModesTests {
    @Test func personalRoamingModesAreProviderSpecificAndOrdered() {
        #expect(AggregateRecommendationModes.quickModes(for: .netease).map(\.title) == [
            "默认模式", "熟悉模式", "探索模式"
        ])
        #expect(AggregateRecommendationModes.quickModes(for: .qq).map(\.id) == [
            "fm:default", "familiar", "similar"
        ])
        #expect(AggregateRecommendationModes.quickModes(for: .kugou).count == 3)
        let kuwo = MusicProvider(rawValue: "kuwo")
        #expect(kuwo.map { AggregateRecommendationModes.quickModes(for: $0).count } == 3)
        #expect(AggregateRecommendationModes.quickModes(for: .qishui).isEmpty)
    }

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
}
