# 探索页

[返回架构说明](README.md)

探索首页 `ExploreView` 为每个启用的 provider 显示推荐歌单、其他歌单和排行榜入口。所有入口由插件实际声明的 API/能力决定；Bilibili 在没有榜单 API 时提供明确标注的视频搜索回退。

## 统一数据模型

- `ExploreShelf`：平台侧的 `title`、不透明 `feed` 标识和 `tier`（推荐、热门、编辑精选、风格）。平台负责解释自己的 feed ID。
- `ExploreCategory`：按同名聚合多个 provider 的 `ExploreShelf`；每个来源保留自己的 provider/feed。
- `ExplorePage`：当前页 `playlists` 与可选 `next` cursor；cursor 的 offset、before 和曝光 ID 由 provider API 解释。
- `ExploreCategoryModel.Item`：歌单摘要与其来源 provider；列表去重后按平台轮流展示。

## 首页卡片与点击行为

1. **推荐歌单**：先使用平台声明的首页 playlist discovery slot；否则使用 Explore API 的推荐 shelf；若平台支持 `recommendedPlaylists` 但没有 Explore shelves，使用真实推荐歌单 API 回退。
2. **其他歌单**：进入 provider 的全部非推荐 Explore 分类。Bilibili 插件没有分类 API 时，依其 playlist/video search 能力提供分类名称搜索入口。
3. **排行榜**：平台声明 `.toplists` 时进入完整榜单页，展示 API 返回的榜单并复用原榜单详情和分页播放。Bilibili 无 `.toplists` 但支持视频搜索时，按榜单/分区名称搜索视频；页面明确说明这不是榜单接口返回的真实排行榜。
4. 歌单卡片打开现有 playlist detail；卡片上的播放操作沿用 `ExplorePlayback` 与平台播放服务。

## 请求与页面状态

- `ExploreCatalog` 获取平台 shelves；动态分类刷新失败不伪造分类，也不清除仍可用的上次内容。
- `ExploreCategoryModel.refresh` 按来源并行请求首屏；后续 `loadMore` 使用各 provider 的 cursor。下一页按轮次交错展示平台，并按 playlist ID 去重。
- 首次加载显示进度；无内容且请求成功后显示空状态；请求失败在无可展示内容时显示错误和重试；仍有内容时优先保留内容，继续分页或展示错误，不让一个 provider 的失败阻断其他 provider。
- toplist 路由复用已有 `HomeViewModel` 加载状态、错误重试与真实榜单数据。Bilibili 搜索回退结果只表示名称搜索结果，不标注为官方榜单数据。

插件契约见 [PluginSDK 开发说明](../../PluginSDK/GUIDE.md) 与 [首页](home-page.md)。
