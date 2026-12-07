# 整体功能设计（Product）

本目录定义 MiniCPM 个人助理（v2.0）平台无关的产品定位、对象模型、核心状态机与安全不变式（`I1–I12` / `L1–L5`）、隐私防线、全双工实时语义，以及轻量 Agent Loop、透明自动意图路由与跨模型上下文交接契约。

具体平台的界面承载、系统 API 边界、打包分发与仓库工程拓扑，位于 [`../platforms/`](../platforms/README.md) 对应平台目录的 `features/` 子树中。

## 核心产品定版速览（v2.0）

- **产品形态**：**混合协同端侧个人 AI 助理**——日常打字、代码与文档识图由最趁手的本机专才模型处理（`MiniCPM5` / `MiniCPM-V`），语音交流与边看屏幕边讨论切入原生全双工（`MiniCPM-o`），全部沉淀在同一条对话容器中。
- **四条不可妥协的主线**：
  1. **隐私可见且访问有界**（`I1`–`I11`）：分离“干净唤起”与“附现场唤起”；本机只读工具严守作用域最小权限与密码/敏感窗避让，外部副作用逐次确认；
  2. **透明自动意图路由 + 实时通话受保护**（`I12` / `L4`）：非通话自动路由且随时可手动锁定，活跃实时通话仅话轮边界给非阻塞转交建议；
  3. **首版极简上下文治理**：热内存滑动窗口 + 模型按需调用 Tier 0 工具回读当前会话原文 + 显式全局记忆工具（零额外常驻摘要器/向量库）；
  4. **纯黑盒调度契约**：规范只定义外部可观测行为与原生 C++（零 HTTP/FastAPI）基线，不提前锁死常驻模型数、进程拓扑或内部路由算法。

## 文档索引

| 文档 | 职责 |
|---|---|
| [vision-and-principles.md](vision-and-principles.md) | 使命、产品定位、混合协同四大支柱、典型工作流、八条产品原则与明确不做 |
| [information-architecture.md](information-architecture.md) | 对象模型 ER、唯一对话容器、双热键现场捕获抽象流、透明路由语义、四层渐进测量与核心流程 |
| [state-and-invariants.md](state-and-invariants.md) | 安全不变式 `I1–I12`、概念状态变量、派生状态与横幅优先级、自动路由与 Agent Loop 状态机、TLA+ 验证切入点 |
| [privacy-and-compliance.md](privacy-and-compliance.md) | 三个承诺、现场捕获与 Agent 五条隐私防线、数据留存与一键清理、备份隔离、在线备用护栏与通用合规基线 |
| [live-session.md](live-session.md) | 全双工四轴状态机、`L1–L5` 不变式、话轮与通道解耦、静音治理 `[待定 / 待实测]`、热保护降载、双轨留存与实时引擎期望 |
| [agent-routing-context.md](agent-routing-context.md) | 现场捕获四步分离、轻量 Agent Loop 三级工具与代码守卫、透明自动路由与黑盒 LES 分层、首版极简记忆与 `ContextHandoffEnvelope` |

## 平台功能落地

- macOS 桌面形态、系统生态与工程架构：[`../platforms/macos/README.md`](../platforms/macos/README.md)
