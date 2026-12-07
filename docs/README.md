# MiniCPM 设计文档树

本目录以 **“先全局（设计风格 × 功能设计），再分平台（各端风格 × 功能落地）”** 的树状结构组织全部现行设计规范。历史调研、旧跨端草案与早期网页原型不再留在仓库内，统一由 Git 历史留存。

## 树状地图

```text
docs/
├── style/                                 # 一、整体设计风格（跨平台共用视觉与表达规范）
│   ├── README.md                          # 三层风格分工与总览
│   ├── design-system.md                   # 色彩语义与 OKLCH 门禁、“纸与器”、6 套主题、双轨波形、精密仪器与 Token 协议
│   └── copy-i18n.md                       # 文案原则、技术词旁注边界、v2.0 交互白话范式、四语术语表与合规句式
│
├── product/                               # 二、整体功能设计（平台无关的产品、状态、隐私与智能契约）
│   ├── README.md                          # 产品规划总览
│   ├── vision-and-principles.md           # 愿景、产品定位、混合协同四大支柱、八条原则与明确不做
│   ├── information-architecture.md        # 对象模型 ER、对话唯一容器、快捷现场四步分离、四层渐进测量与核心流程
│   ├── state-and-invariants.md            # 核心安全不变式 I1–I12、概念状态变量、路由与 Agent Loop 状态机、TLA+ 切入点
│   ├── privacy-and-compliance.md          # 三个承诺、现场与工具五条隐私防线、数据留存与一键清理、备份隔离与合规基线
│   ├── live-session.md                    # 全双工四轴状态机、L1–L5、话轮与通道、静音治理 [待定/待实测]、热降载与引擎期望
│   └── agent-routing-context.md           # 轻量 Agent Loop（I11）、透明自动意图路由与黑盒 LES 分层（I12）、首版极简记忆与 ContextHandoffEnvelope
│
└── platforms/                             # 三、分平台落地（按端拆分设计风格与功能实现）
    ├── README.md                          # 平台扩展规范与各端状态
    └── macos/                             # macOS（Apple Silicon，当前唯一主力端）
        ├── README.md                      # macOS 端交付基线与索引
        ├── style/
        │   ├── ui-spec.md                 # macOS 材料、伴侣 HUD、强调色实测、Swift Charts、组件与 SF Symbols 映射
        │   └── renders/                   # 23 张 macOS 27.3 真机 Retina 定稿渲染图与走查记录
        └── features/
            ├── desktop-surfaces.md        # 三层桌面形态、全局双热键、主窗四区、固定 8 页设置与双轨回放/离线转写
            ├── system-integration.md      # 硬件媒体、精确系统 API 边界（AX / CoreSpotlight / NSMetadataQuery）、公证 DMG 与 CloudKit
            └── architecture.md            # 三仓拓扑、4 个本地 SwiftPM 包、四组正交抽象契约、实机基线与 4 项 [待实测] 门禁
```

## 维护与单一权威原则

1. **先分清层级再改动**：涉及跨端通用的颜色语义、文案原则或产品规则/不变式，改 [`style/`](style/README.md) 或 [`product/`](product/README.md)；涉及具体操作系统的控件、API、窗口或打包分发，改 [`platforms/<端>/`](platforms/README.md)。
2. **禁止两处重复定义**：同一条不变式、术语或系统 API 约束只在唯一权威文档中定义，其他文档通过相对链接引用。
3. **验证标记约定**：凡依赖目标设备实测或待对照实验裁决的结论，统一标记 **[待实测]** 或 **[待定 / 待实测]**。
