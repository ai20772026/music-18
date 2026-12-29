# 首页（推荐与探索）

[返回架构说明](README.md)

首页的推荐和探索职责分离。推荐页只提供个性化播放、平台模式和每日推荐入口；探索页只提供歌单货架与榜单。具体内容均以平台已声明的能力和接口返回为准，不按平台名称补造入口。

## 推荐页

`IOSAggregateRecommendationPage` 按平台展示 `HomeRecommendationCard`。模型包含平台、页面、模块类型、标题/副标题、封面、点击行为、播放方式、跳转目标、数据来源和内容加载状态；播放中的加载、失败与播放状态由卡片视图结合播放器状态呈现。

每日推荐进入独立页面；歌曲推荐和相似歌曲/艺人使用当前平台 API 返回的歌曲并交给原生播放队列；连续电台和场景模式调用平台原生播放能力。普通歌单、雷达和排行榜不属于推荐卡片；仅平台声明的 `radios` 模块作为电台播放入口处理。缺少对应能力或接口未返回内容时不显示卡片；加载失败保留已有内容并允许重试，已完成但无内容时显示空状态。

## 平台如何声明内容

平台描述（`PlatformDescriptor`）给出首页模块顺序 `homeModules` 与栏位 `homeFeed`（标题、版式 `songs` / `playlists`、是否需要登录、缺失是否视为空）；插件经 `coda.home@1` 提供数据，界面按版式渲染，不判断具体平台。类型定义见 `Core/API/Shared/Platform/Models/HomeSection.swift`，插件侧写法见[开发说明书](../../PluginSDK/GUIDE.md#codahome1-首页)。

## 加载与隔离

每个平台一个 `AggregateProviderHome`，各模块并行加载、互不阻塞；请求在该平台的作用域内发出（`MusicProviderContext.scope`），账号切换后的旧结果丢弃。刷新失败保留上次内容；接口成功返回空列表时清除旧的动态模式/货架。

## 探索页

`ExploreView` 使用 `ExploreShelves` 展示所有已启用平台提供的榜单和 `PlatformExplore.exploreShelves` 歌单货架。`PlatformToplists` 返回的平台全部榜单通过 `MusicLibrary.toplists()` 加载；歌单货架按接口返回的类型聚合并支持分页、失败重试和空状态。探索页不展示私人 FM、AI DJ、Radio 等个性化连续播放功能。动态货架或榜单接口未提供内容时不创建固定入口。

原网易云首页的接口与版块规则见[历史记录](../archive/native-platforms/home-discovery-modules.md)。
