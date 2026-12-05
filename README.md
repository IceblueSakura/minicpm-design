# MiniCPM 设计

从 OpenBMB 社区出发，以端侧个人助手展示并推进以 LES 等专有机制为主的端侧推理效能。本仓库定位为**共享的设计规范、交互原型与多套主题 Token 权威源**，同时保留早期多端客户端草案（[`apps/`](apps/)）与独立后端调研（[`backend/`](backend/README.md)）。

核心目标是证明并提升 OpenBMB 的端侧技术能力，以隐私优先的真实日常场景承载这些能力，兼顾效能、技术成果与可维护性。截至 2026-12-05，三仓已按 **“设计规范主导 + 独立 macOS 桌面产品 + App 反馈驱动引擎”** 完成收敛（详见 [产品与原则](docs/01-product.md#聚焦范围设计主导与多仓演进路线)）：

- **设计权威源（本仓 `minicpm-design`）：** 定义完整产品体验、状态不变式、视觉语言与 Token 校验源，**不被引擎阶段性实现限制**；macOS“纸与器”与伴侣浮条已于 2026-12-05 完成真机 23 张渲染确认，活跃 macOS 工程已迁出至独立仓 `minicpm-macos`，本仓回归纯粹的规范、原型与 Token 权威源。
- **macOS 桌面个人助手（独立仓 `../minicpm-macos`）：** 面向 **16 GiB+（32 GiB Apple M5 为测试基准）** 的桌面个人助手（iOS 由其他团队独立开发；Android、Windows、Linux 与 Web 继续暂停），采用 **「非抢焦伴侣浮条 + 菜单栏常驻 + 主对话工作窗」** 三层形态；支持按需在 `MiniCPM5`（写脚本/长文）、`MiniCPM-V`（识图/文档）与 `MiniCPM-o`（全双工实时音视频）间显式切换，主体保持极致简洁，按需展开两级精密仪器级 `Swift Charts` 性能面板（`⌘I` 检查器 + `⌥⌘P` 性能监测窗）；当前专注纯本机离线体验，暂缓在线 API 实现（仅留未来备用锚点）；仓内以 SwiftPM 拆为 4 个本地包并以单个 Git Submodule 钉死 `omni-duplex`。
- **引擎反馈闭环（独立仓 `../omni-duplex`）：** 已完成预集成里程碑（`F0-2` / `F0-3` / `F1-1a` / `F1-1b`）并**停止独立并行开发**，后续能力与性能优化改为由 `minicpm-macos` 接入后的真实桌面体验反馈按需拉动；架构对比、Core AI 转换与 LES 判别实验继续集中于 [`backend/`](backend/README.md)。

文案仍是草案；客户端若装到个人设备测试，仅使用免费个人签名，不使用付费账号与 TestFlight，详见 [隐私与合规](docs/04-privacy.md#个人设备测试)。

## 从这里开始

| 想做的事 | 打开 |
|---|---|
| 操作原型 | [`index.html`](index.html) |
| 一次看完所有状态 | [`states.html`](states.html) |
| 理解产品定位、原则与多仓路线 | [产品与原则](docs/01-product.md) |
| 了解 macOS 三层桌面形态与四层测量 | [信息架构与交互流程](docs/02-structure.md) |
| 核对状态机、恢复与 TLA+ 安全不变式 | [状态规则与不变式](docs/03-state-spec.md) |
| 查看视觉风格与伴侣浮条规范 | [设计语言、主题与组件](docs/05-design-system.md) 与 [效果图走查清单](docs/assets/style/README.md) |
| 改颜色或主题 | [`tokens/`](tokens/)、[`tokens/themes/`](tokens/themes/)，然后运行 `node tools/tokens.mjs` |
| 了解多仓拆分、Submodule 与抽象契约 | [客户端架构](docs/08-client-architecture.md) |
| 看合规和上架要求 | [隐私与合规](docs/04-privacy.md#开发期合规与发布约束) |
| 对照上游客户端代码 | [`refs/`](refs/README.md) |
| 查看独立后端调研与实验 | [`backend/`](backend/README.md) |

用浏览器直接打开 HTML 文件即可交互，不需要服务器。

## 文档

| 文档 | 内容 |
|---|---|
| [01 产品与原则](docs/01-product.md) | 使命、用户、八条原则、取舍、聚焦范围与多仓演进路线 |
| [02 信息架构与交互流程](docs/02-structure.md) | 对象模型、macOS 桌面三层协同形态、主对话区与控制条、四层测量与主要流程 |
| [03 状态规则与不变式](docs/03-state-spec.md) | 状态机、恢复规则、安全不变式（TLA+ 验证依据）、横幅优先级 |
| [04 隐私与合规](docs/04-privacy.md) | 承诺与信号、双轨通话留存与临时零落盘、备份导出、在线备用同意与发布约束 |
| [05 设计语言、主题与组件](docs/05-design-system.md) | 三层分工、角色色、Apple“纸与器”6 主题、桌面伴侣浮条规则、双轨波形与组件清单 |
| [06 文案与多语言](docs/06-copy-i18n.md) | 文案原则、技术词位置、四语术语表、合规句式、字符串组织 |
| [07 平台落地](docs/07-platforms.md) | macOS 桌面个人助手原生承载（含跨端参考）、系统入口、资源差异与交接 |
| [08 客户端架构](docs/08-client-architecture.md) | 3 仓 + 1 Submodule + 4 SwiftPM 包拆分拓扑、抽象引擎/媒体契约与现存草案说明 |
| [09 全双工实时会话](docs/09-live-session.md) | 四轴状态机、`L1–L5` 不变式、伴侣浮条协同、通道控制、降载阶梯与抽象引擎期望 |

## 原型与校验

- 右上角“原型状态”可切换状态；手机宽度下在标题面板里，实时预览时在“更多”里。
- 地址栏参数可直接打开任意状态，汇总页见 [`states.html`](states.html)，完整参数以 [`index.html`](index.html) 末尾 `Boot` 注释为准。
- 缩小窗口到 `820px` 以下（Web 客户端断点 `839px`）即切换为紧凑形态；默认打开第一阶段，下阶段实时与全能通过 `?stage=2` 预览。
- 流程回归运行 `node tools/check-flows.mjs`（Node.js 22+、Chrome；可用 `CHROME_BIN` 指定路径），检查下载取消、草稿、排队、重试、删除撤销与备份中断。

## 怎么继续调整

1. 修改前先判断改动属于产品层、操作层还是表现层，见 [设计语言、主题与组件](docs/05-design-system.md)。
2. 原型只保留 [`index.html`](index.html) 一份，回退使用 git 历史。推送到 `main` 后，在 Actions 手动运行 Pages 发布（`gh workflow run pages.yml --ref main`）更新[线上页面](https://icebluesakura.github.io/minicpm-design/)。
3. 颜色改 `tokens/*.json`，主题改 `tokens/themes/*.json`，运行 `node tools/tokens.mjs` 校验全部对比度与色相后自动同步到原型与 `apps/`。
4. 新增原型状态时，同时更新 `index.html` 的启动参数注释与 `states.html`；涉及行为或规则变更时同步更新 [状态规则与不变式](docs/03-state-spec.md)。

## 文件

| 文件 | 说明 |
|---|---|
| `index.html` | 当前交互原型 |
| `states.html` | 状态总览页 |
| `tokens/` | 颜色、尺寸、动效、实时常量与 6 套主题 |
| `tools/` | `tokens.mjs`（校验并同步 token）、`check-flows.mjs`（原型流回归） |
| `docs/` | 设计文档（9 篇）与效果图说明（`docs/assets/style/`） |
| `apps/` | 拆仓前早期多端草案归档参考（独立产品工程已迁出至 `../minicpm-macos`，本目录仅保留历史基线与视觉对照快照） |
| `backend/` | 独立后端调研、架构对比与实验脚本（见 [`backend/README.md`](backend/README.md)） |
| `refs/` | 上游参考仓库（只读 submodule），说明见 [`refs/README.md`](refs/README.md) |
