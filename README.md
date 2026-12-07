# MiniCPM 设计规范

深度扎根 Apple 桌面生态（macOS + iCloud + Continuity）的**纯端侧隐私个人桌面伴侣**与 **OpenBMB 端侧生态综合应用**的产品级设计权威源与 DTCG 色彩 Token 校验源。

> **设计仓与实现仓彻底分离原则**：本仓库只维护完整的**产品级设计规划、视觉色调风格与核心安全不变式**；分期交付裁切、工程路线图、代码包拓扑与里程碑进度统一由各实现项目仓（如 `../minicpm-macos`、`../omni-duplex`）结合实现难度与交付约束自主维护。历史草案与旧原型均由 Git 历史留存，仓库内不维护 `archive/`。

## 产品定位速览

- **核心定位**：围绕个人桌面伴侣与 OpenBMB 端侧模型生态（`MiniCPM-o` 原生全双工多模态、`MiniCPM5` / `MiniCPM-V` 专才与 LES 流式调度），现阶段以最难的全双工实时交互为着力点，逐步补全多专才与个人事务能力。
- **纯端侧隐私价值**：坦诚面对端侧模型的能力边界，把核心差异化建立在**100% 本机处理带来的高信任度**上——让用户放心让助理看自己的真实屏幕、听日常语音、记住少量全局偏好，以及协助处理整理相册、个人文件、日程与草稿等高隐私日常事务，数据不离开个人设备（用户主动开启的 iCloud 私有同步与经确认网络行为除外）。
- **核心设计支柱**：
  1. **混合协同（专才 + 原生全双工）**：图文文档由专才模型承接，语音/看屏/共听进入全双工；透明自动意图路由、随时可锁定，活跃通话严守 `L4` 仅在话轮边界给非阻塞转交建议。
  2. **完整全双工视听与声音人设**：支持预置音色与本地自定义参考音色、场景人设预设、屏幕局部框选/定格圈注、Continuity Camera 实物观察、用户主动开启的系统音频共听，以及三路独立可调的音频留存开关。
  3. **轻量记忆与开放演进的个人操作**：采用类 Gemini 网页版的轻量记忆模型（少量可见可撤的全局用户偏好 + 会话内开放式按需召回）；桌面现场感知与个人操作/Agent 的具体工具形态、执行边界与授权策略保持 `[待定 / 随模型能力演进]`，先守住透明、可控、可逆与纯端侧底线。
  4. **主体安静 + 按需精密仪器**：主界面延续“纸与器”克制留白；按需展开微距检查器（`⌘I`）与性能监测窗（`⌥⌘P`），诚实展示真值遥测（缺失省略绝不补 `0`）。

## 树状文档导航

规范按 **「整体设计风格 / 整体产品规划 → macOS 平台原生落地」** 三层树状组织，总地图见 [`docs/README.md`](docs/README.md)：

```text
minicpm-design/
├── docs/
│   ├── style/                             # 一、整体设计风格（色调与视觉哲学 · 纯端侧白话与四语规范）
│   ├── product/                           # 二、整体产品规划（愿景 · 信息架构 · 状态不变式 · 隐私 · 全双工实时 · 记忆与路由）
│   └── platforms/
│       └── macos/                         # 三、macOS 平台落地（深度聚焦 Apple 桌面生态）
│           ├── style/                     #     macOS 视觉风格落点与 23 张真机定稿渲染图
│           └── features/                  #     桌面五类原生表面与设置 · Apple 生态 API 边界、公证 DMG 与黑盒引擎契约
├── tokens/                                # DTCG 色彩、6 套主题与图表序列色权威源
├── tools/tokens.mjs                       # 780 组对比度 / OKLCH 色相门禁校验与单向导出脚本
└── refs/                                  # 上游只读参考子模块
```

| 想做的事 | 入口文档 |
|---|---|
| 浏览完整文档树与单一权威规则 | [docs/README.md](docs/README.md) |
| 查看视觉色调、6 套“纸与器”主题、双轨波形与精密仪器风格 | [docs/style/design-system.md](docs/style/design-system.md) |
| 查看纯端侧白话原则、技术词旁注与四语术语表 | [docs/style/copy-i18n.md](docs/style/copy-i18n.md) |
| 理解产品定位、五大支柱、全天旅程与永久反目标 | [docs/product/vision-and-principles.md](docs/product/vision-and-principles.md) |
| 核对对象模型、对话容器、模型库、状态空间与四层渐进测量 | [docs/product/information-architecture.md](docs/product/information-architecture.md) |
| 核对纯端侧核心安全不变式（`I1–I12`）与状态机 | [docs/product/state-and-invariants.md](docs/product/state-and-invariants.md) |
| 核对纯端侧隐私承诺、信任审计、三路音频开关与 iCloud 同步 | [docs/product/privacy-and-compliance.md](docs/product/privacy-and-compliance.md) |
| 核对全双工四轴状态机、`L1–L5`、声音人设、圈注与系统音共听 | [docs/product/live-session.md](docs/product/live-session.md) |
| 核对轻量记忆、开放演进的 Agent/个人操作方向与透明意图路由 | [docs/product/memory-agent-routing.md](docs/product/memory-agent-routing.md) |
| 查看 macOS 风格落点、23 张真机图与 Apple 生态落地 | [docs/platforms/macos/README.md](docs/platforms/macos/README.md) |

## DTCG 色彩 Token 校验与单向同步

修改 [`tokens/`](tokens/) 或 [`tokens/themes/`](tokens/themes/) 后运行以下命令校验全部 780 组对比度与 OKLCH 色相门禁，并单向导出至实现仓 `../minicpm-macos`：

```bash
# 仅校验全部颜色、主题对比度与 OKLCH 色相间距（不写文件）
node tools/tokens.mjs

# 校验通过后单向同步至独立 macOS 产品仓
node tools/tokens.mjs --export-macos ../minicpm-macos
```
