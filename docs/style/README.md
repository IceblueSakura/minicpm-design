# 整体设计风格（Style）

本目录定义 **Sidelamp**（`Sidelamp · by OpenBMB` 端侧全天候书桌伴侣）的基础视觉风格、色调语义、品牌标志与菜单栏三档图标系统（方案 A 优先 / 方案 B 备选留档）、温润书桌陪伴与安静精密仪器诊断窗准则，以及纯端侧白话文案规范。

> **克制约束原则**：设计风格规范聚焦在**色彩语义与对比度门禁、3 档表面 × 4 档模型强调色基调、双轨波形识别特征与白话表达原则**，刻意放宽像素级的字号、间距、圆角与动效微约束，将具体排版与控件度量交由 macOS 原生 HIG 与实现阶段自由把握。

## 三层风格分工

| 层级 | 归属 | 规则 |
|---|---|---|
| **产品识别层** | 本目录 | 角色色语义（青瓷 / 墨 / 朱砂 / 琥珀）、3 档表面 × 4 档模型强调色、双轨波形品牌标记、隐私与采集信号规则、白话原则与双语术语表 |
| **信息表达层** | 本目录 + `product/` | 安静克制的内容重心、四层渐进披露、透明留痕与诚实边界表达 |
| **系统表现层** | [`../platforms/macos/style/`](../platforms/macos/style/ui-spec.md) | 单一 SwiftUI 渲染层与最小 AppKit 壳边界、macOS 原生控件与材料、强调色正交解耦、字体与 `SF Symbols` 映射，绝不自绘模拟系统外壳 |

优先级：**平台原生优先，其次语义清晰，最后是视觉风格一致**。

## 文档索引

| 文档 | 职责 |
|---|---|
| [design-system.md](design-system.md) | 色彩语义与 1,600 组 OKLCH 对比度门禁、3 档表面 × 4 档模型强调色、双轨波形与品牌标记、安静精密仪器原则与 DTCG 色彩 Token 协议 |
| [copy-i18n.md](copy-i18n.md) | 纯端侧文案原则、技术词旁注边界、核心场景白话范式、双语术语表与合规必留句式 |

## macOS 风格落点

- macOS 风格规范与真机基线：[`../platforms/macos/style/ui-spec.md`](../platforms/macos/style/ui-spec.md) 与 [`../platforms/macos/style/renders/README.md`](../platforms/macos/style/renders/README.md)（23 张真机定稿渲染）
