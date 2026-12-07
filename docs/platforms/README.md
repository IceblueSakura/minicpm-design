# 分平台原生落地（Platforms）

本目录承接全局 [整体设计风格](../style/README.md) 与 [整体产品规划](../product/README.md) 在具体操作系统上的原生承载方式。遵循 **“外壳归平台，语义归产品，分期归项目”**：

- **平台 `style/` 子树**：负责该平台原生材料、系统强调色、字体、`SF Symbols` 风格原则与真机渲染基线；
- **平台 `features/` 子树**：负责该平台原生窗口形态、系统生态 API 边界、打包分发方式与黑盒引擎职责边界。

## 当前平台定位

| 平台目录 | 状态 | 说明 |
|---|---|---|
| [`macos/`](macos/README.md) | **唯一聚焦主力** | 深度聚焦 Apple 桌面生态（Apple Silicon macOS + iCloud + Continuity），采用 Developer ID 公证独立分发 DMG |

> 聚焦说明：当前产品规划深度围绕 Apple 桌面生态（macOS + iCloud + Continuity）展开，刻意不做假想的跨操作系统最大公约数抽象。保留 `<platform>/{style,features}/` 树状结构用于清晰区分“产品概念层”与“macOS 落地层”；未来若扩展新端，可按同构目录直接增补。
