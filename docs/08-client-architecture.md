# 客户端架构

本文定义 MiniCPM macOS 桌面客户端拆分后的**多仓库拓扑、仓内模块分层与抽象接口契约**。产品规则、状态机与安全不变式以 [状态规则与不变式](03-state-spec.md)、[隐私与合规](04-privacy.md) 及 [全双工实时会话](09-live-session.md) 为准。

> **架构核心原则**：面向单人主力维护与多分支/多 Agent 并行开发，采用 **「3 个独立仓库 + 1 个活跃 Git Submodule + macOS 仓内 4 个 SwiftPM 本地包」** 的边界划分——跨异构工具链与独立演进节奏切仓库/Submodule，仓内 Swift 组件靠 SwiftPM 编译期边界 + `git worktree` 并行，避免高频改接口时的 submodule 指针漂移。iOS 已有其他团队独立开发，本架构不再为 iOS 维护跨端 Swift 包。

## 多仓库拆分拓扑（2026-12-05 已落地收敛）

```mermaid
flowchart TB
    subgraph R1["仓 1：minicpm-design（本仓：设计权威源）"]
        D["docs/ · index.html · states.html\ntokens/*.json · tools/tokens.mjs\ndocs/assets/style/（23 张定稿图）· backend/ · refs/"]
    end

    subgraph R2["仓 2：omni-duplex（并行开发已停止 · App 反馈驱动）"]
        E["原生推理核心 · TLA+ 规约 · 沙盒 Helper\nOmniSessionHost（F0-2/F0-3/F1-1a/b 已就绪）"]
    end

    subgraph R3["仓 3：minicpm-macos（独立 macOS 桌面个人助手仓）"]
        SUB["git submodule: vendor/omni-duplex\n（唯一活跃 submodule，锁死协议与 Helper 打包脚本）"]
        P1["Packages/MiniCPMDesign\n纯视觉地基：6 主题 Colors · ThemeEnvironment\nBrandMark · 双轨波形常量 · 图表语义色 · L10n"]
        P2["Packages/MiniCPMDuplexCore（纯 Swift · swift test）\n多模型槽位 ModelProfile · 会话容器 · I1-I10 / L1-L5\n抽象 AssistantRuntime / MediaHost + 仿真运行时"]
        P3["Packages/MiniCPMMacMedia（纯 macOS 硬件层）\nAudioHost AEC/路由/双轨录播 · ScreenCaptureKit · 相机\n（自带独立 mac-media-probe 探针）"]
        P4["Packages/MiniCPMDuplexUI（纯 SwiftUI 组件层）\n伴侣 HUD · ⌘K 切模型 · 主窗/回放\n⌘I 检查器 / ⌥⌘P Swift Charts 性能监测窗"]
        APP["App/MiniCPM.xcodeproj（薄装配层）\nWindow · 非抢焦 NSPanel · MenuBarExtra · Settings\nOmniDuplexAdapter（最外层引擎适配）· 签名打包"]

        P1 --> P4
        P2 --> P4
        P2 --> P3
        P1 --> APP
        P2 --> APP
        P3 --> APP
        P4 --> APP
        SUB --> APP
    end

    R1 -. "scripts/sync-tokens.sh\n显式单向同步 Token 与设计基线" .-> P1
    R2 == "git submodule（SHA 钉死）" ==> SUB
    R3 -. "真实使用体验与需求反馈\n（docs/integration-and-roadmap.md）" .-> R2
```

| 仓库 / 模块 | 职责与隔离边界 | 并行开发与验证手段 |
|---|---|---|
| **`minicpm-design`（本仓）** | 共享设计规范、交互原型、`tokens/*.json` 校验源、23 张真机效果图基线、`backend/` 实验与 `refs/` 只读参考仓；原 `apps/` 已封存为拆仓前归档参考。 | `node tools/tokens.mjs`、`node tools/check-flows.mjs` |
| **`omni-duplex`** | C++/Metal/TLA+ 全双工推理内核、沙盒 Helper 与 Swift 通信包。预集成里程碑（`F0-2` / `F0-3` / `F1-1a` / `F1-1b`）完成后**已停止独立并行开发**，转为仅由 `minicpm-macos` 接入与实机体验反馈拉动演进。 | 独立 CTest / TLA+ / Swift Test；变更后由 `minicpm-macos` 显式 bump `vendor/omni-duplex` SHA |
| **`minicpm-macos` 仓内 `MiniCPMDesign`** | 纯视觉与本地化基础：6 主题资产、纸与器环境（含 `minicpmProminentPill`）、10 线品牌标、波形常量与安静精密仪器图表语义色。由 `sync-tokens.sh` 单向同步自 `minicpm-design`。 | 变更低频；与设计仓保持单向一致 |
| **`minicpm-macos` 仓内 `MiniCPMDuplexCore`** | **无 SwiftUI、无硬件、无 `OmniSessionHost` 依赖**的纯 Swift 规则层：承载 `ModelProfile`（多模型分工、16G/32G 预算与冷启动自动载入守卫）、`DeviceHardwareProfile`、每会话独立 Workspace 持久化（`conversation.json` / `trace.jsonl` / 多段通话 `sessions/` / `media/` + 旧格式兼容）、宏观流图 `ConversationFlowBuilder`、`TemporaryMediaVault`（`I5`）、`I1–I10` / `L1–L5`、抽象 `AssistantRuntime` / `MediaHost` 协议及高保真 `SimulationRuntime`（已彻底移除 `SceneID`）。 | `swift test` 秒级回归（当前 52 项通过），支持 32G 宿主机模拟 16G 内存上限，完全不依赖声卡与权重 |
| **`minicpm-macos` 仓内 `MiniCPMMacMedia`** | **纯 macOS 硬件媒体与本机存储宿主**（不依赖 UI 与引擎）：`AVAudioEngine` + `VoiceProcessingIO` AEC、`L1` 采集态真相、`L3` 路由监听、独立会话双轨录播（预存 72 柱波形与 `session.json` + 2 字节对齐精确 Seek + 墙钟时钟 + `I5` 物理旁路）、macOS 27 原生离线 `SpeechAnalyzer` 按需语音转写、`ConversationMediaArchiver`（图片/320px 缩略图/PDF 归档）、`LocalStorageInventory`（异步磁盘盘点与托管模型安全清理），以及 `ScreenCaptureKit` 截屏与未来连续视觉采集。 | `swift test`（当前 29 项通过）+ 自带 `mac-media-probe` CLI 硬件探针 |
| **`minicpm-macos` 仓内 `MiniCPMDuplexUI`** | **纯 SwiftUI 视图组件**（不依赖硬件与引擎）：伴侣浮条 HUD、可拖动双轨波形、实时控制条（含 `⌘V` 贴图预览确认）、主窗对话与 `对话 \| 流图` 宏观 Trace 视图、多图暗房灯箱、多模态侧栏、`⌘K` 切模型（含 6 pt 统一内存预算尺与键盘切槽）、`⌘I` 检查器（硬件签名与子模块态）、`⌥⌘P` 原生 `Swift Charts` 性能监测窗。 | 接高保真 `SimulationRuntime` 与 `WorkspaceMediaBridge` / `WorkspaceReplayBridge` 独立打磨视觉与交互 |
| **`minicpm-macos` 仓内 `MiniCPM.app`** | 薄桌面外壳装配：`Window`、非抢焦 `NSPanel`、`MenuBarExtra`、固定 8 页 `Settings`（含「隐私与数据」内嵌存储管理与「模型」页启动自动载入开关）、`MacDeviceHardwareProbe`（芯片/Metal/IOKit 供电采样）、`MacWorkspaceController`、唯一允许 `import OmniSessionHost` 的 **`OmniDuplexAdapter`** 以及签名打包脚本。 | `xcodebuild analyze`（0 warnings）、签名 `.app` 安装与 CUA 真机验收 |

### 历史草案代码迁移与原生构建策略

- **精选迁移 + 洁净重建**：`minicpm-macos` 已完成精选建仓，复用原 `apps/` 中稳定的桌面外壳、主题环境与 Markdown/代码块渲染，**彻底剥离全部 `#if os(iOS)` 条件编译**；核心状态机在 `MiniCPMDuplexCore` 中洁净实现；本仓 `apps/` 仅作历史归档参考，不再新增功能代码。
- **双模式轻量构建（针对 `vendor/omni-duplex`）**：`vendor/omni-duplex` 钉死 `OmniSessionHost` Swift API、Helper entitlements 与 staging 脚本；签名打包脚本默认支持直接传入本机外部已编译的 `omni-duplex-helper` 路径，或按需传入上游源码路径从 submodule 编译，默认预置参考音色随 `minicpm-macos` 仓固定管理，避免多 `git worktree` 重复编译重型 C++/Metal 目录。

## 抽象接口契约（多模型路由 + 与具体推理引擎解耦）

为避免单一全双工后端或阶段性接口反制个人助手演进，`MiniCPMDuplexCore` 只依赖抽象协议、`ModelProfile`（模型角色、能力与 16G/32G 内存档案）以及能力交集（`RuntimeCapabilities`）；任何功能入口严格按 **`模型支持 ∩ 运行时能力 ∩ 平台验证`** 交集开放，**故障绝不静默切换模型或运行位置（`I2` / `L4`）**。现阶段**只对接本机引擎与高保真仿真器，暂缓在线 API 接入**。

```mermaid
flowchart TD
  UI["MiniCPMDuplexUI + 桌面外壳\n伴侣 HUD · 菜单栏 · 主窗 ⌘K · 检查器 ⌘I · 性能窗 ⌥⌘P"] --> Core["MiniCPMDuplexCore\nModelProfile · I1-I10 / L1-L5 · 能力门控 · 四层测量"]
  Core --> MediaProto["协议：MediaHost"]
  Core --> RuntimeProto["协议：AssistantRuntime\nLiveSessionTransport + TurnBasedTransport"]
  Core --> Persist["Persistence & I9 附件/双轨归档"]
  Core --> Services["Services（系统能力 / 备份 / 锁 / 设备状态）"]
  MediaProto -.实现.-> MacMedia["MiniCPMMacMedia\nAVAudioEngine + VoiceProcessingIO · 路由 L3\nScreenCaptureKit · 相机 · 双轨录播（I5 旁路）"]
  RuntimeProto -.最外层薄适配.-> Adapter["OmniDuplexAdapter（App 层）\n沙盒 Helper 监管 · 故障 SIGKILL/reaped 隔离"]
  RuntimeProto -.高保真验证.-> Sim["SimulationRuntime（Core 内置）\n模拟多模型曲线 + 32G 模拟 16G 上限"]
  RuntimeProto -.按需专才后端.-> TextVisionEngine["未来/独立专才推理后端\nMiniCPM5（代码/长文）· MiniCPM-V（识图/文档）"]
  Adapter --> Engine["vendor/omni-duplex（App 反馈驱动）\n纯内存多模态引擎 · 默认零落盘"]
```

### 1. 媒体宿主契约（`MediaHost` —— 硬件真相唯一所有者）

1. **硬件采集与隐私真相（`L1`）**：独占麦克风、扬声器、摄像头与屏幕采集句柄；朱砂采集信号只能由实际处于活跃状态的硬件/屏幕采集管线驱动，绝不由引擎状态代报。
2. **音频处理与路由（`L3`）**：通过 `AVAudioEngine` + `VoiceProcessingIO` 提供外放 AEC、打断时本地播放环瞬时清空、12 Hz 双轨实时电平流，以及输出路由监听（耳机/私密设备切外放立即暂停，反方向不暂停）。
3. **普通会话双轨留存 vs 临时对话旁路（`I9` / `I5`）**：普通实时会话按统一时间轴录制用户与模型已播双轨音频并交由持久化层按 `I9` 归档与 7 秒撤销清理；临时对话（`I5`）在物理层完全不创建任何录音文件句柄。
4. **视觉与屏幕采集边界**：严格区分“本地取景预览”与“实际向引擎送入图像帧”，仅在真正送帧时激活画面采集态。

### 2. 运行时与推理引擎契约（`AssistantRuntime`）

由最外层适配器（如 `OmniDuplexAdapter`）实现，向上层暴露三组正交能力：

1. **模型档案与生命周期（`ModelProfile` + `ModelBundleLifecycle`）**：
   - 描述当前选中专才模型（如 `MiniCPM5`、`MiniCPM-V`、`MiniCPM-o`）的能力子集、推荐与实测内存占用、以及常驻状态（16 GiB 默认单槽常驻；未来 32 GiB+ 可开放受内存预算约束的只读权重常驻池，依然共享单一计算排空栅栏 `I4`）；
   - 分离**权重常驻加载**与**单次会话创建**（结束会话仅清理上下文，不重载大权重；支持本地安全书签只读目录导入校验、分阶段加载进度、按需/菜单栏一键释放内存）；
   - 沙盒 Helper 监管：看门狗检测悬停或崩溃（`Quarantined`）时先强杀并等待 `reaped` 彻底回收，再通知规则层回到未就绪态等待用户重试，同时分列上报 App 与子进程的 `phys_footprint`。
2. **全双工实时传输（`LiveSessionTransport`）**：
   - 上行控制：带背压许可的媒体单元投递（音频 PCM + 可选图像帧 + 可选文本注入）、打断当前代次、持续强制聆听（先听我说）、热更新运行期参数、排空挂起（`suspend`，保留上下文）、人工恢复（`resume`，`L2`）、冲刷尾音结束（`finish`）与强制中止（`abort`），以及支持自动插话时的播放前沿确认（`ack_playback`）与视觉分级/压力联动；
   - 下行事件：阶段进度、决策与模型文本流、独立内存音频帧、上下文水位与滑窗淘汰计数、各阶段实测耗时（缺失省略，不填 `0`）、挂起/恢复/关闭汇总与故障通知；
   - **引擎纯内存约束**：不显式开启调试开关时，引擎与子进程默认零落盘、不写含正文日志。
3. **单工多轮与图文/文档传输（`TurnBasedTransport`）**：
   - 与全双工传输平级并列：供 `MiniCPM5`、`MiniCPM-V` 或 `Omni` 单工模式共用，支持流式文本 delta、思考过程、单图/多图、文档附件、记忆/联网询问/系统动作卡片、取消并保留已出文字、以及完整四层单工耗时字段；
   - 与实时会话互斥租用计算槽位（遵守 `I4` 排空栅栏：等待在途任务归零后才允许切换会话形态或切换模型）；
   - 现阶段不接入在线 API，保留本机多后端与高保真 `SimulationRuntime` 实现同一抽象接口（支持在 32 GiB 本机模拟 16 GiB 安全预算上限），未来在线备用接入时沿用同一契约并严守 `I2`。

### 3. 系统服务与备份数据隔离（`AppServices`）

外部与系统能力收口为协议集合，未接入实现抛 `notConnected`，界面提示“这项还没接入”且不修改状态：
- `SearchService`（用户确认后发请求并写联网记录）
- `SystemActionService`（定时通知与写备忘录）
- `BackupService`（iCloud 备份、恢复与删云）
- `ArchiveService`（导出与导入）
- `AppLockService`（打开时验证）
- `DeviceConditionService`（录屏、发热与电量监听）

**备份内容隔离约定（`I10`）**：本机持久化的 `Snapshot` 包含可恢复的普通草稿，但 `BackupService` 仅接收 `BackupContents`（非临时非空对话、记忆及引用附件），草稿、偏好、模型权重与访问令牌绝不进备份，且真实上传必须响应取消。

## 三仓协作与反馈闭环

三仓拆分落地后，后续日常演进遵循“**设计先行定义 → `minicpm-macos` 双轨验证体验 → 定向反哺 `omni-duplex`**”闭环：

1. **规范与 Token 单向流**：视觉微调或图表语义色扩展先在 `minicpm-design/tokens/` 修改并通过 `node tools/tokens.mjs` 校验，再于 `minicpm-macos` 执行 `bash scripts/sync-tokens.sh ../minicpm-design`。
2. **App 驱动引擎反馈流**：`minicpm-macos` 同步推进“真机全双工接入（`F0-1`）”与“高保真多模型/性能面板探索”；使用中发现的协议痛点（如首音切片手感、单工/双工切换、细粒度内存分解、AEC 与播放确认匹配等）统一登记到 `../minicpm-macos/docs/integration-and-roadmap.md` 的需求反馈台账，再定向调整 `omni-duplex` 并显式更新 `vendor/omni-duplex` 子模块提交指针。

## 阶段进展与下一步计划（2026-12-07 基线 · 暂不执行待微调）

### 本轮已完成并真机验证的里程碑
1. **独立会话 Workspace 与宏观 Trace**：落地 `Conversations/<uuid>/{conversation.json, trace.jsonl, sessions/, media/}` 布局，兼容读取旧版平铺 JSON 与旧 `Recordings/`；主窗顶栏提供 `对话 | 流图` 宏观阶段卡片流；彻底移除无运行效果的 `SceneID`。
2. **双轨回放拖动、原生离线转写与历史多图闭环**：72 柱预存波形 + 2 字节对齐 PCM 精确 Seek（真实旧录音 CUA 复验通过）、声文联动高亮、macOS 27 原生离线 `SpeechAnalyzer` 按需转写（严格离线、跨会话安全写回，真机已安装语言包端到端识别 **[待实测]**）、历史图片/PDF 归档与多图暗房灯箱、文字框与实时通话双入口 `⌘V` 贴图（实时先预览确认）、侧栏多模态统计/重命名/访达打开，以及 8 页设置内「隐私与数据」存储管理（含托管模型 `Models/` 安全删除、外部目录只读取消关联与未关联历史录音对账清理）。
3. **端侧模型切换与信息展示升级（#2 / #5 / #3 / #4）**：全端统一「预估 / 实测 / 模拟 / 磁盘」口径（未载入不画假绿条）；`⌘I` / `⌥⌘P` 接入真实硬件与供电签名（实测读出 `Apple M5 · 32 GiB · Metal · 插电`）、视觉与 `n_ctx`/KV 子模块态；通话回放卡新增逐通单行实测简报；`⌘K` 切槽新增 6 pt 统一内存预算尺、悬停/方向键预览与超限解释、文件态/内存态分离及一键载入/释放内存；设置「模型」页新增默认关闭的「打开应用时自动载入上次模型」开关。

### 下一步计划（暂停执行，待用户补充微调后依次推进）
1. **本轮细节微调与真机待实测收口**：依据真机日常试用补充微调交互与文案，并补测三项硬件边界（已安装 Apple 离线语音包的端到端中文转录、插拔电源瞬时刷新、开启冷启动自动载入真实权重 **[待实测]**）。
2. **`FB-04`：`MiniCPM-o` 非语音文字/图片模式 + 实时通话 KV 上下文交接**：在 `omni-duplex` 补齐单轮非语音图文生成与前置历史预填 RPC，使真实模式下的 `MiniCPM-o` 也能先用文字或图片铺垫上下文，再无缝切入全双工实时语音续聊。
3. **本机托管模型自动下载与资产管理闭环**：基于已预留的 `Application Support/MiniCPM/Models/<model-id>/` 目录与存储管理界面，补齐自动下载、断点续传与校验闭环。
4. **多专才后端接入与端侧观测深化**：接入 `MiniCPM5` / `MiniCPM-V` 真实推理后端；视需要补齐顶栏隐私自检 Popover、`⌥⌘P` 跨重启持久化的本机多模型跑分基线，以及 `FB-01`–`FB-03` 真实权重实测。

## 本仓现有 `apps/` 快照说明（已归档基线）

当前仓库内保留的 `apps/` 目录属于拆仓前早期草案，已于 `minicpm-macos` 建仓后停止功能迭代，仅留作历史对照：

| 路径 | 现行状态 | 归属说明 |
|---|---|---|
| [`apps/macos/`](../apps/macos/README.md) | 早期 macOS 桌面外壳与 23 张视觉走查快照源 | 精选部分已迁入 `../minicpm-macos`，此处归档留存 |
| [`apps/Packages/MiniCPMCore/`](../apps/Packages/MiniCPMCore/) 与 [`MiniCPMUI/`](../apps/Packages/MiniCPMUI/) | 早期双端共享包 | 桌面端已重构为 `MiniCPMDuplexCore` / `MiniCPMDuplexUI`，此处归档参考 |
| [`apps/ios/`](../apps/ios/README.md) 与 [`apps/web/`](../apps/web/README.md) | 早期 iOS 初版与暂停中的 Web 骨架 | 留在 `minicpm-design` 归档参考（iOS 由其他团队独立推进，Web 继续暂停） |
