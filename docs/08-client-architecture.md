# 客户端架构

本文说明真实客户端（[`apps/`](../apps/)）的代码分层与共用接口契约。产品规则、状态机与安全不变式以 [状态规则与不变式](03-state-spec.md) 和 [隐私与合规](04-privacy.md) 为准。

现阶段为第一阶段初版客户端：界面、状态机与产品规则均为真实实现，模型推理、下载与外部系统服务由模拟实现驱动。**注意**：当前 `Engine` 与 `ModelStore` 契约仅覆盖文字与单图问答，尚未包含 LES 专家调度与完整测量字段，在 `backend/` 路线定案前不预先扩建通用后端框架，选型确定后再按实证需求演进接口。

## 仓库结构与三层分层

| 路径 | 内容 |
|---|---|
| [`index.html`](../index.html)、[`docs/`](../docs/)、[`tokens/`](../tokens/) | 设计原型与唯一规格源 |
| [`apps/MiniCPM.xcworkspace`](../apps/MiniCPM.xcworkspace) | 统一组织 macOS、iOS 工程与 `apps/Packages/` 共用 SwiftPM 包 |
| [`apps/ios/`](../apps/ios/README.md) | 真实 iOS 客户端薄壳（SwiftUI，最低 iOS 27，仅 macOS 构建）；组合 `MiniCPMUI` 组件，带 `.sensoryFeedback` 触感反馈与紧凑宽度工具栏收口 |
| [`apps/macos/`](../apps/macos/README.md) | 独立 macOS 客户端（SwiftUI + `NSViewRepresentable`，最低 macOS 27）；单主窗 `Window`、`@SceneStorage`、`.window` 菜单栏面板、固定侧栏独立 `Settings`、Dock 拖放、`MacComposerTextView` |
| [`apps/Packages/MiniCPMUI/`](../apps/Packages/MiniCPMUI/) | 7 个垂直域共享 UI 包：`Foundation`（Metrics/Actions/Attachments/Speech/Fonts/Adaptive）、`Brand`、`ConversationKit`、`ResourceKit`、`ModelSwitchKit`、`MetricsKit`、`SettingsKit`、`OnboardingKit`，以及 `#if DEBUG` `Previews/`（`-gallery` 陈列台）与 `MiniCPMUI` 共享 `Colors.xcassets` / `Localizable.xcstrings`（`Bundle.module`）。严格无壳，不含 sheet/popover/inspector/`NavigationStack` |
| [`apps/web/`](../apps/web/README.md) | Web 客户端初版骨架（Vite、React、TypeScript；当前暂停演进） |
| [`tools/tokens.mjs`](../tools/tokens.mjs) | 校验全主题对比度与色相规则，通过后同步到原型与 `apps/` |

各端采用完全对称的三层结构，便于规则逐条对照：

```mermaid
flowchart TD
  UI[界面层：SwiftUI 或 React] --> Store[规则层：AppModel 或 AppStore]
  Store --> Engine[Engine：设备探测、载入、图片预处理、流式生成]
  Store --> Models[ModelStore：目录、下载、移除]
  Store --> Persist[Persistence：本机快照与恢复]
  Store --> Services[Services：搜索、系统动作、备份、导出导入、应用锁、设备状态]
  Engine -.模拟实现.-> Stub[StubEngine]
  Models -.模拟实现.-> Stub2[StubModelStore]
```

**规则层与界面框架解耦**：Apple 端规则层在 [`apps/Packages/MiniCPMCore/`](../apps/Packages/MiniCPMCore/)（已声明支持 iOS 27 与 macOS 27，不依赖 SwiftUI，用 `swift test` 运行 15 套 77 项测试及 TLA+ 回归）；Web 规则层在 [`apps/web/src/core/`](../apps/web/src/core/)。Apple 端共享文案与组件在 `MiniCPMUI`（`MiniCPMCopy`、`MiniCPMCopy+Resources` 与 `Resources/Localizable.xcstrings`，显式绑定 `Bundle.module`），iOS 与 macOS 各用 `typealias Copy = MiniCPMCopy` 并只在各自 App 保留平台外壳与权限文案（`InfoPlist.xcstrings`），Rules 层只输出类型化状态。`MiniCPMUI` 之上，iOS 和 macOS 各自组装平台外壳，同一条规则两端对照实现。

## 阶段范围与数据兼容

第一阶段仅实现看图模型、文字对话、图片/文件附件与拍照提问；实时会话、语音回复与全能模型入口按能力隐藏，不显示“即将推出”。

数据结构已为下阶段预留扩展性：每条模型回答记录生成它的模型名；对话条目使用可扩展联合类型，读取历史遇到未知条目类型时直接跳过而不报错。

## 模型与系统接口契约

### 1. 推理与模型管理（`Engine` & `ModelStore`）

Apple 端定义在 [`MiniCPMCore/Engine.swift`](../apps/Packages/MiniCPMCore/Sources/MiniCPMCore/Engine.swift)，Web 定义在 [`apps/web/src/engine/types.ts`](../apps/web/src/engine/types.ts)。本机与在线备用是同一个 `Engine` 接口的两个实例，**规则层只响应用户手动切换，绝不在失败时自动切换**。

| 接口 | 方法 | 契约说明 |
|---|---|---|
| `Engine` | `probe()` | 检测本机运行能力、内存与可用空间（读不到返回空而非 `0`，iOS 额外返回 `isResponding`）；目前尚不承担逐 token 性能跟踪 |
| `Engine` | `load(optionId)` | 载入已下载模型；一次仅一个，内存不足抛 `outOfMemory` 由规则层回退 |
| `Engine` | `unload()` | 释放当前模型内存（切换或空闲释放时调用） |
| `Engine` | `prepareImage(file)` | 图片加入草稿即启动预处理，返回不透明句柄；预处理失败禁止跳过图片生成 |
| `Engine` | `generate(request)` | 流式生成，产出 `text`、`memory`、`askSearch`、`action`、`cut`、`done`；支持取消并保留已出文字 |
| `Engine` | `drain()` | 等待在途 `generate()` 生产者任务彻底退出后，再允许 `unload()`、`load()` 或下一次生成（提供默认空实现） |
| `ModelStore` | `catalog(device)` | 读取硬件配置后列出可选下载项 |
| `ModelStore` | `installed()` | 返回已下载选项 ID（每个型号最多保留一种规格） |
| `ModelStore` | `download(optionId)` | 产出状态流（`running/paused/waitingForWiFi/failed/verifying/badFile/finished`）与控制句柄 |
| `ModelStore` | `remove(optionId)` | 删除本地模型文件 |

- **`GenerateRequest`**：含 `modelId`、`system`、`messages`（完整历史由引擎按上限截断）、`params`、`thinking`、`highDetail`、`canRemember`。
- **`done` 与测量扩展**：目前只回传 `tokensPerSecond` 与 `seconds`；运行详情所需的首字用时、内存峰值与 LES 测量字段待后端路线确认后补充。
- **`EngineError`**：收敛为 `unavailable`、`outOfMemory`、`network`、`notInstalled`，界面文案由规则层映射。

### 2. 系统服务与备份数据隔离（`Services`）

iOS 已将外部与系统能力收进 [`MiniCPMCore/Services.swift`](../apps/Packages/MiniCPMCore/Sources/MiniCPMCore/Services.swift) 的 `AppServices` 协议集合，未接入实现抛 `notConnected`，界面提示“这项还没接入”且不修改状态：
- `SearchService`（用户确认后发请求并写联网记录）
- `SystemActionService`（定时通知与写备忘录）
- `BackupService`（iCloud 备份、恢复与删云）
- `ArchiveService`（导出与导入）
- `AppLockService`（打开时验证）
- `DeviceConditionService`（录屏与发热监听）

**备份内容隔离约定**：本机持久化的 `Snapshot` 包含可恢复的普通草稿，但 `BackupService` 不接收 `Snapshot`；上传与恢复统一使用 `BackupContents`（仅非临时非空对话与记忆），引用附件由服务迁移并在恢复返回前准备好，草稿、偏好与令牌绝不进备份，且真实上传必须响应任务取消。

## 模拟实现与接入指引

- **模拟实现**：`StubEngine` 与 `StubModelStore` 复现载入等待、流式输出、取消、内存不足与断连，并通过特定消息前缀（“记住……”“查一下……”“每天……提醒我……”）触发对应卡片。
- **Apple 端接入**：选定计算后端后再实现 `Engine`、`ModelStore` 与 `AppServices` 各协议并传入 `AppModel`（`refs/minicpm-v-apps` 中的 `MTMDWrapper` 仅作社区实现参考，不锁定技术路线）。启动参数与模拟器验证见 [`apps/ios/README.md`](../apps/ios/README.md)。
- **Web 端接入（当前暂停）**：`Engine` / `ModelStore` 只传可序列化数据与 `AbortSignal` 以便放入 Worker；模型存 OPFS 并申请持久化存储；多线程 WebAssembly 需 COOP/COEP 响应头（GitHub Pages 默认不支持 **[待实测]**）。

## 第一阶段尚待移植到客户端的功能

- **两客户端均待补**：主题视觉接入、测量行与运行详情真实接入、对照原图、回答产物与思考折叠、崩溃报告询问，以及 [隐私与合规](04-privacy.md) 中的 P0/P1 合规预留项。
- **iOS 待补项**：见 [`apps/ios/README.md`](../apps/ios/README.md#现在没有的)。
- **Web 暂缓项**：PWA 离线缓存、四语抽取与系统服务接口（随 Web 轨道恢复再同步）。
