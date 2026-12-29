# 首页（推荐）

[返回架构说明](README.md)

更新：2026-12-12。首页聚合所有已启用平台的推荐（`Features/Home/AggregateHomeView.swift`、`AggregateHomeModel.swift`），内容全部来自平台插件。没有启用任何平台时显示「无内容」。

## 页面顺序

1. 精选卡片行：各平台的每日推荐、雷达等合成一行。
2. 插件声明的听歌场景模式；连续场景流按 provider 与账号隔离。
3. 歌曲分区：根据喜爱歌曲的相似推荐，以及平台声明为歌曲版式的栏位。
4. 歌单分区（已出现在精选卡片里的歌单不重复）。
5. 新碟。
6. 歌手。

同一类分区按账号管理中的平台顺序排列。

## 平台如何声明内容

平台描述（`PlatformDescriptor`）给出首页模块顺序 `homeModules` 与栏位 `homeFeed`（标题、版式 `songs` / `playlists`、是否需要登录、缺失是否视为空）；插件经 `coda.home@1` 提供数据，界面按版式渲染，不判断具体平台。类型定义见 `Core/API/Shared/Platform/Models/HomeSection.swift`，插件侧写法见[开发说明书](../../PluginSDK/GUIDE.md#codahome1-首页)。

场景模式仅在插件声明场景列表和连续场景 feed 能力时提供；用户可用模式、推荐内容、探索分类和榜单由插件实际返回的数据决定。没有对应 API 时不生成静态成功结果。

## 推荐卡片交互契约

iOS 根页 `IOSAggregateRecommendationPage` 按 provider 展示 `IOSProviderRecommendationCard`。卡片数据来自 `AggregateHomeModel.featureSlots`、该 provider 的 `AggregateProviderHome` 和实际发现栏位；推荐功能的统一模型为 `AggregateFeature`：

- `id`：provider 内稳定的动作标识；`provider`：动作所属平台。
- `coverURL`：真实歌曲/歌单封面，可为空；`headline`、`caption`、`detail`：标题、辅助说明和平台信息。
- `tracks`：已加载的播放内容，可为空；为空时播放入口应打开对应页面或等待真实数据，不能构造成功结果。
- `action`：`open(Destination)` 导航，`fm(provider)`/`qqScene` 启动平台连续推荐，`listeningScene(provider, scene)` 播放真实场景，`heartbeat(provider)` 启动收藏歌曲心动推荐，`playTracks`/`playPlaylist` 直接播放已加载歌曲/歌单。

场景卡的常用模式按插件返回的 `mode`/标题识别；基础模式之外的场景进入“其他模式”页。`coda.home@1` 的 `getListeningScenes` 与 `getSceneFeed` 必须同时存在才能启用场景；场景缓存按 provider 和账号隔离，续播与播放记录也在对应 provider scope 中执行。网易云心动模式需插件支持 `intelligenceList` 且用户有收藏歌曲。相似歌曲/艺人只有在插件声明相应能力并返回可播放歌曲后才显示直接播放动作。

每日推荐进入歌曲列表页；该页显示真实 `.styles` Explore shelves 和平台已声明的新歌/重温栏位。QQ、酷狗的每日歌曲动作按产品定义直接播放；其他平台仍进入每日歌曲页。平台专属混合歌单只有在首页 API 实际返回相应歌单后才转换为直接播放。

## 推荐页状态

- 初次加载：没有可用卡片时显示骨架；`AggregateProviderHome.hasLoaded` 表示首轮模块加载已经结束。
- 有内容：功能卡使用实时 `AggregateFeature` 动作；点击直接播放前验证已有 track/playlist 内容。
- 加载完成但无内容：显示“暂无推荐内容”；加载失败时显示错误和重试，不无限显示成功形态的骨架。
- 场景详情页区分加载、错误（可重试）、空列表和真实场景列表；每日歌曲页显示加载、错误、空列表及筛选结果。

## 加载与隔离

每个平台一个 `AggregateProviderHome`，各模块并行加载、互不阻塞；请求在该平台的作用域内发出（`MusicProviderContext.scope`），账号切换后的旧结果丢弃。刷新失败保留上次内容。

原网易云首页的接口与版块规则见[历史记录](../archive/native-platforms/home-discovery-modules.md)。
