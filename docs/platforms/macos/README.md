# macOS 平台规范

本目录承载 MiniCPM 个人助理（v2.0）在 **macOS 27+（Apple Silicon，16 GiB+ 主力 / 32 GiB Apple M5 参考基准）** 上的平台风格落地与功能/工程落地，继承全局 [整体设计风格](../../style/README.md) 与 [整体功能设计](../../product/README.md)。

## 平台关键定位

- **主发行渠道**：**Developer ID 签名与公证的独立分发 DMG（非 App Sandbox）**，完整支持 Accessibility API（`AXUIElement`）、授权目录本地文件读取、全局双热键、`ScreenCaptureKit`、`NSMetadataQuery`、`CoreSpotlight`（仅自身会话捐赠）、`PhotoKit` 与 CloudKit 私有同步（需付费开发者账号实测 **[待实测]**）。
- **独立产品工程仓**：活跃 Swift 代码位于兄弟仓库 `../minicpm-macos`（4 个本地 SwiftPM 包 + 薄 App 装配层），颜色与主题资产由本仓 [`tools/tokens.mjs`](../../../tools/tokens.mjs) 单向校验导出。

## 目录结构（风格 × 功能双分支）

```text
docs/platforms/macos/
├── style/
│   ├── ui-spec.md                  # macOS 材料、伴侣 HUD、6 主题强调色、Swift Charts 与组件映射
│   └── renders/                    # 23 张 macOS 真机定稿渲染图与走查记录
└── features/
    ├── desktop-surfaces.md         # 三层桌面形态（HUD / 菜单栏 / 主窗）、双热键、8 页设置与回放体验
    ├── system-integration.md       # 硬件媒体、精确系统 API 边界、公证 DMG 与 CloudKit 签名要求
    └── architecture.md             # 三仓协作拓扑、4 个 SwiftPM 包、四组抽象契约与 4 项判别实测门禁
```

| 子树 | 文档 | 职责 |
|---|---|---|
| **设计风格** | [style/ui-spec.md](style/ui-spec.md) | 无边框 `NSPanel` 材料细节、6 主题纸面与系统强调色、安静精密仪器组件与 `SF Symbols` 映射 |
| **设计风格** | [style/renders/README.md](style/renders/README.md) | 23 张 macOS 27.3 真机 Retina 定稿渲染基线与走查清单 |
| **功能落地** | [features/desktop-surfaces.md](features/desktop-surfaces.md) | 三层桌面形态、双热键、主窗布局、固定 8 页设置、`⌘K` 预算尺、双轨 Seek 回放与离线转写 |
| **功能落地** | [features/system-integration.md](features/system-integration.md) | 音频 AEC/`L3`、`ScreenCaptureKit`、`AXUIElement`/避敏剪贴板、`CoreSpotlight` vs `NSMetadataQuery`、公证 DMG 与 CloudKit |
| **功能落地** | [features/architecture.md](features/architecture.md) | 三仓拓扑、4 个本地 SwiftPM 包、四组正交抽象契约、2026-12-07 实机基线与 4 项 `[待实测]` 门禁 |
