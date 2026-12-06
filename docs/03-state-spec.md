# 状态规则与不变式

本文是产品核心规则、状态机、生命周期恢复与安全不变式的唯一权威规格源，作为下一阶段为 UI 与规则层构建 TLA+ 形式化验证的依据。macOS 现行规则层（`minicpm-macos/Packages/MiniCPMDuplexCore`）及归档跨端草案（`apps/Packages/MiniCPMCore` 与 `apps/web/src/core`）均须遵守本规格。

全双工实时会话的状态机见 [全双工实时会话](09-live-session.md)。

## 核心安全不变式

以下 10 条性质在任何用户操作、异步回调交错与异常退出路径下都必须成立，对应 TLA+ 的全局 `INVARIANT`：

| 编号 | 不变式名称 | 形式化含义 |
|---|---|---|
| `I1` | 隐私去向真实性 | 当 `place = remote ∧ remoteURL ≠ "" ∧ ¬offlineMode` 时，`privacyStatement` 必须等于 `sendingTo(remoteHost)`；当 `place = local ∧ backupOn` 时，声明必须包含备份事实，绝不宣称“不离开设备” |
| `I2` | 故障不静默切换运行位置 | 任何模型未启动、下载失败、载入内存不足、网络异常或请求超时，都绝不改变 `place`（尤其严禁从 `local` 自动切到 `remote`） |
| `I3` | 离线模式绝对优先 | `offlineMode = true` 时，远程发送、联网搜索、模型下载、云备份上传/恢复/删云及崩溃报告全部阻断且不报成功，也不自动切回本机 |
| `I4` | 单计算槽与单条排队互斥 | 16 GiB 基准机型默认同时仅常驻一个已载入模型（切换必先排空并卸载旧模型）；未来 32 GiB+ 机型若开放受明确统一内存预算约束的只读权重常驻池，仍须严格满足：**全局同时最多只有一个活跃计算槽位**（进行中回答 `reply ≠ nil` 或非 `已结束` 实时会话）且切换模型/形态前必经排空栅栏（`jobs == 0`）。等待模型、切换或预处理期间最多排队 1 条请求，第 2 次发送留在输入框；删除对话、离开非空临时对话、切后台或用户切换运行位置时必须结算/取消原排队，绝不产生孤立回答或将旧排队自动发往新位置 |
| `I5` | 临时对话零落盘零记忆 | `isTemporary = true` 的对话永不创建 Workspace 目录、永不写入持久化快照/录音/媒体/记忆、永不进入云备份或导出；临时图片仅驻留内存（禁用另存为），离开非空临时对话立即清除内存与预览/灯箱且无撤销 |
| `I6` | 载入崩溃防重启循环 | 若启动时存在上次未清除的载入崩溃标记（`loadMarker ≠ nil`），本次启动禁止自动载入该模型，清掉标记并停在提示态，等待用户手动重试或换模型 |
| `I7` | 联网记录真实性 | 只有外部网络请求真正发出后（确认搜索、发起下载、云备份上传完成或发送崩溃报告），才允许写入 `networkLog`；被拦截、取消或未接入服务绝不留痕 |
| `I8` | 锁定态与录屏遮盖不暴露内容 | 处于应用锁锁定态（`isLocked = true`）或录屏遮盖态时，底层对话内容与无障碍树不得暴露正文、附件与浮层 |
| `I9` | Workspace 资产所有权与安全回收 | 路径严格禁止越权遍历与符号链接逃逸（拒绝 `..`、绝对路径或路径分隔符，打开文件遵循 `O_NOFOLLOW`）；临时对话离开、移除未发送附件时立即回收；macOS 普通对话统一按独立 Workspace 目录管理，取消卡片内独立删除录音入口——侧栏删除对话保留 7 秒撤销窗口、到期后原子删除整个 `<conv-uuid>/` 目录及关联旧录音，设置「隐私与数据 → 存储管理」中移除单个会话、托管模型（仅限 `Models/` 子目录，绝不删外部导入目录）或未关联历史录音均须确认后立即执行；损坏快照/元数据禁止触发清理；跨会话异步导入或离线转写任务绑定原 `(conversationID, sessionID)`，目标会话已删除时取消并丢弃结果，绝不复活已删工作区 |
| `I10` | 备份串行互斥与删云先关备份 | 备份仅传递 `BackupContents`（非临时非空对话、记忆及引用附件），绝不包含草稿、偏好或访问令牌；上传/恢复/删云操作串行互斥（`backupOperation`）；删除云端副本必先关闭备份再删除，删除失败保持关闭与副本可重试状态；上传中途关闭并立即撤销时，须等旧取消任务结束再重启上传；因离线中断的备份在退出离线且备份仍开启时恢复上传 |

## 状态变量与代码映射

| 概念变量 | 值域 | iOS (`AppModel.swift`) | Web (`types.ts`) |
|---|---|---|---|
| `place` | `{local, remote}` | `place: Place` | `backend: Place` |
| `remoteURL` | 字符串（空或主机地址） | `remoteURL: String` | `remote.url: string` |
| `offlineMode` | 布尔 | `prefs.offlineMode: Bool` | `prefs.offlineMode: boolean` |
| `canRunLocal` | 布尔 | `device?.canRun: Bool?` | `device.canRunLocal: boolean` |
| `isResponding` | 布尔 | `isResponding: Bool` | `engine: 'ready' \| 'offline'` |
| `installed` | 已下载选项 ID 集合 | `installed: Set<String>` | `installed: string[]` |
| `currentModel` | 模型选项 ID 或空 | `currentOptionID: String?` | `model: string \| null` |
| `loadedModel` | 已载入 ID 或空 | `loadedOptionID: String?` | `loaded: string \| null` |
| `loadingModel` | 载入中 ID 或空 | `loadingOptionID: String?` | `loading: string \| null` |
| `swapFrom` | 切换前原模型 ID 或空 | `swapFromOptionID: String?`（`ModelLifecycle`，转发自 `AppModel`） | `swapFrom: string \| null` |
| `swapFail` | `{id, restoredTo}` 或空 | `swapFailure: SwapFailure?` | `swapFail: {id, cold} \| null` |
| `loadCrashed` | 载入崩溃选项 ID 或空 | `crashedLoadOptionID: String?` | `loadCrashed: boolean` |
| `download` | `{id, status}` 或空 | `download: DownloadState?` | `dl: Download \| null` |
| `reply` | `{conversationID, itemID}` 或空 | `reply: ReplyState?` | `reply: {conversationId, itemId} \| null` |
| `queued` | `{conversationID, userID}` 或空 | `isQueued` + `queuedConversationID` / `queuedUserID` | `queued: boolean` |
| `backupState` | `{isOn, status, hasCloudCopy}` + `backupOperation` | `backup: BackupState` + `backupOperation: BackupOperationKind`（`BackupCoordinator`） | 待接入 |
| `isLocked` | 布尔 | `isLocked: Bool` | 不适用 |

## 派生状态与界面投影

### 1. 运行能力状态（`backendState`）

按自上而下顺序短路求值：
1. `place = remote ∧ remoteURL = ""` → `remoteNotSet`
2. `place = remote ∧ offlineMode = true` → `offlineMode`
3. `place = local ∧ canRunLocal = false` → `noGPU`
4. `isResponding = false` → `notResponding`
5. `place = local ∧ currentModel ∉ installed` → `noModel`
6. 其余情况 → `ready`

- **阻断发送（`cannotSend`）**：`backendState ∈ {remoteNotSet, offlineMode, noGPU, noModel}` 时禁止进入发送流程，保留草稿。
- **允许落入可重试消息**：`backendState = notResponding` 时允许点击发送，消息留流中并标 `failed = true`。

### 2. 隐私声明投影（`privacyStatement`）

| 条件 | 投影状态 | 文案语义 |
|---|---|---|
| `place = remote ∧ remoteURL = ""` | `remoteNotSet` | 还没设置在线备用，内容不会发送 |
| `place = remote ∧ remoteURL ≠ "" ∧ offlineMode` | `offlineBlocksRemote` | 离线模式开着，内容不会发送 |
| `place = remote ∧ remoteURL ≠ "" ∧ ¬offlineMode` | `sendingTo(remoteHost)` | 内容会发送到 `<host>` 处理 |
| `place = local ∧ backupOn` | `onDeviceBackedUp` | 只在这台设备上处理，记录备份到你的 iCloud |
| `place = local ∧ ¬backupOn` | `onDevice` | 只在这台设备上处理，内容不会离开 |

### 3. 顶部状态（`headStatus`）与状态横幅优先级（`banner`）

- **顶部状态**：`loadingModel ≠ nil ∧ loadedModel = nil` → `preparing`；`loadingModel ≠ nil ∧ loadedModel ≠ nil` → `switching`；`current.isTemporary` → `temporary`；其余 → `place(model, isRemote)`。
- **状态横幅（`banner`）全序优先级**（输入框上方一次只显示最高一条）：
  1. 权限被拒绝（麦克风 / 摄像头）
  2. 在线备用 / 远程未配置（`remoteNotSet`）
  3. 离线模式挡住远程（`offlineMode`）
  4. 设备或浏览器跑不了本机模型（`noGPU`）
  5. 连不上本机模型或远程服务（`notResponding`）
  6. 模型未下载或下载中（`downloading` / `modelMissing`）
  7. 换模型载不下或冷启动失败（`swapFailed`）
  8. 上次载入时应用退出（`crashedLoading`）
  9. 正在准备冷启动模型（`preparing`）
  10. 正在切换模型（`switching`）
  11. 其他对话占用实时会话（下阶段）
  12. 上次实时会话意外结束（下阶段）
  13. 发送崩溃报告询问

## 原子动作与状态转换

### 模型准备、切换与载入崩溃

```mermaid
stateDiagram-v2
  [*] --> Unloaded: 启动
  Unloaded --> CrashedHold: 发现 loadMarker (I6)
  Unloaded --> Preparing: 自动准备
  CrashedHold --> Preparing: 用户点再试一次或发送
  Preparing --> Ready: 载入成功
  Preparing --> ColdFailed: 失败 (restoredTo = nil)
  ColdFailed --> Preparing: 用户点重试
  Ready --> Switching: 确认换用 (先卸载旧模型)
  Switching --> Ready: 新模型成功
  Switching --> RollbackLoading: 载入失败或取消 (回退原模型)
  RollbackLoading --> Ready: 原模型重新载入成功
  RollbackLoading --> ColdFailed: 原模型也失败
```

- **就地确认防误触与 `⌘K` 端侧预算预览**：macOS `⌘K` 模型切换器顶部提供单行 6 pt 统一内存预算尺（悬停或方向键预览目标模型水位与超限原因），分离展示本机文件态与内存槽位态，并支持就地一键载入已备妥模型或释放内存；设置「模型」页提供默认关闭的「打开应用时自动载入上次模型」开关（冷启动仅判定一次，失败绝不切换 `place` `I2`）。
- **对话内按需切模型、能力缺口引导与 `MiniCPM-o` 混合模式**：允许在同一条对话中途切到更趁手的专才模型（如从 `MiniCPM-o` 切至 `MiniCPM5` 写脚本，或切至 `MiniCPM-V` 看图），**保留完整对话记录、未发送草稿与已附加文件**，并在非临时时间线与 `trace.jsonl` 记录 `.modelSwitch` 节点。当用户触发当前模型不支持的模态时，拦截发送、保留输入内容，就地给出一步切至具备对应能力模型的提示，**绝不静默自动切模型或切运行位置（`I2` / `L4`）**。后续规划（`FB-04`）要求 `MiniCPM-o` 自身同时保留非语音文字/图片对话模式，支持用户先用文字或图片铺垫上下文，再无缝切入全双工实时语音续聊。
- **取消与回退**：取消切换时终止当前载入并把 `currentModel` 改回原模型重新载入（旧模型已先释放）。换模型失败有原模型时自动切回并带出 `swapFailure(failed, restoredTo)`；冷启动失败（`restoredTo = nil`）时原排队随载入挂起或结算。
- **下载生命周期**：状态集合 `{running, paused, waitingForWiFi, failed, verifying, badFile, finished}`。同一系列模型在磁盘仅留一种规格；首次下载取消直接退回选模型页；离线模式禁止启动下载。

### 发送、图片预处理、排队与定向重试

- **草稿持久化与恢复**：普通对话草稿随文本/附件变化延迟落盘并随退后台刷新，新建对话不复用其他对话的草稿；关闭“保存历史”时一并排除草稿恢复。
- **图片预处理语义**：图片加入即启动 `prepareImage`；未完成可发送并排队等待；**若预处理失败，绝不跳过图片只发纯文字生成，而是将对应消息标为可重试失败**。
- **单条排队结算**：排队期间若删除该对话、离开非空临时对话、应用退后台或用户切换运行位置，立即取消排队（不产生孤立回答，删除后点撤销把原排队消息恢复为可重试而非隐式自动执行；切运行位置不把旧排队自动发往新位置）。
- **精准定向重试与重新生成**：
  - `retrySend(itemID)` 只回答用户选中的失败消息，而非默认最后一条失败消息。
  - 若期间用户已切换运行位置，重试消息发出前必须在该消息之前插入 `PlaceMark`。
  - 重试旧消息或重新生成不会吞掉其后同一对话内的其他失败消息。

### 在线备用（运行位置）与备份串行生命周期

- **运行位置切换**：`setPlace(next)` 只由用户手动触发（`I2`）；在本地与远程间首次跨越后，新消息前写入不可删除的 `PlaceMark`。按 [隐私与合规](04-privacy.md#在线备用) 要求，开启在线备用或更换地址须经过开启前说明与同意并记录主机与时间。
- **备份串行状态机**：遵循 `I10`，`enableBackup` / `backUpNow` / `restoreBackup` / `deleteCloudCopy` 共享 `backupOperation` 互斥锁，受 `offlineMode` 前置拦截。`disableBackup` 先取消并等待进行中的 `backupUploadTask` 结束再关闭，此时点撤销可重启上传。

### 意外退出恢复与隐私锁

- **非实时崩溃**：载入中退出下次启动停在 `crashedLoading` 横幅（`I6`）；回答中退出保留已写文字标“模型中断了，回答到这里”并支持接着写；崩溃报告询问在横幅执行且离线时不问。
- **应用锁**：满足 `appLock ∧ lockService.isAvailable` 时启动即锁，退后台停止回答与排队并记录离开时间，回前台超时先关浮层再锁定（`I8`）。

## 原型状态入口与自动化验证

- **原型汇总与参数**：打开 [`states.html`](../states.html) 查看按场景分组的状态卡片；全量查询参数以 [`index.html`](../index.html) 末尾 `Boot` 注释为准。
- **自动化回归套件**：
  - Swift 规则与恢复测试：[`RulesTests.swift`](../apps/Packages/MiniCPMCore/Tests/MiniCPMCoreTests/RulesTests.swift)、[`FlowRecoveryTests.swift`](../apps/Packages/MiniCPMCore/Tests/MiniCPMCoreTests/FlowRecoveryTests.swift) 与 [`StateMachineVerificationTests.swift`](../apps/Packages/MiniCPMCore/Tests/MiniCPMCoreTests/StateMachineVerificationTests.swift)。
  - 原型无头浏览器流回归：[`tools/check-flows.mjs`](../tools/check-flows.mjs)。
- **通用验收条件**：浅色 / 深色 / 增强对比度、6 套主题、多窗口宽度（`360 / 390 / 768 / 1280 / 1512`）、四语最长文案、Dynamic Type 最大动态字体、仅键盘与读屏无障碍。

## TLA+ 首批验证切入点与当前待对齐项

以下为当前实现对照本规格的已知差距，作为下一步 TLA+ 建模与客户端代码对齐的重点：

| 检查项 | 当前状态 | 目标要求 |
|---|---|---|
| `cannotSend` 对 `remoteNotSet` 的处理 | **已对齐**：Web `selectors.ts` 与 iOS `AppModel.swift` 均阻断 `.remoteNotSet`，保留草稿并引导设置地址 | 统一拦截发送、保留草稿并引导设置地址 |
| 在线备用开启前同意流 | 当前 `AppModel` / `store.ts` 切换远程仍为直接切换+撤销 | 按合规要求改为开启前确认同意并记录 `host` 与同意时间 |
| `can(_:)` 能力交集 | **已对齐**：iOS `AppModel.can(_:)` 已收紧为 `supportedCapabilities ∩ currentOption.capabilities`（当前阶段仅 `[.image, .video]`） | 收紧为“当前版本支持 ∩ 模型能力”，防止新模型文件越界打开隐藏功能 |
| 模型切换卸载中间态与排空栅栏 | **已对齐**：iOS 已拆出 `swapFromOptionID` 与 `loadPhase`（`ModelLifecycle`），切换立即清 `loadedOptionID`，并经 `Engine.drain()` 排空在途生成与图片预处理后再 `unload`/`load`；`BackupCoordinator` 串行互斥与离线复检已通过 TLC 验证与反例回放 | 消除 `loadedOptionID` 两态混用歧义并保证原生排空与备份串行互斥 |
| “清除全部”撤销策略 | iOS 立即清除且不可撤销；Web（当前暂停）存在撤销轻提示 | 统一为确认后清除、不可撤销 |
