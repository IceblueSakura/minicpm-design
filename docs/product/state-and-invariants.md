# 状态规则与安全不变式

本文是 MiniCPM 个人助理（v2.0）核心状态机、恢复规则与安全不变式 `I1–I12` 的唯一权威规格源，作为规则层与 TLA+ 形式化验证的依据。全双工实时会话四轴状态机与 `L1–L5` 详见 [live-session.md](live-session.md)，Agent Loop 与意图路由契约见 [agent-routing-context.md](agent-routing-context.md)。

## 核心安全不变式（`I1–I12`）

以下 12 条性质在任何用户操作、异步回调交错、工具调用与异常退出路径下都必须成立，对应 TLA+ 全局 `INVARIANT`：

| 编号 | 不变式名称 | 形式化含义 |
|---|---|---|
| `I1` | 隐私去向真实性 | 当 `place = remote ∧ remoteURL ≠ "" ∧ ¬offlineMode` 时，`privacyStatement` 必须等于 `sendingTo(remoteHost)`；当 `place = local ∧ backupOn` 时，声明必须包含云备份事实，绝不宣称“不离开设备” |
| `I2` | 运行位置绝不静默切换 | 任何模型未就绪、下载失败、内存不足、路由失败、网络异常或超时，都绝不自动改变 `place`（严禁从 `local` 静默切到 `remote`；此条专指运行位置，与本机专才模型间的透明自动意图路由区分） |
| `I3` | 离线模式绝对优先 | `offlineMode = true` 时，一切外部网络请求（联网搜索、模型下载、云备份上传/恢复/删云、崩溃报告及未来远程备用）全部硬阻断且不报成功，也不自动改变 `place` |
| `I4` | 单计算排空栅栏与单条排队互斥 | 全局同时最多只有一个活跃计算槽位（进行中回答 `reply ≠ nil` 或非 `已结束` 实时会话）；任何跨模型切换或单/双工切换前必经排空栅栏（`jobs == 0`）。等待模型、切换或附件预处理期间最多排队 1 条请求，第 2 次发送留在输入框；删除对话、离开非空临时对话或用户切换运行位置时立即取消原排队，绝不产生孤立回答或把旧排队发往新位置 |
| `I5` | 临时对话零落盘、零记忆、零索引 | `isTemporary = true` 的对话永不创建 Workspace 目录，永不写入快照、双轨录音、媒体、显式全局记忆、持久工具缓存或系统外部索引，永不进云备份与导出；临时捕获现场与图片仅驻留内存（禁用另存为），离开非空临时对话立即清零且无撤销 |
| `I6` | 载入崩溃防重启循环 | 若启动时存在上次未清除的载入崩溃标记（`loadMarker ≠ nil`），本次启动禁止自动载入该模型，清除标记并停在提示态，等待用户手动重试或换模型 |
| `I7` | 联网记录真实性 | 只有外部网络请求真正发出后（确认搜索、发起下载、云备份上传完成或发送崩溃报告），才允许写入 `networkLog`；被离线阻断、取消或未接入服务绝不留痕 |
| `I8` | 锁定态与录屏遮盖不暴露内容 | 处于应用锁锁定态（`isLocked = true`）或录屏遮盖态时，底层对话内容与无障碍树不得暴露正文、附件、工具摘要与浮层 |
| `I9` | Workspace 资产与外部索引安全回收 | 路径严格防越权遍历与符号链接逃逸（拒绝 `..`、绝对路径或路径分隔符，打开文件遵循 `O_NOFOLLOW`）；临时对话离开与移除未发送附件立即回收；普通对话删除后立即屏蔽应用内检索，7 秒撤销窗口到期后原子删除整个 `<conv-uuid>/` 目录及关联旧录音，并异步提交外部系统索引注销（失败入持久化重试队列，不宣称跨系统原子同步）；存储管理移除会话、托管模型（仅限受管 `Models/` 目录，绝不删外部导入目录）或一键清空隐私数据须确认后立即执行；损坏元数据禁止触发误清理；跨会话异步导入或离线转写绑定 `(conversationID, sessionID)`，目标已删时取消并丢弃结果，绝不复活工作区 |
| `I10` | 备份串行互斥与删云先关备份 | 备份仅传递 `BackupContents`（非临时非空对话、显式记忆及引用附件），绝不包含草稿、偏好、模型权重、可重建索引或访问令牌；上传/恢复/删云操作串行互斥（`backupOperation`）；删云必先关备份再删，失败保持关闭与可重试状态；上传中途关闭并立即撤销须等旧取消结束再重启；因离线中断的备份在退出离线且备份仍开时恢复上传 |
| `I11` | Agent 工具作用域最小权限与副作用确认 | 本机只读工具（Tier 1）仅在「本轮用户显式附带/选定来源 ∪ 用户授权目录白名单」内可自动执行，由代码层独立校验权限、最大步数、字节与超时上限，并强制过滤敏感密码剪贴板标记及锁屏/安全输入/隐私黑名单窗口，每次调用在对话步骤留痕；越界只读访问必须硬拦截并弹一次性确认；所有带外部副作用的动作（Tier 2：写文件、UI 自动执行、定时通知、写备忘录、联网搜索）必须逐次显式确认具体目标与后果，绝不静默执行 |
| `I12` | 跨模型路由上下文连续与可覆写 | 非通话自动路由或通话话轮边界用户确认转交前，必须先经 `I4` 排空并通过 `ContextHandoffEnvelope` 交接上下文且不丢失草稿与显式附带现场；界面必须透明标明实际服务的模型并随时允许用户手动切模型或锁定当前模型；若目标模型未安装或超出硬件预算，不静默失败，降级由当前可用模型承接或就地引导 |

## 核心概念状态变量

| 概念变量 | 值域 | 说明 |
|---|---|---|
| `place` | `{local, remote}` | 运行位置（当前阶段固定 `local`，保留 `remote` 护栏） |
| `remoteURL` | 字符串 | 未来在线备用主机地址（当前为空） |
| `offlineMode` | 布尔 | 离线模式开关（优先阻断一切外网，`I3`） |
| `installed` | 模型 ID 集合 | 本机文件态已备妥的专才模型集合 |
| `routingMode` | `{auto, locked}` | 模型调度模式：非通话自动意图路由 vs 用户锁定当前模型（`I12`） |
| `currentModel` | 模型 ID 或空 | 当前选中或路由目标模型 |
| `loadedModel` | 模型 ID 或空 | 当前内存已驻留的主力模型 |
| `loadingModel` | 模型 ID 或空 | 正在载入的模型 |
| `swapFrom` | 模型 ID 或空 | 切换前的原模型（用于失败回退） |
| `swapFail` | `{id, restoredTo}` 或空 | 切模型或冷启动失败上下文 |
| `loadCrashed` | 模型 ID 或空 | 检测到上次载入崩溃标记（`I6`） |
| `download` | `{id, status}` 或空 | 模型托管下载状态 |
| `capturedChips` | 预览芯片列表 | 本轮附现场唤起捕获的本地内存预览项（发送前不送模、不落盘） |
| `reply` | `{conversationID, itemID, modelID}` 或空 | 当前活跃单工生成槽位 |
| `toolLoop` | `{phase, stepCount, pendingApproval}` | 轻量 Agent Loop 当前状态（与 `reply` 绑定生命周期） |
| `handoffSuggestion` | `{targetModel, reason}` 或空 | 全双工话轮边界的非阻塞专才转交建议（锁定模型时必为空） |
| `queued` | `{conversationID, userID}` 或空 | 单条等待排队消息（`I4`） |
| `systemIndexEnabled` | 布尔 | 自身普通会话系统索引捐赠开关 |
| `backupState` | `{isOn, status, hasCloudCopy}` + `backupOperation` | 云备份串行状态机（`I10`） |
| `isLocked` | 布尔 | 应用生物识别/密码锁状态（`I8`） |

## 派生状态与界面投影

### 1. 运行能力状态（`backendState`）

按自上而下顺序短路求值：
1. `place = remote ∧ remoteURL = ""` → `remoteNotSet`
2. `place = remote ∧ offlineMode = true` → `offlineMode`
3. `isResponding = false` → `notResponding`
4. `place = local ∧ installed = ∅`（或锁定模型未安装且无可用降级模型） → `noModel`
5. 其余情况 → `ready`

- **阻断发送（`cannotSend`）**：`backendState ∈ {remoteNotSet, offlineMode, noModel}` 时禁止进入发送流程，保留草稿与预览芯片。
- **允许落入可重试消息**：`backendState = notResponding` 时允许点击发送，消息留流中并标 `failed = true`。

### 2. 隐私声明投影（`privacyStatement`）

| 条件 | 投影状态 | 文案语义 |
|---|---|---|
| `place = remote ∧ remoteURL = ""` | `remoteNotSet` | 还没设置在线备用，内容不会发送 |
| `place = remote ∧ remoteURL ≠ "" ∧ offlineMode` | `offlineBlocksRemote` | 离线模式开着，内容不会发送 |
| `place = remote ∧ remoteURL ≠ "" ∧ ¬offlineMode` | `sendingTo(remoteHost)` | 内容会发送到 `{host}` 处理 |
| `place = local ∧ backupOn` | `onDeviceBackedUp` | 只在这台设备上处理，记录备份到你的 iCloud |
| `place = local ∧ ¬backupOn` | `onDevice` | 只在这台设备上处理，内容不会离开 |

### 3. 顶部状态与状态横幅全序优先级

- **顶部状态**：`loadingModel ≠ nil ∧ loadedModel = nil` → `preparing`；`loadingModel ≠ nil ∧ loadedModel ≠ nil` → `switching`；`current.isTemporary` → `temporary`；其余展示 `routingMode` 与当前服务模型。
- **状态横幅（`banner`）全序优先级**（输入框上方一次只显示最高一条）：
  1. 系统权限被拒绝（麦克风 / 摄像头 / 录屏 / 辅助功能）
  2. 在线备用未配置（`remoteNotSet`，未来预留）
  3. 离线模式挡住网络操作（`offlineMode`）
  4. 连不上本机模型引擎（`notResponding`）
  5. 模型未下载或下载中（`downloading` / `modelMissing`）
  6. 换模型载不下或冷启动失败（`swapFailed`）
  7. 上次载入时应用意外退出（`crashedLoading`，`I6`）
  8. 正在准备冷启动模型（`preparing`）
  9. 正在切换专才模型（`switching`，含自动路由切换）
  10. 其他对话占用实时会话（`L4`）
  11. 上次实时会话意外结束（`L5`）
  12. 发送崩溃报告询问（离线不问）

## 核心状态机

### 1. 模型准备、自动意图路由与切换回退

```mermaid
stateDiagram-v2
  [*] --> Unloaded: 启动
  Unloaded --> CrashedHold: 发现 loadMarker (I6)
  Unloaded --> Preparing: 手动加载 / 启开自动载入 / 路由触发
  CrashedHold --> Preparing: 用户点再试或换模型
  Preparing --> Ready: 载入成功
  Preparing --> ColdFailed: 失败 (restoredTo = nil)
  ColdFailed --> Preparing: 用户点重试
  Ready --> RoutingEval: 非通话收到新请求 (routingMode = auto)
  RoutingEval --> Ready: 保持当前模型 或 目标不可用优雅降级
  RoutingEval --> Switching: 命中其他已就绪专才 (先经 I4 排空并封装 ContextEnvelope)
  Ready --> Switching: 用户手动切换 或 通话边界确认转交
  Switching --> Ready: 新模型就绪并开始生成
  Switching --> RollbackLoading: 载入失败或取消 (回退原模型)
  RollbackLoading --> Ready: 原模型恢复就绪
  RollbackLoading --> ColdFailed: 原模型也失败
```

- **非通话自动路由（`routingMode = auto`）**：收到新请求时评估路由目标；命中其他已备妥且适配的专才模型时，经 `I4` 排空并组装 `ContextHandoffEnvelope` 自动切换，界面透明展示切换进度与服务模型（`I12`）。目标未安装或超预算时优雅降级并附轻量引导。
- **锁定模式（`routingMode = locked`）**：跳过 `RoutingEval`，严守用户手动选定模型；遇硬模态缺口时保留草稿并给出就地一步切换提示。
- **活跃实时通话边界（`L4`）**：实时会话非 `已结束` 时严禁直接进入 `Switching`；仅在话轮边界呈现非阻塞 `handoffSuggestion`，确认后停采停播并排空结束本段实时会话，再进入 `Switching` 交接继续。
- **下载生命周期**：`{running, paused, failed, verifying, badFile, finished}`；离线模式阻断下载（`I3`）。

### 2. 轻量 Agent Loop 有界执行与审批状态机

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Running: 模型发起工具调用 (步数 < 上限)
  Running --> Validating: 代码层校验作用域与策略 (I11)
  Validating --> Executing: Tier 0 或 作用域内授权 Tier 1
  Validating --> WaitingApproval: 越界 Tier 1 或 任意 Tier 2 动作
  Validating --> DeniedResult: 权限被拒 / 命中隐私黑名单 / 离线阻断
  WaitingApproval --> Executing: 用户点确认允许
  WaitingApproval --> DeniedResult: 用户拒绝
  Executing --> ToolDone: 返回截断受控结果 (记录步骤留痕)
  Executing --> ToolTimeout: 超时或读取错误
  DeniedResult --> Idle: 结构化错误回传模型降级处理
  ToolDone --> Idle: 结果回注模型继续生成
  ToolTimeout --> Idle: 超时信息回传模型降级处理
  Running --> Cancelled: 用户停止 / 切对话 / 删除对话
  WaitingApproval --> Cancelled: 用户停止 / 切对话 / 删除对话
  Executing --> Cancelled: 用户停止 / 切对话 / 删除对话
  Cancelled --> Idle: 丢弃未提交结果，保留已获文字与留痕
```

- **有界防死循环**：单次用户请求强制受最大工具步数、单次返回字节上限与单工具超时约束；达到上限时注入收敛提示让模型基于已有信息作答。
- **取消安全性**：用户点击停止、发送新指令、删除对话或离开临时对话时，立即取消在途工具句柄并丢弃迟到回调，绝不向已删或已切换会话写残留（`I5` / `I9`）。

### 3. 预览芯片、草稿、附件预处理、排队与定向重试

- **预览芯片生命周期**：仅驻留内存；点 `×` 即销毁且永不送模；取消输入或切离临时对话清零；仅在点击发送后随该条消息送模并按会话属性决定是否归档。
- **草稿与附件预处理**：普通对话草稿延迟落盘，新建对话不复用其他草稿；附件加入即启动预处理，**预处理失败绝不跳过附件只发纯文字，而是标为可重试失败**。
- **单条排队与定向重试**：排队期间删除对话、离开非空临时对话或切换运行位置立即取消排队（`I4`）；`retrySend(itemID)` 只重跑所选失败消息，不吞掉后续其他失败消息。

### 4. 备份串行、意外退出与隐私锁

- **备份串行状态机**：遵循 `I10`，所有备份操作共享 `backupOperation` 互斥锁，受 `offlineMode` 前置拦截。
- **意外退出恢复**：载入中退出下次停在 `crashedLoading`（`I6`）；回答或工具循环中退出保留已写文字与已完成工具步骤，标“模型中断了，回答到这里”并支持接着写。
- **应用锁**：满足 `appLock ∧ lockService.isAvailable` 时启动即锁，退后台停止生成、工具循环与排队，回前台超时先关浮层再锁定（`I8`）。

## TLA+ 形式化验证重点

| 验证域 | 核心核验性质 |
|---|---|
| 模型路由、排空与回退 | `I4` / `I12`：自动路由、手动切换、取消切换与冷启失败回退全路径下 `jobs == 0` 排空与单条排队无孤立回答 |
| 实时通话边界转交专才 | `L4` / `L2` / `L3` / `I12`：实时进行中不硬切，确认转交先停采停播再排空结束，重回语音不自动恢复采集且复核路由 |
| Agent Loop 权限、审批与取消 | `I11` / `I5` / `I9`：越界 Tier 1 与全部 Tier 2 未经确认绝不执行；`WaitingApproval` / `Executing` 期间删除或离开临时对话零写入残留 |
| Workspace 删除与外部索引注销 | `I9` / `I5`：7 秒撤销窗口、撤销恢复、到期删本地目录、异步注销外部索引失败重试与跨会话任务不复活已删目录 |
| 备份串行互斥与离线复检 | `I10` / `I3`：持续随云备份真机适配保持 TLC 回归 |
