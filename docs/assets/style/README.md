# 效果图

这里放 Apple 端风格与主题的效果图。只放真实渲染：Mac 上运行的 App、模拟器或 Xcode 预览的截图。不放模拟生成的图，也不拿网页原型的截图代替 App。规则见 [Apple 端风格与主题](../../05-design-system.md#apple-端风格与主题)。

## 现在的状态

已于 2026-12-05 在真机产出首批 **23 张 macOS 原生渲染图**（覆盖 6 套主题浅/深色主对话窗、真实非抢焦 `NSPanel` 桌面伴侣浮条收起/展开/暂停态，以及全双工主窗/双轨回放/四层测量检查器），已于 2026-12-05 确认定稿并作为独立仓 `minicpm-macos` 的视觉基线留存。网页原型仍可通过 `index.html?task=report&palette=xuan&theme=dark` 对照交互结构，但本目录只保存真实原生渲染图。

## 命名

`<设备>-<画面>-<主题>-<外观>[-hc][-<变体>].png`

| 段 | 取值 |
|---|---|
| 设备 | `mac`（当前重点）、`iphone`、`ipad` |
| 画面 | `chat`、`code`、`settings-appearance`、`live`、`companion` |
| 主题 | 主题 ID：`plain`、`celadon`、`xuan`、`indigo`、`wisteria`、`lab` |
| 外观 | `light`、`dark` |
| `-hc` | 打开了增强对比度 |
| 变体 | 只在比较同一维度时加，比如 `font-sarasa`、`font-noto-serif`、`accent-red`、`xxxl`（最大动态字体）、`collapsed` / `expanded` |

例：`mac-chat-xuan-dark.png`、`mac-companion-celadon-dark-expanded.png`、`mac-live-lab-dark.png`。

## 清单

| # | 画面 | 设备 | 组合 | 看什么 |
|---|---|---|---|---|
| 1 | 对话：回答里有表格、代码块和测量行 | `mac`（及跨端参考 `iphone`） | 6 主题 × 浅色、深色，每台设备 12 张 | 纸面和墨色的色温；模型色只有一个主角；用户气泡不像“信息”；玻璃输入框下面的纸面 |
| 2 | 桌面伴侣浮条（HUD）：收起胶囊态与展开控制态 | `mac` | `celadon`、`lab` × 浅色、深色（含采集态/暂停态） | 无色 Liquid Glass 浮层在浅/深工作窗口上的可读性、迷你双轨波形、朱砂采集边界（`L1`）与无数字克制度 |
| 3 | 主对话窗全双工实时态与双轨回放 | `mac` | `celadon`、`xuan`、`lab` × 浅色、深色 | 实时控制条、双轨波形、模型实时文字流、暂停空白标记、双轨回放卡与检查器四层测量层次 |
| 4 | 增强对比度 | `mac` / `iphone` | `celadon`、`lab` × 浅色、深色 | 辅助文字、分隔线、模型色加深后层次还在 |
| 5 | 设置 › 外观 | `mac` | `celadon` × 浅色、深色 | 主题网格的缩略、强调色选项、回答字体的下载说明 |
| 6 | 回答字体 | `mac` / `iphone` | `celadon` 浅色 × 系统、更纱黑体、思源宋体；再加一张大字号 | 行高、加粗、中英混排、繁体字形 |
| 7 | 代码块 | `mac` | `celadon` × 浅色、深色 | JetBrains Mono 和回退的苹方基线是否对齐，连字已关 |
| 8 | 强调色 | `mac` | `celadon`、`xuan` 浅色 × 系统“多色”、红色 | 控件跟系统；模型色、朱砂、琥珀不变。需在真机确认“多色”切换结果 |

## 怎么渲染

- **Mac**：窗口 1280 × 800 pt，Retina。用 `screencapture -o -l <窗口号>` 截单个窗口，不带阴影。
- **iPhone**：6.9 英寸模拟器，和 App Store 截图尺寸一致。用 `xcrun simctl io booted screenshot <文件>`。外观和增强对比度用 `xcrun simctl ui booted appearance dark`、`xcrun simctl ui booted increase_contrast enabled` 切换，命令以当前 Xcode 的 `xcrun simctl ui help` 为准。
- **状态**：用 `apps/ios/README.md` 里的 `-stub` 启动参数打开对应状态。主题接进 App 时再加选主题的启动参数，写进那份 README。
- **文件**：PNG 原图，不缩放、不加设备外框、不做有损压缩，可以无损压缩。

## 渲染记录

每批图记一行，方便以后对照。

| 日期 | 文件 | 系统和 Xcode 版本 | 设备 | 备注 |
|---|---|---|---|---|
| 2026-12-05 | `mac-chat-{plain,celadon,xuan,indigo,wisteria,lab}-{light,dark}.png`（12 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5（Mac） | `-stub rich` 1280×800 Retina，6 套主题纸面与系统底色明暗对照；实机发现非激活窗口下原有 `minicpmProminentButton()` 在深色模式存在对比度退化，拆仓迁入 `MiniCPMDesign` 时须修复 |
| 2026-12-05 | `mac-companion-celadon-{light,dark}-{expanded,collapsed}.png`、`mac-companion-celadon-dark-paused.png`（5 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5（Mac） | 真实非抢焦 `NSPanel` 伴侣浮条：采集中 `L1` 朱砂边界、双轨波形、收起胶囊态与拔耳机 `L3` 暂停态（实机验证 `.ultraThinMaterial` 避免无边框 `NSPanel` 中 `GlassEffectContainer` 边框色散） |
| 2026-12-05 | `mac-live-{celadon-light,celadon-dark,xuan-light,lab-dark,celadon-dark-replay}.png`、`mac-companion-celadon-dark-gallery.png`（6 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5（Mac） | 全双工主对话窗（实时控制条、双轨波形、暂停空白、结束后双轨回放卡与恢复输入栏、检查器四层测量与三类参数边界）及伴侣浮条背景对比 |
