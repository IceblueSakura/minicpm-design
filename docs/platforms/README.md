# 分平台规范（Platforms）

本目录按平台拆解全局 [设计风格](../style/README.md) 与 [功能设计](../product/README.md) 在具体操作系统上的原生承载方式。遵循 **“外壳归平台，语义归产品”**：

- **平台 `style/` 子树**：负责该平台原生控件、材料、系统图标、字型、强调色适配与真机渲染基线；
- **平台 `features/` 子树**：负责该平台窗口形态、系统 API 权限边界、打包分发方式与客户端模块拓扑。

## 当前平台目录与状态

| 平台目录 | 状态 | 说明 |
|---|---|---|
| [`macos/`](macos/README.md) | **现行主力** | macOS 27+（Apple Silicon，16 GiB+ 主力 / 32 GiB M5 基准），Developer ID 公证独立分发 DMG |

> 其他平台说明：iOS 由独立团队维护，Android / Windows / Linux / Web 不在当前规范主线内（历史调研与草案由 Git 历史留存）。未来如需扩展新平台，只需在本目录下按同构结构新增 `<platform>/{style,features}/` 子树即可，无需改动全局底座结构。
