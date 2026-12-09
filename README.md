# Sideband 设计规范（OpenBMB 端侧桌面伴侣）

> **暂定产品名与命名分层**：本应用暂定名为 **`Sideband`**（中性、克制的“桌面边带伴侣”定位），底层模型生态为 **`OpenBMB`**（以 `MiniCPM-o` 原生全双工与 LES 流式调度下的 `MiniCPM5`、`MiniCPM-V 4.7` 为核心，并涵盖 `MiniCPM-OCR` 文档精准解析与 `MiniCPM-SALA` 超长上下文专才）。因 `Sideband` 仍为暂定名，本设计仓路径（`minicpm-design`）、下游实现仓路径（`../minicpm-macos`）与 DTCG 色彩扩展命名空间（`$extensions.minicpm`）暂保持原样，待正式定名后再统一演进。

深度扎根 Apple 桌面生态（macOS + iCloud + Continuity）的**纯端侧隐私个人桌面伴侣**与 **OpenBMB 端侧生态综合应用**的产品级设计权威源与 DTCG 色彩 Token 校验源。

> **设计仓与实现仓彻底分离原则**：本仓库只维护完整的**产品级设计规划、视觉色调风格与核心安全不变式**；分期交付裁切、工程路线图、代码包拓扑与里程碑进度统一由各实现项目仓（如 `../minicpm-macos`、`../omni-duplex`）结合实现难度与交付约束自主维护。历史草案与旧原型均由 Git 历史留存，仓库内不维护 `archive/`。

## 产品定位速览

- **核心定位**：`Sideband`（暂定名）是运行在你自己 Mac 上的个人桌面伴侣与 **OpenBMB** 端侧模型生态综合应用，底层调度本机 OpenBMB 模型资产——以最难的 `MiniCPM-o` 原生全双工多模态搭配 LES 流式调度下的 `MiniCPM5` 与 `MiniCPM-V 4.7` 为核心基座，并补齐 `MiniCPM-OCR` 精准文档解析与 `MiniCPM-SALA` 超长上下文低 KV 精读能力。
- **纯端侧隐私价值**：坦诚面对端侧模型的能力边界，把核心差异化建立在**100% 本机处理带来的高信任度**上——让用户放心让助理看自己的真实屏幕、听日常语音、记住少量全局偏好，以及协助处理扫描账单/病历精准解析、整理相册、个人文件、日程与草稿等高隐私日常事务，数据不离开个人设备（用户主动开启的 iCloud 私有同步与经逐次确认的外网行为除外）。
- **核心设计支柱**：
  1. **混合协同（四类专才 + 原生全双工）**：图文、长文档与精准文档解析由最合适的本机专才（LES 下的 `MiniCPM5` 含快答/深思切换、`MiniCPM-V 4.7` 含录屏/视频时间戳精看、`MiniCPM-OCR`、`MiniCPM-SALA`）承接，语音/看屏/共听进入全双工（`MiniCPM-o`）；具体意图路由与专家切换策略随 LES 与引擎实测能力演进（`[待定 / 随 LES 与引擎能力演进]`），先守住模型透明、手动可控与活跃实时不被粗暴打断（`I12` / `L4`）。
  2. **完整全双工视听与声音人设**：支持预置音色与本地自定义参考音色、可单文件分享的场景人设预设、屏幕局部框选/定格圈注、Continuity Camera 实物观察、用户主动开启的系统音频共听、可选显式开启的短时纯内存音频回录（`[待实测]`），以及三路独立可调的音频留存开关。
  3. **轻量记忆、本地隐私脱敏与开放演进的个人操作**：采用类 Gemini 网页版的轻量记忆模型（少量可见可撤的全局用户偏好 + 会话内开放式按需召回）；后台语义/视觉检索（RAG / Embedding）作为 `[待确认规划 / 待团队讨论]` 留位；内置纯本机**隐私脱敏安检门**（文本一致占位 + 图片实心遮罩去 EXIF，内存态临时还原）与 macOS 系统右键快捷服务；桌面现场感知、个人事务操作与按需联网搜索的具体工具形态与授权策略保持 `[待定 / 随模型能力演进]`，先守住透明、可控、可逆与纯端侧底线。
  4. **极简主窗 + 活动监视器风格独立诊断窗**：主界面沿用 macOS 26+ 原生静态精致风格（单层原生工具栏、默认 0 跳动数字，可按需分别开启极简静态的上下文占用小圆环与输入框底缘极细负载色线），不设重型右侧检查器边栏；深度 UMA 内存、分进程占用、耗时瀑布、时序曲线与脱敏诊断包导出统一收口至对标活动监视器的独立诊断与性能窗（`⌥⌘P`），缺失省略绝不补 `0`。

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
| 理解产品定位、五大支柱、全天旅程与永久反目标 | [docs/product/vision-and-principles.md](docs/product/vision-and-principles.md) |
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
