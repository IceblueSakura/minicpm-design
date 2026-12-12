# 整体产品规划（Product）

本目录定义 **Sidelamp**（`by OpenBMB` 端侧全天候书桌伴侣）完整产品级的定位、对象模型、状态空间、纯端侧安全不变式（`I1–I13` / `L1–L5`）、隐私治理、全双工实时视听体验、轻量记忆、开放演进的个人操作与透明意图路由契约，以及面向评审的端到端需求核对总表。

具体在 macOS 桌面上的界面表面、Apple 系统生态 API 边界与分发契约，位于 [`../platforms/macos/`](../platforms/macos/README.md)。

## 核心产品定版速览

- **产品定位**：深耕 **macOS（Apple Silicon UMA）** 的**纯端侧全天候书桌 AI 伴侣**与 **OpenBMB 端侧生态社区旗舰代表作**——以**「全天候陪伴 + 三档监听与时间感知提示」**（`MiniCPM-o` 与下一代 Time-Aware Omni）为唯一产品主轴，以**「单一伴侣透明派发 LES 专才」**（`MiniCPM-V 4.7` / `MiniCPM-OCR` / `MiniCPM5` / `MiniCPM-SALA` `[待引擎支持后开放]`）为能力放大器，并深度融入 Apple 桌面生态（提醒事项、日历、通知、专注模式、Continuity 与 iCloud；不引入独立 `VoxCPM` 与专用 `AgentCPM` 模型，RAG / Embedding 作为 `[待确认规划 / 待团队讨论]` 留位）。
- **核心优势与双向飞轮**：正因 100% 本地推理（零隐私泄露焦虑、零全天推理计费）并释放 Apple Silicon UMA 优势，**全天候开着听、感知时间节律并主动提醒、按需借 LES 派发大专才**才真正成立；产品既面向社区首发并逐步向大众演进，也通过高频真机使用反向牵引下一代模型与推理引擎发展。
- **五条核心设计主线**：
  1. **全天候在场与分层监听**（`L1–L5`）：侧栏置顶「今日伴随流」+ 独立专题对话 + 零落盘临时对话（`I5`）；提供**静默待命 / 轻量唤醒 / 持续倾听**三档在场切换 + 任意状态通用的「按住说话」手势；持续倾听默认「克制观察者」、背景纯内存不落盘仅沉淀有效互动与提醒（附内存短时捞回与默认关闭的 24h 纯文本回顾极客开关），采用“安全硬刹车（`L3`/锁屏）vs 工况平滑降档（会议/离电/过热）”规则；
  2. **时间感知与混合双轨提醒闭环**：短时一次性语境提醒留本机由 Omni 携上下文自然开口，长期/周期必达提醒持久化本机并默认同步 Apple Reminders（EventKit）兜底离座场景；重点牵引下一代 **Time-Aware Omni** 四项高阶时间感知能力；
  3. **单一伴侣下的 LES 专才透明派发**（`I12` / `L4`）：主界面不堆复杂切模器，每当触发专才派发时在回答上方默认展示极轻的单行折叠派发行（如 `已请 MiniCPM-V 4.7 细看局部画面`），底层原生 C++ 引擎保持纯黑盒契约；
  4. **纯端侧隐私底线与玻璃机箱诊断底座**（`I1–I10`）：全部模型推理严格仅在本机执行（无 `place = remote`）；主动实时通话支持三路独立音频留存开关；深度 UMA/LES/耗时观测与一键脱敏反馈收口至 `⌥⌘P` 独立诊断窗；
  5. **轻量记忆与可演进桌面生态技能池**（`I11`）：少量可见可撤全局偏好 + 会话内按需召回；独立隐私脱敏窗、屏幕圈注、系统音共听、相册/文件夹整理、邮件草稿与按需联网搜索作为能力指引与延伸技能池，严守透明、可控、可逆底线按成熟度点亮。

## 文档索引

| 文档 | 职责 |
|---|---|
| [vision-and-principles.md](vision-and-principles.md) | 定位与核心判断、核心骨架与能力分层、桌面生态聚焦、代表旅程、八条原则与永久反目标 |
| [information-architecture.md](information-architecture.md) | 对象模型 ER、「今日伴随流」+ 独立专题对话与轻量操作、本机模型库、九类完整状态空间、渐进测量与核心流程 |
| [state-and-invariants.md](state-and-invariants.md) | 纯端侧核心安全不变式 `I1–I13`、概念状态变量、派生状态与横幅优先级、核心状态机与 TLA+ 验证域 |
| [privacy-and-compliance.md](privacy-and-compliance.md) | 纯端侧承诺、信任与审计视图、三路音频留存开关、高隐私个人操作底线、iCloud 选择性同步与一键清理 |
| [live-session.md](live-session.md) | 全双工四轴状态机、`L1–L5`（四通道）、声音与人设、屏幕圈注与 Continuity Camera、系统音共听、回放与热保护 |
| [memory-agent-routing.md](memory-agent-routing.md) | 轻量记忆模型、开放演进的个人操作与按需联网搜索方向（`[待定]`）、透明意图路由与 `ContextHandoffEnvelope` |
| [requirements-checklist.md](requirements-checklist.md) | **端到端纯设计需求核对总表**（能力模块 × 权威条款 × 不变式 × 定版/待定/待实测状态追踪） |

## 平台原生落地

- macOS 桌面形态、Apple 系统生态与黑盒引擎契约：[`../platforms/macos/README.md`](../platforms/macos/README.md)
