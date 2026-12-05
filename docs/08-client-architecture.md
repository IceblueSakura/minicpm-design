# 客户端架构

本文定义 MiniCPM macOS 桌面客户端拆分后的**多仓库拓扑、仓内模块分层与抽象接口契约**。产品规则、状态机与安全不变式以 [状态规则与不变式](03-state-spec.md)、[隐私与合规](04-privacy.md) 及 [全双工实时会话](09-live-session.md) 为准。

> **架构核心原则**：面向单人主力维护与多分支/多 Agent 并行开发，采用 **「3 个独立仓库 + 1 个活跃 Git Submodule + macOS 仓内 4 个 SwiftPM 本地包」** 的边界划分——跨异构工具链与独立演进节奏切仓库/Submodule，仓内 Swift 组件靠 SwiftPM 编译期边界 + `git worktree` 并行，避免高频改接口时的 submodule 指针漂移。iOS 已有其他团队独立开发，本架构不再为 iOS 维护跨端 Swift 包。

## 多仓库拆分拓扑（视觉定稿后落地）

```mermaid
flowchart TB
    subgraph R1["仓 1：minicpm-design（本仓：设计权威源）"]
        D["docs/ · index.html · states.html\ntokens/*.json · tools/tokens.mjs\ndocs/assets/style/ · backend/ · refs/"]
    end

    subgraph R2["仓 2：omni-duplex（同步开发的独立引擎仓）"]
        E["原生推理核心 · 形式化验证 · 沙盒 Helper\nSwift 宿主通信层（OmniSessionHost）"]
    end

    subgraph R3["仓 3：minicpm-macos（独立 macOS 桌面个人助手仓）"]
        SUB["git submodule: vendor/omni-duplex\n（唯一活跃 submodule，锁死协议与 Helper 打包脚本）"]
        P1["Packages/MiniCPMDesign\n纯视觉地基：主题 Colors · ThemeEnvironment\nBrandMark · 双轨波形常量 · L10n"]
        P2["Packages/MiniCPMDuplexCore（纯 Swift · swift test）\n会话容器 · I1-I10 / L1-L5 · 抽象引擎/媒体协议 + Fake"]
        P3["Packages/MiniCPMMacMedia（纯 macOS 硬件层）\nAudioHost AEC/路由/双轨录播 · ScreenCaptureKit · 相机\n（自带独立 CLI 硬件探针）"]
        P4["Packages/MiniCPMDuplexUI（纯 SwiftUI 组件层）\n伴侣 HUD · 双轨波形 · 主窗/回放/四层测量 · 陈列台"]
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

    R1 -. "显式单向 sync-tokens 脚本\n（不挂含 73MB refs/ 的整仓 submodule）" .-> P1
    R2 == "git submodule（版本 SHA 钉死）" ==> SUB
```

| 仓库 / 模块 | 职责与隔离边界 | 并行开发与验证手段 |
|---|---|---|
| **`minicpm-design`（本仓）** | 共享设计规范、交互原型、`tokens/*.json` 校验源、真机效果图基线、`backend/` 实验与 `refs/` 只读参考仓。视觉确认拆仓后，原 `apps/` 早期草案代码仅作归档参考。 | `node tools/tokens.mjs`、`node tools/check-flows.mjs` |
| **`omni-duplex`** | 同步演进的 C++/Metal/TLA+ 推理内核、沙盒 Helper 与 Swift 通信包。 | 独立 CTest / TLA+ / 性能基准；阶段稳定后由 `minicpm-macos` 显式 bump submodule SHA |
| **`minicpm-macos` 仓内 `MiniCPMDesign`** | 纯视觉与本地化基础：6 主题资产、纸与器环境、10 线品牌标、波形常量。由 `sync-tokens` 单向同步自 `minicpm-design`，极少变动。 | 变更低频；与设计仓保持单向一致 |
| **`minicpm-macos` 仓内 `MiniCPMDuplexCore`** | **无 SwiftUI、无硬件、无 `OmniSessionHost` 依赖**的纯 Swift 规则层：承载 `I1–I10` / `L1–L5`、对话与历史容器、三类生效边界参数、四层测量模型，定义抽象 `AssistantRuntime` / `MediaHost` 协议及 Fake 实现。 | `swift test` 秒级回归，完全不依赖声卡与模型权重 |
| **`minicpm-macos` 仓内 `MiniCPMMacMedia`** | **纯 macOS 硬件媒体宿主**（不依赖 UI 与引擎）：`AVAudioEngine` + `VoiceProcessingIO` AEC、`L1` 采集态真相、`L3` 路由监听、普通会话双轨录播（`I9`）、临时对话物理旁路写入器（`I5`），以及后续 `ScreenCaptureKit` 看屏幕与摄像头采集。 | 自带独立 CLI 硬件探针验证外放 AEC、拔耳机与录播 |
| **`minicpm-macos` 仓内 `MiniCPMDuplexUI`** | **纯 SwiftUI 视图组件**（不依赖硬件与引擎）：伴侣浮条 HUD、双轨波形、实时控制条、主窗对话/文档/回放区、四层测量检查器、设置与组件陈列台。 | 接 Fake 宿主开 SwiftUI Preview / 陈列台独立打磨视觉 |
| **`minicpm-macos` 仓内 `MiniCPM.app`** | 薄桌面外壳装配：`Window`、非抢焦 `NSPanel`、MenuBarExtra、`Settings`、快捷键、Dock 拖放；唯一同时引用 `vendor/omni-duplex` 的位置，通过 **`OmniDuplexAdapter`** 将具体引擎映射为抽象协议，负责沙盒签名打包。 | `xcodebuild analyze` 与 Finder 签名 `.app` 端到端验收 |

### 历史草案代码迁移与原生构建策略

- **精选迁移 + 洁净重建**：迁入 `minicpm-macos` 时，仅精选复用本仓 `apps/macos/` 与 `apps/Packages/` 中稳定的桌面外壳、主题环境、Markdown/代码块渲染、资源条与设置骨架，**彻底剥离全部 `#if os(iOS)` 条件编译**；核心状态机以全新 `MiniCPMDuplexCore` 洁净实现；早期单工 `AppModel`/`StubEngine` 与 `apps/ios`、`apps/web` 留在 `minicpm-design` 归档参考。
- **双模式轻量构建（针对 `vendor/omni-duplex`）**：`vendor/omni-duplex` 钉死 `OmniSessionHost` Swift API、Helper entitlements 与 staging 脚本；签名打包脚本默认支持直接传入本机外部已编译的 `omni-duplex-helper` 路径，或按需传入上游源码路径从 submodule 编译，默认预置参考音色随 `minicpm-macos` 仓固定管理，避免多 `git worktree` 重复编译重型 C++/Metal 目录。

## 抽象接口契约（与具体推理引擎解耦）

为避免同步开发中的底层引擎演进反向牵制客户端核心与 UI，`MiniCPMDuplexCore` 只依赖抽象协议与能力集合（`RuntimeCapabilities`）；任何功能入口严格按 **`模型支持 ∩ 运行时能力 ∩ 平台验证`** 交集开放，**故障绝不静默切换运行位置（`I2`）**。

```mermaid
flowchart TD
  UI["MiniCPMDuplexUI + 桌面外壳\n伴侣 HUD · 菜单栏 · 主对话窗 · 检查器"] --> Core["MiniCPMDuplexCore\nI1-I10 / L1-L5 · 会话容器 · 能力门控 · 四层测量"]
  Core --> MediaProto["协议：MediaHost"]
  Core --> RuntimeProto["协议：AssistantRuntime\nLiveSessionTransport + TurnBasedTransport"]
  Core --> Persist["Persistence & I9 附件/双轨归档"]
  Core --> Services["Services（系统能力 / 备份 / 锁 / 设备状态）"]
  MediaProto -.实现.-> MacMedia["MiniCPMMacMedia\nAVAudioEngine + VoiceProcessingIO · 路由 L3\nScreenCaptureKit · 相机 · 双轨录播（I5 旁路）"]
  RuntimeProto -.最外层薄适配.-> Adapter["OmniDuplexAdapter（App 层）\n沙盒 Helper 监管 · 故障 SIGKILL/reaped 隔离"]
  Adapter --> Engine["vendor/omni-duplex（同步演进）\n纯内存多模态引擎 · 默认零落盘"]
  RuntimeProto -.可选扩展/远端/其他后端.-> OtherEngine["其他本地或在线备用后端"]
```

### 1. 媒体宿主契约（`MediaHost` —— 硬件真相唯一所有者）

1. **硬件采集与隐私真相（`L1`）**：独占麦克风、扬声器、摄像头与屏幕采集句柄；朱砂采集信号只能由实际处于活跃状态的硬件/屏幕采集管线驱动，绝不由引擎状态代报。
2. **音频处理与路由（`L3`）**：通过 `AVAudioEngine` + `VoiceProcessingIO` 提供外放 AEC、打断时本地播放环瞬时清空、12 Hz 双轨实时电平流，以及输出路由监听（耳机/私密设备切外放立即暂停，反方向不暂停）。
3. **普通会话双轨留存 vs 临时对话旁路（`I9` / `I5`）**：普通实时会话按统一时间轴录制用户与模型已播双轨音频并交由持久化层按 `I9` 归档与 7 秒撤销清理；临时对话（`I5`）在物理层完全不创建任何录音文件句柄。
4. **视觉与屏幕采集边界**：严格区分“本地取景预览”与“实际向引擎送入图像帧”，仅在真正送帧时激活画面采集态。

### 2. 运行时与推理引擎契约（`AssistantRuntime`）

由最外层适配器（如 `OmniDuplexAdapter`）实现，向上层暴露三组正交能力：

1. **能力声明与模型生命周期（`ModelBundleLifecycle`）**：
   - 声明当前已验证的能力交集（纯语音实时 / 静态帧 / 实时视觉 / 自动插话与回滚 / 音色切换 / 单工文字与文档等）；
   - 分离**权重常驻加载**与**单次会话创建**（结束会话仅清理上下文，不重载大权重；支持本地安全书签只读目录导入校验、分阶段加载进度、按需/空闲卸载释放内存）；
   - 沙盒 Helper 监管：看门狗检测悬停或崩溃（`Quarantined`）时先强杀并等待 `reaped` 彻底回收，再通知规则层回到未就绪态等待用户重试，同时分列上报 App 与子进程的 `phys_footprint`。
2. **全双工实时传输（`LiveSessionTransport`）**：
   - 上行控制：带背压许可的媒体单元投递（音频 PCM + 可选图像帧 + 可选文本注入）、打断当前代次、持续强制聆听（先听我说）、热更新运行期参数、排空挂起（`suspend`，保留上下文）、人工恢复（`resume`，`L2`）、冲刷尾音结束（`finish`）与强制中止（`abort`），以及支持自动插话时的播放前沿确认；
   - 下行事件：阶段进度、决策与模型文本流、独立内存音频帧、上下文水位与滑窗淘汰计数、各阶段实测耗时（缺失省略，不填 `0`）、挂起/恢复/关闭汇总与故障通知；
   - **引擎纯内存约束**：不显式开启调试开关时，引擎与子进程默认零落盘、不写含正文日志。
3. **单工多轮与图文/文档传输（`TurnBasedTransport`）**：
   - 同权重底座或独立后端共用的流式生成接口（文本、单图/多图、文档附件、记忆/联网询问/系统动作卡片、支持取消并保留已出文字）；
   - 与实时会话互斥租用计算槽位（遵守 `I4` 排空栅栏：等待在途任务归零后才允许切换会话形态或切换模型）；
   - 本机引擎与在线备用实现同一抽象接口，**绝不在失败时静默切换运行位置（`I2`）**。

### 3. 系统服务与备份数据隔离（`AppServices`）

外部与系统能力收口为协议集合，未接入实现抛 `notConnected`，界面提示“这项还没接入”且不修改状态：
- `SearchService`（用户确认后发请求并写联网记录）
- `SystemActionService`（定时通知与写备忘录）
- `BackupService`（iCloud 备份、恢复与删云）
- `ArchiveService`（导出与导入）
- `AppLockService`（打开时验证）
- `DeviceConditionService`（录屏、发热与电量监听）

**备份内容隔离约定（`I10`）**：本机持久化的 `Snapshot` 包含可恢复的普通草稿，但 `BackupService` 仅接收 `BackupContents`（非临时非空对话、记忆及引用附件），草稿、偏好、模型权重与访问令牌绝不进备份，且真实上传必须响应取消。

## 本仓现有 `apps/` 快照说明（拆仓前基线）

当前仓库内保留的 `apps/` 目录属于早期统一草案初版，用作阶段 2 真机视觉走查和阶段 3 精选迁出的来源：

| 路径 | 拆仓前状态 | 后续去向 |
|---|---|---|
| [`apps/macos/`](../apps/macos/README.md) | 早期 macOS 桌面外壳原型 + 临时 `#if OMNI_DUPLEX` 沙盒导入试验页 | 阶段 2 用于真机视觉走查；阶段 3 精选迁入独立 `minicpm-macos` 仓 |
| [`apps/Packages/MiniCPMCore/`](../apps/Packages/MiniCPMCore/) 与 [`MiniCPMUI/`](../apps/Packages/MiniCPMUI/) | 早期双端共享包（含 6 主题环境、Markdown、单工规则与测试） | 精选桌面可复用部分迁入 `minicpm-macos`，原包留在草案仓归档 |
| [`apps/ios/`](../apps/ios/README.md) 与 [`apps/web/`](../apps/web/README.md) | 早期 iOS 初版与暂停中的 Web 骨架 | 留在 `minicpm-design` 归档参考（iOS 由其他团队独立推进，Web 继续暂停） |
