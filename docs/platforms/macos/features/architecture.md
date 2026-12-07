# macOS 客户端架构、抽象契约与判别实测

本文定义 MiniCPM macOS 个人助理（v2.0）的三仓协作拓扑、独立仓 `../minicpm-macos` 内的 SwiftPM 模块边界、四组正交抽象契约、截至 2026-12-07 的实机进展基线，以及进入下一阶段工程实现前的 4 项判别实测门禁。

> **纯黑盒调度契约原则**：本文只定义模块所有权、外部可观测行为与安全不变式（`I1–I12` / `L1–L5`）；**刻意不锁死底层模型常驻数、进程拆分（单 Helper 或多 Helper）、组件预热或内部意图路由算法**——具体调度工程方案留待实测裁决。

## 1. 三仓协作拓扑与模块边界

```mermaid
flowchart TB
    subgraph R1["仓 1：minicpm-design（本仓：树状规范与 Token 权威源）"]
        D["docs/style · docs/product · docs/platforms/macos\ntokens/*.json · tools/tokens.mjs · refs/"]
    end

    subgraph R2["仓 2：原生 C++ 推理底座（零 HTTP / FastAPI）"]
        E1["omni-duplex（全双工核 · App 反馈驱动）\nC++20 omni::Runtime · TLA+ 规约 · libomni_duplex · Helper"]
        E2["llama.cpp-omni（专才与原版 LES 底座）\nMiniCPM5 · MiniCPM-V · LES 专家流式引擎"]
    end

    subgraph R3["仓 3：minicpm-macos（独立 macOS 桌面个人助手仓）"]
        SUB["原生推理适配边界\n（当前锁 vendor/omni-duplex 子模块，预留专才原生接入）"]
        P1["Packages/MiniCPMDesign\n纯视觉地基：6 主题 · 纸与器环境 · 波形与图表语义色"]
        P2["Packages/MiniCPMDuplexCore（纯 Swift · swift test）\n会话容器 · ModelProfile · I1–I12 / L1–L5\nAgent Loop 守卫 · 路由状态 · ContextEnvelope · 仿真运行时"]
        P3["Packages/MiniCPMMacMedia（纯 macOS 硬件与系统感知层）\nAVAudioEngine/AEC/路由 L3 · ScreenCaptureKit · 相机 · 双轨录播\n离线 SpeechAnalyzer · 现场捕获与本地工具宿主（AX/剪贴板/文件）"]
        P4["Packages/MiniCPMDuplexUI（纯 SwiftUI 组件层）\n伴侣 HUD · 现场预览芯片 · 工具步骤行 · ⌘K 路由切槽\n主窗/回放/流图 Trace · ⌘I 检查器 · ⌥⌘P Swift Charts 性能窗"]
        APP["App/MiniCPM.xcodeproj（薄桌面外壳与装配层）\nWindow · NSPanel · MenuBarExtra · 8 页 Settings\n引擎薄适配层 · Developer ID 签名公证 DMG 打包"]

        P1 --> P4
        P2 --> P4
        P2 --> P3
        P1 --> APP
        P2 --> APP
        P3 --> APP
        P4 --> APP
        SUB --> APP
    end

    R1 -. "scripts/sync-tokens.sh\n单向同步校验后 Token" .-> P1
    E1 == "git submodule 钉死版本" ==> SUB
    E2 -. "原生 C++ 专才推理适配" .-> SUB
    R3 -. "真实桌面体验与遥测反馈" .-> R2
```

| 仓库 / 包 | 职责与隔离边界 | 验证手段 |
|---|---|---|
| **`minicpm-design`（本仓）** | 树状设计规范（整体风格 / 整体功能 / macOS 落地）、23 张真机定稿渲染与 DTCG Token 校验源；历史快照由 Git 维护 | `node tools/tokens.mjs` / `--export-macos` |
| **`omni-duplex` & `llama.cpp-omni`** | 纯 C++ 原生推理底座（零 FastAPI / HTTP 服务层）：`omni-duplex` 提供全双工状态机、纯内存 C11 ABI 与沙盒 Helper；`llama.cpp-omni` 提供专才推理与原版 LES 闪存专家流式 | CTest / TLA+ / Swift Test / 真机对照 |
| **`MiniCPMDesign`** | 纯视觉资产、6 主题与图表语义色，零业务逻辑与引擎依赖 | `swift build` |
| **`MiniCPMDuplexCore`** | 无 SwiftUI、无硬件、无具体 C++ 引擎依赖的纯 Swift 规则层：承载多模型档案、Workspace、`I1–I12` / `L1–L5`、Agent Loop 代码级权限与预算守卫、路由状态、`ContextHandoffEnvelope` 与高保真 `SimulationRuntime` | `swift test` 秒级回归 |
| **`MiniCPMMacMedia`** | 纯 macOS 硬件媒体与本地感知/工具宿主：音频 AEC/路由/双轨录播（`I5` 旁路）、`ScreenCaptureKit`/相机、离线 `SpeechAnalyzer`、存储盘点、桌面现场捕获与只读工具执行器（`AXUIElement` / 避敏剪贴板 / `NSMetadataQuery` / 授权文件 / `PhotoKit`） | `swift test` + `mac-media-probe` |
| **`MiniCPMDuplexUI`** | 纯 SwiftUI 组件层，脱离硬件与引擎可独立接仿真运行时打磨 UI 与 `Swift Charts` | `swift build` + 仿真/CUA 验收 |
| **`MiniCPM.app`** | 薄桌面装配层：窗口、`NSPanel`、`MenuBarExtra`、双热键、8 页设置、最外层引擎适配与公证 DMG 打包 | `xcodebuild analyze` + 公证签名真机验收 |

## 2. 四组正交抽象契约

```mermaid
flowchart TD
  UI["MiniCPMDuplexUI + 桌面外壳"] --> Core["MiniCPMDuplexCore\nI1–I12 / L1–L5 · Agent 守卫 · 路由状态 · ContextEnvelope"]
  Core --> MediaProto["协议 1：MediaHost\n音视频硬件真相 L1/L3 · 双轨录播 I5/I9"]
  Core --> ToolProto["协议 2：SystemContextHost & LocalToolRegistry\n附现场捕获 · 避敏剪贴板 · AX · NSMetadataQuery · 文件/照片 · I11"]
  Core --> RuntimeProto["协议 3：AssistantRuntime（黑盒调度契约）\nLiveSessionTransport + TurnBasedTransport + Handoff + 遥测"]
  Core --> Services["协议 4：AppServices\nCoreSpotlight 捐赠/注销 · CloudKit 备份 I10 · 锁 I8 · 通知"]
  RuntimeProto -.高保真验证.-> Sim["SimulationRuntime（Core 内置）"]
  RuntimeProto -.纯 C++ 原生引擎.-> Native["原生推理适配器层\nomni-duplex 全双工 · llama.cpp-omni 专才与 LES"]
```

1. **`MediaHost`（硬件采集与隐私真相唯一所有者）**：独占麦/扬声器/摄像头/屏幕采集句柄，驱动 `L1` 朱砂采集信号、外放 AEC、`L3` 路由暂停、普通双轨录播（`I9`）与临时对话物理旁路（`I5`）；严守本地预览与送帧隔离。
2. **`SystemContextHost` & `LocalToolRegistry`（桌面感知与工具守卫，`I11`）**：分离干净唤起与附现场唤起；在规则层独立校验工具分级、作用域白名单、最大步数/字节/超时、密码剪贴板与安全输入/黑名单过滤，挂起越界与 Tier 2 审批并支持即时取消。
3. **`AssistantRuntime`（纯黑盒原生推理契约，`I4` / `I12`）**：暴露模型生命周期、全双工 `LiveSessionTransport`、单工多模态与工具 `TurnBasedTransport`、`ContextHandoffEnvelope` 交接入口与真值遥测（含可提供的 LES 指标）。强制履行 `I4` 排空栅栏、`Quarantined -> SIGKILL/reaped` 故障隔离与引擎纯内存零默认落盘约束。
4. **`AppServices`（系统服务与备份数据隔离）**：收口 `CoreSpotlight` 捐赠与异步注销重试、`BackupService`（仅收 `BackupContents` 严守 `I10`）、`ArchiveService`、`AppLockService`（`I8`）、`DeviceConditionService`、`SystemActionService` 与未来 `SearchService`。

## 3. 实机进展基线（2026-12-07）与 v2.0 工程待办

### 已验证实机基线（`../minicpm-macos` 与 `../omni-duplex`）
- **Workspace 与回放闭环**：已落地每会话独立目录化 Workspace、顶栏 `对话 | 流图` Trace、72 柱双轨 2 字节对齐精确 Seek、声文联动高亮、macOS 27 原生离线 `SpeechAnalyzer` 按需转写（端到端中文实测 **[待实测]**）、多图暗房灯箱与 `⌘V` 贴图预览确认；
- **硬件与引擎基线**：`MiniCPMMacMedia` 已落地 `VoiceProcessingIO` AEC（含 9 声道混缩修复）与 CoreAudio `L3` 路由监听；`omni-duplex` 已就绪 `F0-2`（`KvInterleave` 因果裁剪）、`F0-3`（全量真值遥测）、`F1-1a/b`（内存图像与 VPM 按需载/卸 + 4 档压力阶梯）、`E1`（高清多切片与双工 `user_text`）、`E2`（不重载权重的音色 LRU 切换）；
- **观测与界面基线**：已落地 6 套“纸与器”主题、非抢焦伴侣 HUD、`⌘K` 6 pt 统一内存预算尺、`⌘I` 检查器、`⌥⌘P` `Swift Charts` 性能窗与 8 页设置（含存储管理）。

### v2.0 工程增量方向
1. 落地 `SystemContextHost` 与 `LocalToolRegistry`（双热键分离、`AXUIElement` + 避敏剪贴板、`NSMetadataQuery`、作用域守卫与折叠步骤 UI）；
2. 落地跨模型 `ContextHandoffEnvelope`、Tier 0 当前会话回读工具与显式全局记忆工具；
3. 接入非 Omni 专才原生 C++ 推理（`MiniCPM5` / `MiniCPM-V` + 原版 LES）与 `FB-04`（Omni 非语音图文预填交接），实现非通话自动意图路由与通话边界转交建议；
4. 完善 Developer ID 公证 DMG 打包与 CloudKit 私有同步真机验收。

## 4. 进入工程实现前的 4 项判别实测门禁（`[待实测]`）

1. **跨模型切换真实成本测绘 **[待实测]****：在 16 GiB 与 32 GiB Mac 典型桌面负载下，实测 `MiniCPM-o` ↔ `MiniCPM5-15B` 与 `MiniCPM-o` ↔ `MiniCPM-V-35B-LES`（冷/暖缓存、含取消与连续往返）的切换至首字 p50/p95、峰值 `phys_footprint`、内存压力、swap 增量与实际 SSD 读量。
2. **全双工静音治理对照实测 **[待实测]****：对照 1s 连续推流与话轮后 VAD 静音门控（覆盖句中停顿、轻声、重叠、模型发声与跨 4096 滑窗长会话），量化截断率、误答率、漏打断率与 KV 节省量，再裁决静音门控策略。
3. **Agent Loop 权限与抗注入验证 **[待实测]****：以普通话轮、歧义请求与含间接提示词注入的网页/文档/剪贴板材料测试路由与工具链，统计误路由率、任务完成率与越权读取数——**越权读取与密码剪贴板泄露数必须为零**。
4. **公证 DMG 原生生态实机闭环 **[待实测]****：在干净环境安装正式 Developer ID 公证 DMG，端到端验收 `AXUIElement`（含安全输入避让）、`NSMetadataQuery` 授权检索、`CoreSpotlight` 捐赠与删会话异步注销，以及嵌有 `embedded.provisionprofile` 的 CloudKit 备份与恢复。
