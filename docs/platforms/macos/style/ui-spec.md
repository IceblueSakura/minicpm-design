# macOS 界面风格与组件落地规范

本文定义全局 [设计系统](../../../style/design-system.md) 在 macOS 27+（SwiftUI + AppKit + `Swift Charts`）上的具体视觉承载、材料选择、系统强调色实测规则、v2.0 语义组件与图标映射。23 张真机定稿效果图见 [renders/README.md](renders/README.md)。

## 1. 材料层、纸面与伴侣浮条（HUD）实机规则

- **无边框非抢焦伴侣浮条（`NSPanel`）**：
  - 定位在功能层，不铺主题纸面，**不做拟人头像、卡通桌宠或循环呼吸装饰动画**；
  - 真机实测确认无边框 `NSPanel` 采用 `.ultraThinMaterial`（避免 `GlassEffectContainer` 在无边框浮窗边缘产生色散），支持自由拖拽吸附屏幕边缘；
  - 浅/深壁纸与深色代码窗上经 23 张真机走查确认文字、双轨波形与 `1.25pt` 朱砂/琥珀边界可读；主按钮统一采用 `minicpmProminentPill` 修复非激活深色窗口下的对比度退化；
  - **闲置隐藏、按需唤出、失焦守住 `L1`**：默认不展示任何性能数字。
- **主对话工作窗与工具栏**：
  - 导航、侧栏、列表、设置、菜单、工具栏与弹出面板全部采用原生 macOS 控件；
  - 对话纸面与文档阅读区保持不透底低彩度主题纸面，滚入工具栏/玻璃输入区下方时自然折射出纸色。

## 2. 系统强调色与主题同步规则

- **三色分离**：界面强调色（系统控件）、模型色（随 6 套主题变化，不走 `tint`）、信号色与 4 枚图表色（全主题锁定）。
- **macOS 强调色实测判定**：默认「跟随系统」，当系统设为“多色”时采用当前主题模型色。实测在 macOS 27.3 上选“多色”时 `UserDefaults.standard.object(forKey: "AppleAccentColor")` 为 `nil`（而 `NSColor.controlAccentColor` 仍返回蓝色），因此客户端必须以 `AppleAccentColor` 键结合 `NSColor.systemColorsDidChangeNotification` 判定；非多色强调色实时切换下的控件对比度仍需在目标打包态复验 **[待实测]**。
- **单向 Token 同步**：在 `minicpm-design` 运行 `node tools/tokens.mjs --export-macos ../minicpm-macos`（或在 `minicpm-macos` 运行 `bash scripts/sync-tokens.sh ../minicpm-design`），自动写入 `Packages/MiniCPMDesign` 的 `Colors.xcassets`、`App/MiniCPM` 的 `AccentColor.colorset` 与 `ThemeCatalog.generated.swift` / `ThemeNames.generated.swift`。

## 3. 安静精密仪器面板（`Swift Charts`）

`⌘I` 右侧微距检查器（`.inspector`）与 `⌥⌘P` 独立性能监测窗遵循全局 [安静精密仪器准则](../../../style/design-system.md#安静精密仪器准则极客观测面板)：

- 全部瀑布耗时条、统一内存预算堆叠条与 `tok/s` / `RTF` / 热状态联合折线采用 Apple 原生 **`Swift Charts`** 绘制，配合 `SF Mono` + `.monospacedDigit()` 与原生鼠标 Hover 探针；
- 使用 4 枚经 OKLCH 与对比度门禁校验的锁定图表色（`ChartBlue` / `ChartViolet` / `ChartSage` / `ChartSlate`），严格避开朱砂色相（`L1` 专用）。

## 4. 字体与本地化资源

- **字体分配**：界面控件与辅助说明使用 macOS 系统字体（SF / 苹方）；**代码块固定使用随包打包的 JetBrains Mono（SIL OFL）**；回答正文支持在“系统 / 更纱黑体 / 思源宋体”间切换并在关于页列出 OFL 许可全文（CFF2 注册与苹方基线对齐 **[待实测]**）。
- **字符串管理**：使用 SwiftUI 字面量配合 `Localizable.xcstrings` 与 `InfoPlist.xcstrings` 维护四语，同词异义以 `LocalizedStringResource` 明确 `defaultValue` 与注释。

## 5. macOS 组件归属与 v2.0 新增组件规范

### 自绘组件（严格收敛在产品识别特征）
- **品牌标记**（静态十短线，上五墨色下五青瓷）
- **双轨波形**（伴侣浮条迷你态、主窗实时态、结束后 72 柱可拖动回放时间线）
- **实时控制条与伴侣浮条结构**（状态灯 + 双轨波形 + 独立控制按钮，结束按钮永远在最末可点）
- **实时取景与画面送入边界**（`2pt` 朱砂框、取帧四角闪烁、暂停模糊层）
- **话轮与空白记录**、单工说话输入录音条

### 组合组件（含 v2.0 新增）

| 组件 | macOS 视觉与布局规则 |
|---|---|
| **桌面现场预览芯片（v2.0 新增）** | 位于输入区上方横向紧凑胶囊（`raised` 底 + `control` 细边），展示 `SF Symbols` 来源图标、简短白话名（如“当前窗口画面”“剪贴板”）与一键移除 `×`；hover 弹出本地缩略图或文本摘要预检，明确传达“发送前仅本地预览” |
| **Agent 工具折叠步骤行（v2.0 新增）** | 位于模型回答正上方，单行克制辅助色展示白话汇总（如“已查看当前窗口与 1 个授权文件” + 等宽耗时刻度 + 展开箭头）；展开后用 `1px` 细线列表呈现调用来源、动作与可核对摘要/缩略图，避免卡片套卡片 |
| **模型路由胶囊与通话转交建议条（v2.0 新增）** | 顶栏/底栏内联胶囊展示“智能路由 · MiniCPM5”或带锁图标“已锁定 · MiniCPM-V”；实时通话话轮边界转交建议以单行非阻塞材料轻条浮于实时控制条上方（青瓷“转交处理”按钮 + 中性“继续聊”），绝不遮挡双轨波形 |
| **越界确认卡与 Tier 2 动作确认卡** | 内联出现在当前话轮下方，琥珀语义轻提示 + 具体路径/对象与后果白话说明 + 动词主按钮与“取消” |
| **输入区 / 对话流 / 回放卡 / 检查器 / 性能窗** | `NSTextView` 桌面输入区；右对齐中性用户气泡 + 全宽无气泡模型回答；多图暗房灯箱与 PDF QuickLook；`⌘K` 含 6 pt 统一内存预算尺；`⌘I` 与 `⌥⌘P` 原生 `Swift Charts` |

### 系统组件与 `SF Symbols`
导航、侧栏、列表、开关、滑块、菜单、弹出面板、确认框、进度指示、文件/目录与相册选择器、权限弹窗、`LAContext` 生物识别、音频输出选择与本地通知全部采用 macOS 原生系统控件与 **`SF Symbols`**（仅双轨实时标记与品牌标自绘）。
