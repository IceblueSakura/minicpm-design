# MiniCPM 设计文档树

本目录以 **“先全局（设计风格 × 产品规划），再分平台（macOS 原生落地）”** 的三层树状结构组织全部产品级设计规范。本仓库只维护**完整产品级规划、视觉色调原则与安全不变式**；分期裁切、工程进度与代码包结构由各实现项目仓独立维护，历史版本由 Git 历史留存。

## 树状地图

```text
docs/
├── style/                                 # 一、整体设计风格（色调与视觉哲学 · 纯端侧白话与四语规范）
│   ├── README.md                          # 风格分层原则与总览
│   ├── design-system.md                   # 色彩语义与 OKLCH 门禁、“纸与器”、6 套主题、双轨波形、安静精密仪器与 Token 协议
│   └── copy-i18n.md                       # 纯端侧文案原则、技术词旁注边界、核心场景白话范式、四语术语表与合规句式
│
├── product/                               # 二、整体产品规划（完整产品级体验、状态与安全底线）
│   ├── README.md                          # 产品规划总览
│   ├── vision-and-principles.md           # 定位、Apple 桌面生态与 OpenBMB 使命、五大支柱、全天旅程、原则与永久反目标
│   ├── information-architecture.md        # 对象模型 ER、唯一对话容器、模型库、完整状态空间、四层渐进测量与核心流程
│   ├── state-and-invariants.md            # 纯端侧核心安全不变式 I1–I12、概念状态变量、派生状态、核心状态机与 TLA+ 验证域
│   ├── privacy-and-compliance.md          # 纯端侧承诺、信任审计视图、三路音频留存开关、iCloud 选择性同步、一键清理与合规基线
│   ├── live-session.md                    # 全双工四轴状态机、L1–L5（四通道）、声音与人设、屏幕圈注/Continuity Camera、系统音共听、回放与热保护
│   └── memory-agent-routing.md            # 轻量记忆（少量全局偏好 + 会话内开放召回）、开放演进的个人操作与 Agent 方向 [待定]、透明路由与交接包
│
└── platforms/                             # 三、分平台原生落地（深度聚焦 Apple 桌面生态，保留同构扩展位）
    ├── README.md                          # 平台聚焦说明与扩展约定
    └── macos/                             # macOS（Apple Silicon + iCloud + Continuity）
        ├── README.md                      # macOS 端交付边界与索引
        ├── style/
        │   ├── ui-spec.md                 # macOS 材料、伴侣 HUD、强调色实测、Swift Charts、自绘与原生划分
        │   └── renders/                   # 23 张 macOS 真机 Retina 定稿渲染图与走查记录
        └── features/
            ├── desktop-surfaces.md        # 五类原生表面、全局双热键、主窗结构、8 页设置与三路音频回放/离线转写
            └── system-integration.md      # 硬件媒体、Continuity/系统音频/Apple 个人生态 API 边界、公证 DMG + CloudKit 与纯黑盒引擎契约
```

## 维护与单一权威原则

1. **设计归设计，分期归项目**：本仓库描述完整理想产品形态，不写“首版暂不做”、工程里程碑号、代码内部包结构或实时项目进度；各实现项目按实际难度与交付限制从本规范中挑选子集分期落地。
2. **先分清层级再改动**：涉及色调、主题哲学、双轨标志或文案原则，改 [`style/`](style/README.md)；涉及产品能力、状态机或不变式，改 [`product/`](product/README.md)；涉及 macOS 窗口表面、Apple 系统 API 或分发机制，改 [`platforms/macos/`](platforms/macos/README.md)。
3. **禁止两处重复定义**：同一条不变式、术语或 API 边界只在唯一权威文档中定义，其他文档通过相对链接引用。
4. **验证与开放项标记约定**：依赖真机实测验收的项标 **[待实测]**；随模型能力或对照实验反馈演进的开放设计项标 **[待定 / 随模型能力演进]** 或 **[待定 / 待实测]**。
