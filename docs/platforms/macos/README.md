# macOS 平台规范

本目录定义 **Sidelamp**（`Sidelamp · by OpenBMB` 端侧全天候书桌伴侣）在 **Apple 桌面生态（Apple Silicon macOS + EventKit + Continuity + iCloud）** 上的视觉风格落点、原生桌面形态、系统生态 API 边界与公证分发契约，继承全局 [整体设计风格](../../style/README.md) 与 [整体产品规划](../../product/README.md)。

> **边界说明**：本目录只描述完整的 macOS 产品体验与系统/引擎外部契约；具体代码工程结构、SwiftPM 包划分、分期交付计划与实机里程碑进度由实现仓独立维护。

## 平台关键基线

- **主发行渠道**：**Developer ID 签名与公证的独立分发 DMG（非 App Sandbox）**，原生支持全局唤起热键、`ScreenCaptureKit`、Core Audio Process Taps（主动系统音频共听与显式短时纯内存音频回录）、Continuity Camera、Universal Clipboard、`NSServices` & 访达 Quick Actions、`AVFoundation` 视频自适应抽帧、`Vision` 本机人脸定位、`AXUIElement`、`NSMetadataQuery`、`CoreSpotlight`（严格应用私有自身会话捐赠）、`PhotoKit`、`EventKit` 与 iCloud CloudKit 选择性私有同步（`[待实测]`）。
- **色彩 Token 单向导出**：颜色与 3 档表面 × 4 档模型强调色资产由本仓 [`tools/tokens.mjs`](../../../tools/tokens.mjs) 校验全部 1,600 组门禁后单向同步至 macOS 实现仓。

## 目录结构（风格 × 功能双分支）

```text
docs/platforms/macos/
├── style/
│   ├── ui-spec.md                  # 单一 SwiftUI 渲染边界、精简状态捕获 HUD、3 表面 × 4 强调色正交解耦、Swift Charts 与原生控件原则
│   └── renders/                    # 23 张 macOS 真机定稿渲染图与走查记录
└── features/
    ├── desktop-surfaces.md         # 原生桌面表面（极简主窗 + 状态捕获 HUD + 独立脱敏浮动窗 + 独立诊断窗）、防冲突快捷键、均衡 8 页设置与三路音频回放/离线转写
    └── system-integration.md       # 硬件媒体、Continuity/系统音频/Apple 个人生态 API 边界、公证 DMG + CloudKit 与纯黑盒引擎契约
```

| 子树 | 文档 | 职责 |
|---|---|---|
| **设计风格** | [style/ui-spec.md](style/ui-spec.md) | 单一 SwiftUI 渲染层与最小 AppKit 边界、精简状态与捕获 HUD 材料原则、独立 SwiftUI 浮动脱敏窗、3 表面 × 4 强调色正交解耦、安静精密仪器组件与自绘/原生边界 |
| **设计风格** | [style/renders/README.md](style/renders/README.md) | 23 张 macOS 真机 Retina 定稿渲染基线与走查记录 |
| **功能落地** | [features/desktop-surfaces.md](features/desktop-surfaces.md) | 原生桌面表面（极简双栏主窗、状态与捕获 HUD 胶囊、独立 SwiftUI 浮动脱敏窗、独立诊断性能窗）、极简防冲突快捷键、均衡 8 页设置、三路音频自适应回放与离线转写 |
| **功能落地** | [features/system-integration.md](features/system-integration.md) | 硬件音频/AEC/`L3`、Continuity Camera、主动系统音频共听、Apple 个人数据 API 边界、公证 DMG 与黑盒引擎期望 |
