# MiniCPM 设计

从 OpenBMB 社区出发，以跨端应用展示并推进以 LES 为主的端侧推理效能。仓库承载当前阶段的 UI/UX 原型、设计文档、多套主题 token 与 [`apps/`](apps/) 中的初版客户端。

核心目标是证明并提升 OpenBMB 的端侧技术能力，以隐私优先的真实场景承载这些能力，兼顾效能、技术成果与可维护性。工作区采用**“UI/UX 主线 + Backend 独立实验”双轨解耦**（详见 [产品与原则](docs/01-product.md#双轨分工与项目路线)）：

- **UI/UX 与客户端主线（当前重心）：** 仅推进 **macOS、iOS App**，按全球 App Store 上架要求规划（暂不含中国大陆）；Android、Windows、Linux、Web 暂停（见 [WebGPU 调研评估](backend/webgpu-browser-assessment.md)），[`index.html`](index.html) 原型继续用于验证交互与状态。
- **Backend 调研与实验轨道（独立隔离）：** 推理架构对比、Core AI 转换与 LES 判别实验集中于 [`backend/`](backend/README.md)，选型定案前不侵入主设计文档与客户端接口。

文案仍是草案；客户端若装到个人设备测试，仅使用免费个人签名，不使用付费账号与 TestFlight，详见 [隐私与合规](docs/04-privacy.md#个人设备测试)。

## 从这里开始

| 想做的事 | 打开 |
|---|---|
| 操作原型 | [`index.html`](index.html) |
| 一次看完所有状态 | [`states.html`](states.html) |
| 理解产品定位、原则与双轨路线 | [产品与原则](docs/01-product.md) |
| 核对状态机、恢复与 TLA+ 安全不变式 | [状态规则与不变式](docs/03-state-spec.md) |
| 改颜色或主题 | [`tokens/`](tokens/)、[`tokens/themes/`](tokens/themes/)，然后运行 `node tools/tokens.mjs` |
| 交给开发 | [平台落地](docs/07-platforms.md#开发交接方式) |
| 看合规和上架要求 | [隐私与合规](docs/04-privacy.md#开发期合规与发布约束) |
| 对照上游客户端代码 | [`refs/`](refs/README.md) |
| 运行 Web 客户端（暂停） | [`apps/web`](apps/web/README.md) |
| 在 Mac 上继续 iOS 客户端 | [`apps/ios`](apps/ios/README.md) |
| 接入模型与系统接口 | [客户端架构](docs/08-client-architecture.md#模型与系统接口契约) |
| 查看独立后端调研与实验 | [`backend/`](backend/README.md) |

用浏览器直接打开 HTML 文件即可交互，不需要服务器。

## 文档

| 文档 | 内容 |
|---|---|
| [01 产品与原则](docs/01-product.md) | 使命、用户、八条原则、取舍、双轨路线与交付阶段 |
| [02 信息架构与交互流程](docs/02-structure.md) | 对象模型、两种形态、根页面、运行参数与测量、主要流程 |
| [03 状态规则与不变式](docs/03-state-spec.md) | 状态机、恢复规则、安全不变式（TLA+ 验证依据）、横幅优先级 |
| [04 隐私与合规](docs/04-privacy.md) | 承诺与信号、备份导出、在线备用同意、开发期合规与上架边界 |
| [05 设计语言、主题与组件](docs/05-design-system.md) | 三层分工、角色色、Apple“纸与器”6 主题、双轨波形、组件清单 |
| [06 文案与多语言](docs/06-copy-i18n.md) | 文案原则、技术词位置、四语术语表、合规句式、字符串组织 |
| [07 平台落地](docs/07-platforms.md) | macOS/iOS 控件映射（含暂停平台参考）、系统入口、下载内存与交接 |
| [08 客户端架构](docs/08-client-architecture.md) | `apps/` 三层结构、规则层同步、`Engine`/`Services` 契约与模拟实现 |
| [09 实时会话（下阶段预留）](docs/09-live-session.md) | 下阶段全能与实时会话：四轴状态机、不变式、降级阶梯、平台差异 |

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
| `apps/` | 真实客户端（`ios`、规划中 `macos`、暂停中 `web`） |
| `backend/` | 独立后端调研、架构对比与实验脚本（见 [`backend/README.md`](backend/README.md)） |
| `refs/` | 上游参考仓库（只读 submodule），说明见 [`refs/README.md`](refs/README.md) |
