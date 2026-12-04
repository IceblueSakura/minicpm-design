# MiniCPM macOS 客户端

独立的 macOS 27 SwiftUI 工程，与 [`apps/ios/`](../ios/README.md) 共同在 [`apps/MiniCPM.xcworkspace`](../MiniCPM.xcworkspace) 下复用 [`../Packages/MiniCPMCore`](../Packages/MiniCPMCore) 与 [`../Packages/MiniCPMUI`](../Packages/MiniCPMUI)。Mac 只放桌面外壳：单主窗（`Window` + `@SceneStorage` 列状态记忆）、`190pt` 固定左侧栏设置窗口、`288pt` `.window` 菜单栏面板、`NSTextView` 桌面输入框（中文输入法保护、`SendKey`、`⌘V` 粘贴图片/文件）、检查器、Dock 文件拖放与完整键盘快捷键。架构见 [客户端架构](../../docs/08-client-architecture.md)，状态规则见 [状态规则与不变式](../../docs/03-state-spec.md)。

## 在 Mac 上开始

需要 Xcode 27（macOS Tahoe 26.6 或更新、Apple 芯片）。

1. 打开 [`apps/MiniCPM.xcworkspace`](../MiniCPM.xcworkspace)（或 `apps/macos/MiniCPM.xcodeproj`），选 `My Mac` 运行。
2. 开发团队是个人团队 `6NY7CFCMUH`，自动签名，开启 App Sandbox。`PRODUCT_BUNDLE_IDENTIFIER` 是占位的 `dev.icebluesakura.minicpm.macos`。
3. 命令行构建：`xcodebuild -scheme MiniCPM -destination 'platform=macOS' build`（日常分析用 `analyze`）。

`MiniCPM/` 是同步文件夹，加删文件不用改工程。

## 启动参数

在 Scheme 的 Arguments 里写。`-stub`、`-theme`、`-appearance`、`-settings` 的取值和 iOS 一致，见 [iOS 客户端](../ios/README.md)。Mac 与组件陈列台常用参数：

| 参数 | 值 |
|---|---|
| `-accent <值>` | `system` 跟随系统强调色（系统是“多色”时用主题的模型色）；`theme` 总是用主题的模型色 |
| `-gallery <section>` | （仅 `DEBUG`）在主窗直接打开 `MiniCPMUI` 组件陈列台；`<section>` 支持 `all`、`theme`、`conversation`、`markdown`、`banners`、`resource`、`models`、`metrics`、`onboarding`。注意：macOS AppKit 会将 `-flag value` 成对解析，因此后接其他参数时需显式传入分组名（如 `-gallery theme`）。日常也可从菜单栏 **窗口 › 组件陈列台** 打开独立窗口 |

走查例子：`-stub rich -theme celadon -appearance dark -settings general` 或 `-gallery theme -appearance dark`。

## 窗口、输入与快捷键

| 快捷键 | 动作 |
|---|---|
| `⌘N` / `⇧⌘N` | 新对话 / 新临时对话 |
| `⌘K` | 搜索对话 |
| `⌘B` | 显示或隐藏侧栏 |
| `⌘I` | 显示或隐藏对话详情（检查器） |
| `⇧⌘M` | 打开或关闭模型切换面板（popover） |
| `⌘⌥T` | 开启或关闭深度思考 |
| `⌘R` | 重新生成上次回答 |
| `⇧⌘C` | 复制上次回答 |
| `⌘⌫` | 删除当前对话 |
| `⌘,` | 打开设置窗口（`190pt` 固定不可折叠左侧栏） |
| `Esc` | 停止生成 |

- **单主窗 + 列状态持久**：主窗用 `Window("MiniCPM", id: "main")`，通过 `@SceneStorage` 记住侧栏与右侧检查器的显示状态；不会因为误按再开第二个主窗。
- **桌面输入体验**：`MacComposerTextView` 封装了 `NSTextView`（CJK 输入法组词期间绝不误提交）；支持在 **通用 › 键盘 › 发送方式** 里选择 `Return` 发送或 `⌘ + Return` 发送（`⇧ + Return` 与 `⌥ + Return` 总是换行）；`⌘V` 支持直接粘贴剪贴板图片或文件；把文件拖到聊天窗或 Dock 图标会自动导入当前对话。
- **菜单栏面板（`.menuBarExtraStyle(.window)`）**：顶部展示模型名、`ResourcePill` 状态、本机内存分段条（`MemoryBreakdownBar`），并提供“打开 MiniCPM / 新对话 / 新临时对话 / 释放模型内存 / 设置… / 退出”。设置“在菜单栏保留图标”开启时，关掉主窗应用仍留在菜单栏。

## 强调色与主题

系统设置里选“多色”时，控件用当前主题的模型色；选了其他强调色，控件跟随系统，模型相关的标记（品牌标、波形、隐私盾、选中勾）仍用主题色，朱砂和琥珀信号色在任何主题下都不变。`apps/macos/MiniCPM/Assets.xcassets/AccentColor.colorset` 由 `tools/tokens.mjs` 生成，在浅色与深色模式下均为白字可读的深青瓷 `#0B6E5B` / `#175A4B`，保证 AppKit 侧栏选中高亮的白字对比度。

在 macOS 27.3 上“多色”时 `UserDefaults` 里没有 `AppleAccentColor`，客户端据此判断，并监听 `NSColor.systemColorsDidChangeNotification`。在沙盒应用里实时切换系统强调色的表现还要在设备上确认 **[待实测]**。

## 现在没有的

- 应用图标只有占位；字体（更纱黑体、思源宋体）未随包分发，设置页通过 `FontRegistry` 按真实安装状态显示说明。
- “开机自动启动”目前在设置中保存为偏好，正式版再接入 `SMAppService` **[待实测]**。
- 说话输入、联网搜索、定时通知、备忘录、备份、导出导入、打开时验证和录屏遮盖有接口和规则，真实实现还没有。
- 权限状态（摄像头、麦克风、通知）只提供跳转到系统设置，不读取状态 **[待实测]**。
