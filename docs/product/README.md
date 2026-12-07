# 整体产品规划（Product）

本目录定义 MiniCPM 个人桌面助理完整产品级的定位、对象模型、状态空间、纯端侧安全不变式（`I1–I12` / `L1–L5`）、隐私治理、全双工实时视听体验，以及轻量记忆、开放演进的个人操作方向与透明意图路由契约。

具体在 macOS 桌面上的界面表面、Apple 系统生态 API 边界与分发契约，位于 [`../platforms/macos/`](../platforms/macos/README.md)。

## 核心产品定版速览

- **产品定位**：深度扎根 Apple 桌面生态（macOS + iCloud + Continuity）的**纯端侧隐私个人桌面伴侣 + OpenBMB 生态综合应用**——以原生全双工多模态（`MiniCPM-o`）为最难核心着力点，并协同文字与视觉专才（`MiniCPM5` / `MiniCPM-V`）在同一条对话中服务日常个人事务。
- **核心优势判断**：坦诚端侧模型的能力边界，将核心价值建立在 **100% 本地处理带来的高数据隐私信任**上——让用户放心让助理看屏幕、听语音、记少量偏好，并协助整理相册、个人文件、日程与邮件草稿。
- **五条核心设计主线**：
  1. **纯端侧隐私与真实信号**（`I1–I10`）：彻底移除远端推理回退（无 `place = remote`）；采集必有四通道朱砂信号（`L1`）；普通会话提供三路独立音频留存开关（麦声 / 模型声 / 系统共听声，默认全开），临时对话始终零落盘（`I5`）；
  2. **完整全双工视听与声音人设**（`L1–L5`）：支持预置与本地自定义参考音色、场景人设预设、屏幕局部框选圈注、Continuity Camera 与用户主动开启的系统音频共听；
  3. **轻量记忆（类 Gemini 网页版）**：少量可见可撤的全局用户偏好 + 会话内由模型自行按需召回（实现机制开放不锁死）；
  4. **开放演进的桌面现场与个人操作**（`I11`）：明确高隐私日常场景与透明、可控、可逆高层底线；具体工具形态、执行边界与授权粒度保持 `[待定 / 随模型能力演进]`；
  5. **透明自动意图路由与黑盒引擎契约**（`I12` / `L4`）：非通话自动路由且随时可锁定，活跃通话仅话轮边界给非阻塞转交建议；底层原生 C++ 推理底座保持纯黑盒契约。

## 文档索引

| 文档 | 职责 |
|---|---|
| [vision-and-principles.md](vision-and-principles.md) | 定位与核心判断、五大支柱、Apple 桌面生态定位、全天五条旅程、八条原则与永久反目标 |
| [information-architecture.md](information-architecture.md) | 对象模型 ER、唯一对话容器与轻量操作、本机模型库、九类完整状态空间、四层渐进测量与核心流程 |
| [state-and-invariants.md](state-and-invariants.md) | 纯端侧核心安全不变式 `I1–I12`、概念状态变量、派生状态与横幅优先级、核心状态机与 TLA+ 验证域 |
| [privacy-and-compliance.md](privacy-and-compliance.md) | 纯端侧承诺、信任与审计视图、三路音频留存开关、高隐私个人操作底线、iCloud 选择性同步与一键清理 |
| [live-session.md](live-session.md) | 全双工四轴状态机、`L1–L5`（四通道）、声音与人设、屏幕圈注与 Continuity Camera、系统音共听、回放与热保护 |
| [memory-agent-routing.md](memory-agent-routing.md) | 轻量记忆模型、开放演进的桌面个人操作与 Agent 方向（`[待定]`）、透明意图路由与 `ContextHandoffEnvelope` |

## 平台原生落地

- macOS 桌面形态、Apple 系统生态与黑盒引擎契约：[`../platforms/macos/README.md`](../platforms/macos/README.md)
