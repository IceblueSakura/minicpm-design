# Sidelamp 设计规范（OpenBMB 端侧全天候书桌伴侣）

> **正式产品名与命名分层**：本应用正式定名为 **`Sidelamp`**（对外配合 `Sidelamp · by OpenBMB` 呈现，意象源自书桌旁一盏柔和常亮、随时守候的现代台灯），底层模型生态为 **`OpenBMB`**（以 `MiniCPM-o` 原生全双工与下一代**时间感知 Omni（Time-Aware Omni）**搭配 LES 流式调度下的 `MiniCPM5`、`MiniCPM-V 4.7` 为核心，并涵盖 `MiniCPM-OCR` 文档精准解析与 `MiniCPM-SALA` 超长上下文专才）。既有仓库路径（`minicpm-design`、`../minicpm-macos`）、Xcode Target `MiniCPM` 与 DTCG 色彩扩展命名空间（`$extensions.minicpm`）暂保持稳定，待需要时另行专项技术迁移。

深耕 **Apple Silicon 桌面生态（macOS + EventKit 提醒/日历 + Continuity + iCloud）** 的**纯端侧全天候书桌 AI 伴侣**与 **OpenBMB 端侧生态社区旗舰代表作**的产品级设计权威源与 DTCG 色彩 Token 校验源。

> **设计仓与实现仓彻底分离原则**：本仓库只维护完整的**产品级设计规划、视觉色调风格与核心安全不变式**；分期交付裁切、工程路线图、代码包拓扑与里程碑进度统一由各实现项目仓（如 `../minicpm-macos`、`../omni-duplex`）结合实现难度与交付约束自主维护。历史草案与旧原型均由 Git 历史留存，仓库内不维护 `archive/`。

## 产品定位速览

- **核心定位**：`Sidelamp`（`by OpenBMB`）是一款依托 **Apple Silicon 统一内存（UMA）** 与 **OpenBMB 端侧模型生态** 的**纯端侧全天候书桌 AI 伴侣**——零远端推理服务器、零按量计费、数据留在个人设备；以**「全天候陪伴 + 三档监听/时间感知提示」**为唯一产品主轴，以**「Omni 透明派发 LES 专才模型（`MiniCPM-V 4.7` / `MiniCPM-OCR` / `MiniCPM5` / `MiniCPM-SALA`）」**为核心能力放大器，深度融入 Apple 系统生态，并通过真实高频桌面使用持续反哺下一代模型（如 Time-Aware Omni）与推理引擎演进。
- **纯端侧与 UMA 价值闭环**：正因 100% 本地处理（无隐私外传顾虑、无全天长连接按分钟计费）且充分释放 Apple Silicon UMA 硬件优势，**全天候开着听、随时看屏幕、随口托付时间提醒并记住少量个人偏好**才真正成立；同时借助 Apple 提醒事项、日历、通知中心、专注模式、AirPods 路由与 Continuity 把桌面大脑自然延伸到全天节律中。
- **核心设计骨架（主轴 × 放大器 × 观测底座 + 延伸技能池）**：
  1. **全天候桌前在场与三档监听（「今日伴随流」+ 独立专题对话）**：侧栏顶部固定「今日伴随流」承接全天随口交互与时间提醒，下方保留独立专题对话与零落盘临时对话（`I5`）；提供**静默待命 / 轻量唤醒 / 持续倾听**三档在场切换 + 任意状态通用的「按住说话」手势；持续倾听默认「克制观察者」（可选极客「积极搭话」档）、背景音频纯内存不落盘仅沉淀有效互动与提醒（附内存短时捞回与默认关闭的 24 小时纯文本回顾极客开关），并区分“安全硬刹车（`L3`/锁屏）”与“工况平滑降档（会议退让、离电/过热自动降档）”。
  2. **时间感知与混合双轨提醒闭环**：短时一次性语境提醒（“5 分钟后提醒我看构建”）留在本机调度 + Omni 携上下文自然开口，不污染系统列表；长期/周期必达提醒（“每天中午提醒我吃药”）持久化本机并**默认同步 Apple Reminders（EventKit）**借 iPhone/Apple Watch 兜底离座场景；同时牵引下一代 **Time-Aware Omni** 落地四项高阶能力（对话式延后/销项与礼貌时机、隐式承诺捕捉、离座回桌衔接、时间锚点回溯与节律感知）。
  3. **单一伴侣下的 LES 专才透明派发**：用户面对单一伴侣“它”，日常对话与陪伴由 Omni 承接，遇到精细视觉（`MiniCPM-V 4.7`）、高精度文档解析（`MiniCPM-OCR`）、深度推理（`MiniCPM5` 含快答/深思）或超长上下文（`MiniCPM-SALA`）时由底层借 LES 弹性派发；回答上方**默认呈现一条极轻的单行折叠派发行**（如 `已请 MiniCPM-V 4.7 细看局部画面`），兼具多专才产品力可见度与未来大众版简洁感。
  4. **温润亲和的主界面 + 活动监视器风格独立诊断窗**：主界面比冷峻实验室风格更温润柔和、富有全天候陪伴呼吸感（仍严格拒绝卡通卖萌），搭配菜单栏常驻在场态与按需浮现的极简非抢焦 HUD 胶囊；深度 UMA 内存、分进程占用、耗时瀑布、LES/KV/热状态曲线与一键脱敏诊断包导出统一收口至面向极客与开发者的独立诊断与性能窗（`⌥⌘P`），缺失省略绝不补 `0`。
  5. **可演进的桌面生态技能池（能力指引）**：独立隐私脱敏浮动窗、屏幕圈注与系统音频共听、Continuity Camera、相册/文件夹整理、邮件草稿与按需联网搜索等作为次级延伸能力与用途指引，遵循“透明、可控、可逆与纯端侧底线（`I11`）”，按成熟度逐步点亮，不稀释核心陪伴主轴。

## 树状文档导航

规范按 **「整体设计风格 / 整体产品规划 → macOS 平台原生落地」** 三层树状组织，总地图见 [`docs/README.md`](docs/README.md)：

```text
minicpm-design/
├── docs/
│   ├── style/                             # 一、整体设计风格（色调与视觉哲学 · 纯端侧白话与双语规范）
│   ├── product/                           # 二、整体产品规划（愿景 · 信息架构 · 状态不变式 · 隐私 · 全双工 · 记忆路由 · 需求核对总表）
│   └── platforms/
│       └── macos/                         # 三、macOS 平台落地（深度聚焦 Apple 桌面生态）
│           ├── style/                     #     单一 SwiftUI 渲染边界、macOS 视觉落点与 23 张真机定稿渲染图
│           └── features/                  #     原生桌面表面（精简状态捕获 HUD + 独立浮动脱敏窗 + 极简主窗 + 独立诊断窗）与均衡 8 页设置 · Apple 生态 API 边界与黑盒引擎契约
├── tokens/                                # DTCG 色彩、3 档表面 × 4 档模型强调色与图表序列色权威源
├── tools/tokens.mjs                       # 1,600 组对比度 / OKLCH 色相门禁校验与单向导出脚本
└── refs/                                  # 上游只读参考子模块
```

| 想做的事 | 入口文档 |
|---|---|
| 浏览完整文档树与单一权威规则 | [docs/README.md](docs/README.md) |
| **逐条开展端到端需求核对（能力 × 不变式 × 状态总表）** | [docs/product/requirements-checklist.md](docs/product/requirements-checklist.md) |
| 查看视觉色调、3 档表面 × 4 档模型强调色、双轨波形与精密仪器风格 | [docs/style/design-system.md](docs/style/design-system.md) |
| 查看纯端侧白话原则、技术词旁注与双语术语表 | [docs/style/copy-i18n.md](docs/style/copy-i18n.md) |
| 理解产品定位、核心骨架与能力分层、代表旅程与永久反目标 | [docs/product/vision-and-principles.md](docs/product/vision-and-principles.md) |
| 核对对象模型、对话容器、模型库、状态空间与四层渐进测量 | [docs/product/information-architecture.md](docs/product/information-architecture.md) |
| 核对纯端侧核心安全不变式（`I1–I12`）与状态机 | [docs/product/state-and-invariants.md](docs/product/state-and-invariants.md) |
| 核对纯端侧隐私承诺、信任审计、三路音频开关与 iCloud 同步 | [docs/product/privacy-and-compliance.md](docs/product/privacy-and-compliance.md) |
| 核对全双工四轴状态机、`L1–L5`、声音人设、圈注与系统音共听 | [docs/product/live-session.md](docs/product/live-session.md) |
| 核对轻量记忆、开放演进的个人操作/联网搜索方向与透明意图路由 | [docs/product/memory-agent-routing.md](docs/product/memory-agent-routing.md) |
| 查看 macOS 风格落点、23 张真机图与 Apple 生态落地 | [docs/platforms/macos/README.md](docs/platforms/macos/README.md) |

## DTCG 色彩 Token 校验与单向同步

修改 [`tokens/`](tokens/)、[`tokens/surfaces/`](tokens/surfaces/) 或 [`tokens/accents/`](tokens/accents/) 后运行以下命令校验全部 1,600 组对比度与 OKLCH 色相门禁，并单向导出至实现仓 `../minicpm-macos`：

```bash
# 仅校验全部颜色、主题对比度与 OKLCH 色相间距（不写文件）
node tools/tokens.mjs

# 校验通过后单向同步至独立 macOS 产品仓
node tools/tokens.mjs --export-macos ../minicpm-macos
```
