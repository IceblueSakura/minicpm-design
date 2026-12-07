# MiniCPM 设计（v2.0）

从 OpenBMB 社区出发，通过隐私优先的真实日常工作流展示并推进以原生全双工多模态（`MiniCPM-o`）、专才推理（`MiniCPM5` / `MiniCPM-V`）与 LES 闪存专家流式调度为核心的端侧大模型能力。本仓库是 **树状设计规范权威源与 DTCG Token 校验源**（历史调研、拆仓前旧草案与早期原型均由 Git 历史维护，不再留存仓库内）。

## 核心基线速览（2026-12-07 v2.0 定版）

- **产品北极星**：**混合协同端侧个人 AI 助理**——日常打字、代码与文档识图由最趁手的专才模型（`MiniCPM5` / `MiniCPM-V`）承接，语音与看屏幕讨论进入原生全双工（`MiniCPM-o`），在同一条对话中连续协同。
- **现行主力平台与发行**：聚焦 **macOS 27+（Apple Silicon，16 GiB+ 主力 / 32 GiB M5 基准）**，采用 **Developer ID 公证独立分发 DMG（非 App Sandbox）**，完整支持全局双热键、`AXUIElement`、授权目录本地文件、`ScreenCaptureKit`、`NSMetadataQuery`、`CoreSpotlight`（自身会话捐赠）、`PhotoKit` 与 CloudKit 私有同步（需付费开发者账号实测 **[待实测]**）。
- **核心契约**：
  - 双热键分离与作用域最小权限 Agent Loop（`I11`）：干净唤起零抓取，附现场唤起仅本地内存预览芯片，只读自动放行严格限于「本轮显式来源 ∪ 授权目录白名单」，代码层避让密码剪贴板与安全输入窗，越界读取与 Tier 2 副作用强制确认；
  - 透明自动意图路由与实时保护（`I12` / `L4`）：非通话自动路由且随时可 `⌘K` 锁定，活跃实时通话仅在话轮边界给非阻塞转交建议；
  - 首版极简上下文治理：热内存滑窗 + Tier 0 会话回读工具 + 显式可撤销全局记忆工具；全双工 VAD 静音门控维持 `[待定 / 待实测]`；
  - 纯黑盒调度契约：面向零 HTTP/FastAPI 的原生 C++ 底座（`../omni-duplex` + `llama.cpp-omni` LES），不在设计稿锁死常驻模型数、进程拓扑或内部路由算法。

## 树状文档导航

全部规范按 **「整体设计风格 / 整体功能设计 → 分平台风格与功能落地」** 组织，总地图见 [`docs/README.md`](docs/README.md)：

```text
minicpm-design/
├── docs/
│   ├── style/                             # 一、整体设计风格（视觉系统 · 文案与多语言）
│   ├── product/                           # 二、整体功能设计（愿景 · 信息架构 · 状态不变式 · 隐私 · 实时会话 · Agent与路由）
│   └── platforms/
│       └── macos/                         # 三、macOS 平台落地
│           ├── style/                     #     macOS 界面风格与 23 张真机定稿渲染图
│           └── features/                  #     桌面三层形态 · 系统 API 与公证 DMG · 三仓客户端架构
├── tokens/                                # DTCG 颜色、6 套主题与图表序列色源
├── tools/tokens.mjs                       # Token 对比度/OKLCH 校验与单向导出脚本
└── refs/                                  # 上游只读参考子模块
```

| 想做的事 | 入口文档 |
|---|---|
| 浏览完整文档树与分层维护规则 | [docs/README.md](docs/README.md) |
| 查看整体视觉语言、6 套主题、双轨波形与精密仪器准则 | [docs/style/design-system.md](docs/style/design-system.md) |
| 查看文案白话原则、v2.0 范式与四语术语表 | [docs/style/copy-i18n.md](docs/style/copy-i18n.md) |
| 理解产品定位、混合协同四大支柱与八条原则 | [docs/product/vision-and-principles.md](docs/product/vision-and-principles.md) |
| 核对对象模型、快捷现场捕获与四层渐进测量 | [docs/product/information-architecture.md](docs/product/information-architecture.md) |
| 核对核心状态机与安全不变式（`I1–I12`） | [docs/product/state-and-invariants.md](docs/product/state-and-invariants.md) |
| 核对隐私承诺、工具五条防线与一键清理 | [docs/product/privacy-and-compliance.md](docs/product/privacy-and-compliance.md) |
| 核对全双工四轴状态机、`L1–L5` 与静音治理开放项 | [docs/product/live-session.md](docs/product/live-session.md) |
| 核对 Agent Loop、意图路由与 `ContextHandoffEnvelope` | [docs/product/agent-routing-context.md](docs/product/agent-routing-context.md) |
| 查看 macOS 平台风格、23 张真机图与系统/架构落地 | [docs/platforms/macos/README.md](docs/platforms/macos/README.md) |

## DTCG Token 校验与单向同步

修改 [`tokens/`](tokens/) 或 [`tokens/themes/`](tokens/themes/) 后运行以下命令校验全部 780 组对比度与 OKLCH 色相门禁，并单向导出至独立仓 `../minicpm-macos`：

```bash
# 仅校验全部颜色、主题对比度与 OKLCH 色相间距（不写文件）
node tools/tokens.mjs

# 校验通过后单向同步至独立 macOS 产品仓
node tools/tokens.mjs --export-macos ../minicpm-macos
```
