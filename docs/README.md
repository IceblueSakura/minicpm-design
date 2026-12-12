# Sidelamp 设计文档树

本目录以 **“先全局（设计风格 × 产品规划），再分平台（macOS 原生落地）”** 的三层树状结构组织 **Sidelamp**（`Sidelamp · by OpenBMB`）的全部产品级设计规范，底层模型生态为 **OpenBMB**。本仓库只维护**完整产品级规划、视觉色调原则与安全不变式**；分期裁切、工程进度与代码包结构由各实现项目仓独立维护，历史版本由 Git 历史留存。

## 树状地图

```text
docs/
├── style/                                 # 一、整体设计风格（色调与视觉哲学 · 中性文案与双语规范）
│   ├── README.md                          # 风格分层原则与总览
│   ├── design-system.md                   # 总体气质、色彩语义与 1,600 组 OKLCH 门禁、3 档表面 × 4 档模型强调色、双轨波形、安静精密仪器与 Token 协议
│   └── copy-i18n.md                       # 纯端侧文案原则、名称分工、技术词旁注、核心场景文案范式、双语术语表与合规句式
│
├── product/                               # 二、整体产品规划（完整产品级体验、状态、安全底线与需求核对总表）
│   ├── README.md                          # 产品规划总览
│   ├── vision-and-principles.md           # 定位、双向技术反哺使命、核心骨架与延伸技能池、代表旅程、原则与永久反目标
│   ├── information-architecture.md        # 对象模型 ER、今日伴随流 + 专题对话容器、模型库、完整状态空间、渐进测量与核心流程
│   ├── state-and-invariants.md            # 纯端侧核心安全不变式 I1–I13、在场与提醒概念状态变量、派生状态、核心状态机与 TLA+ 验证域
│   ├── privacy-and-compliance.md          # 纯端侧承诺、背景监听纯内存边界、信任审计视图、三路音频开关、iCloud 选择性同步与合规基线
│   ├── live-session.md                    # 三档在场态与监听策略、全双工四轴状态机、L1–L5、声音与人设、屏幕圈注/共听、回放与分层降档
│   ├── memory-agent-routing.md            # 混合双轨时间感知提醒闭环（含下一代 Time-Aware Omni 目标）、轻量记忆、延伸技能池与默认可见专才派发
│   └── requirements-checklist.md          # 端到端纯设计需求核对总表（能力模块 × 权威条款 × 不变式 × 定版/待定/待实测状态）
│
└── platforms/                             # 三、分平台原生落地（深度聚焦 Apple 桌面生态，保留同构扩展位）
    ├── README.md                          # 平台聚焦说明与扩展约定
    └── macos/                             # macOS（Apple Silicon + iCloud + Continuity）
        ├── README.md                      # macOS 端交付边界与索引
        ├── style/
        │   ├── ui-spec.md                 # 单一 SwiftUI 渲染边界、精简状态捕获 HUD、强调色正交解耦、Swift Charts、自绘与原生划分
        │   └── renders/                   # 23 张 macOS 真机 Retina 定稿渲染图与走查记录
        └── features/
            ├── desktop-surfaces.md        # 原生桌面表面（极简主窗 + 状态捕获 HUD + 独立脱敏浮动窗 + 独立诊断窗）、防冲突快捷键、均衡 8 页设置与三路回放/离线转写
            └── system-integration.md      # 硬件媒体、Continuity/系统音频与回录/Apple 个人生态与右键服务 API 边界、公证 DMG + CloudKit 与黑盒引擎契约
```

## 维护与单一权威原则

1. **设计归设计，分期归项目**：本仓库描述完整理想产品形态，不写“首版暂不做”、工程里程碑号、代码内部包结构或实时项目进度；各实现项目按实际难度与交付限制从本规范中挑选子集分期落地。
2. **应用名与生态名分离**：产品界面与系统集成语义统一使用正式应用名 **`Sidelamp`**（对外配合 `by OpenBMB`）；底层端侧模型生态统一命名为 **`OpenBMB`**（具体模型按真实名如 `MiniCPM-o`、`MiniCPM5`、`MiniCPM-V 4.7`、`MiniCPM-OCR`、`MiniCPM-SALA` 展示）；既有技术仓库路径与 DTCG `$extensions.minicpm` 命名空间暂保持稳定。
3. **先分清层级再改动**：涉及色调、主题哲学、双轨标志或文案原则，改 [`style/`](style/README.md)；涉及产品能力、状态机或不变式，改 [`product/`](product/README.md)；涉及 macOS 窗口表面、Apple 系统 API 或分发机制，改 [`platforms/macos/`](platforms/macos/README.md)。
4. **禁止两处重复定义**：同一条不变式、术语或 API 边界只在唯一权威文档中定义，其他文档通过相对链接引用；[`requirements-checklist.md`](product/requirements-checklist.md) 仅做核对索引，不替代原规范条款。
5. **引导优于硬限制**：项目处于早期快速迭代阶段，硬性要求只限于安全不变式（`I1–I13`、`L1–L5`）、合规句式与隐私/采集状态如实；其余产品细节、视觉细节与界面文案以默认倾向和示例表达（多用“默认 / 倾向 / 避免”，少用“绝不 / 必须”），实现可按场景调整并把更好的做法回写规范；数值阈值标 **[待实测]** 而非写死。
6. **验证与开放项标记约定**：依赖真机实测验收的项标 **[待实测]**；随模型能力或对照实验反馈演进的开放设计项标 **[待定 / 随模型能力演进]** 或 **[待定 / 待实测]**；尚待团队进一步讨论立项的远期规划方向标 **[待确认规划 / 待团队讨论]**。
