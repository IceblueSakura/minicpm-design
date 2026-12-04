# 平台落地

设计覆盖 iOS / iPadOS、Android、macOS、Windows、Linux 和 Web（Windows 和 Linux 主要由 Web 交付）。**当前主线只推进 macOS 和 iOS，Android、Windows、Linux、Web 暂停更新并保留现有设计参考**，双轨分工见 [产品与原则](01-product.md#双轨分工与项目路线)。平台能力核对于 2026-11（基准为 iOS / macOS 27.2、Android 17 API 37）。

标记约定：无标记为已查官方文档；**[推断]** 为从文档推出的结论；**[待实测]** 必须在真机上验证。

## 总原则与四端一览

**外壳归平台，语义归产品。** 原型回答“有什么、在什么状态、说什么”，平台回答“长什么样”。

| | iOS / iPadOS | macOS | Android（暂停） | Web（暂停） |
|---|---|---|---|---|
| UI 框架 | SwiftUI | SwiftUI（必要时 AppKit） | Jetpack Compose (M3) | React + 原型样式 |
| 设计系统 | Liquid Glass | Liquid Glass | Material 3 Expressive | 本项目设计 |
| 紧凑形态 | iPhone、iPad 窄分屏 | 窄窗口 | 宽 < 600dp 或高 < 480dp | 宽 < 840px、手机浏览器 |
| 展开形态 | iPad 全屏 | 默认 | 宽 ≥ 840dp | 宽 ≥ 840px |
| 这台设备 | 本机引擎 | 本机引擎 | 本机引擎 | 浏览器（WebGPU） |

## 导航与控件映射

系统自带的列表详情结构天然支持“对话为根、历史为上一层”，且直接具备返回手势与无障碍：

| 平台 | 导航结构 | 关键映射 |
|---|---|---|
| iOS / iPadOS | `NavigationSplitView`（`preferredCompactColumn` 为详情） | `.sheet` + `presentationDetents`、`.confirmationDialog`、`Menu`、`.contextMenu`、`Form` 进 `NavigationStack`、`.searchable`、自定义轻提示 |
| macOS | `NavigationSplitView` + `.inspector`（`Window` 单主窗 + `@SceneStorage` 列记忆） | `NSTextView` 桌面输入（输入法保护、`⌘V` 粘贴图片/文件、`SendKey`）、Dock 拖放、`.popover` / `Menu`、`.window` 菜单栏面板、`190pt` 固定侧栏独立 `Settings` 窗口（`⌘,`）、全套快捷键、`MiniCPMUI/SettingsKit` 组合 |
| Android（暂停） | `ListDetailPaneScaffold`（先显示详情） | `ModalBottomSheet`、`DropdownMenu`、`AlertDialog`、`Snackbar`、`SearchBar` |
| Web（暂停） | 紧凑形态为整页历史 | 返回手势依次关面板、详情、历史、设置 |

## 颜色

| Token | Apple（iOS / macOS） | Web（暂停） | Android（暂停） |
|---|---|---|---|
| `chrome` `surface` `raised` `sunken` | 功能层用系统背景色；对话内容层用主题纸面（主题“素”用系统背景色），见 [Apple 端风格与主题](05-design-system.md#apple-端风格与主题) | 使用 | M3 surface 角色 |
| `ink` `ink-2` `ink-3` | 系统 label 色（内容层随主题） | 使用 | `onSurface` `onSurfaceVariant` |
| `line` `line-2` `control` | 系统分隔色 | 使用 | `outlineVariant` `outline` |
| 主题与角色色（`jade` 及信号色） | Asset Catalog 根目录为默认主题角色色，`Themes/` 为 6 套主题内容层色（均含高对比外观） | 仅默认主题 | `primary` 建议静态方案，扩展色用 `CompositionLocal` |

## 模型下载与内存

| | iOS / macOS | Android（暂停） | Web（暂停） |
|---|---|---|---|
| 下载渠道 | 正式发布用 Background Assets（Apple 托管上限 200GB）；开发期免费个人签名下不可用，改用 `URLSession` 直连 | Play AI pack 单包 ≤ 1.5GB；大模型走自有 CDN | 自有 CDN，存进浏览器站点存储（OPFS）并申请 `navigator.storage.persist()` |
| 移动网络与审核 | `allowsExpensiveNetworkAccess`；首次启动下载前披露大小与来源域名 | 超过 200MB 走确认；模型属于数据 **[推断]** | 不适用 |

- **内存探测与签名限制**：iOS 申请 `increased-memory-limit` 后用 `os_proc_available_memory` 动态读取可用内存（不可缓存），免费个人签名下能否生效 **[待实测]**；开发期先用轻量看图模型验证接口与交互，LES 大规格模型评估在 `backend/` 独立推进。个人设备测试限制（7 天过期、无 TestFlight 与 iCloud）见 [隐私与合规](04-privacy.md#个人设备测试)。
- **全能模型容量风险**：下阶段全能模型体量明显大于看图模型，8GB 手机与 WebGPU 浏览器能否稳定承载仍需实机压测 **[待实测]**。

## 系统入口

以下入口由原生端实现（原型未覆盖）：
- **分享进来**：iOS / macOS 用 Share Extension（Android `ACTION_SEND`、Web Share Target），选图直接打开新对话、附件就位且光标进输入框。
- **快速开始与小组件**：iOS 用 App Intents、Action Button、控制中心与桌面小组件；macOS 用全局快捷键与菜单栏。
- **定时通知**：点击通知回到对应对话。

## 说话输入、朗读、定时通知与备忘录

| 能力 | iOS / macOS | Android（暂停） | Web（暂停） |
|---|---|---|---|
| 说话输入（看图模式） | `SFSpeechRecognizer`（`requiresOnDeviceRecognition` 为真且设备支持时才显示入口 **[待实测]**） | `createOnDeviceSpeechRecognizer`（不支持则隐藏 **[待实测]**） | 不提供（浏览器识别会外传音频） |
| 朗读 | `AVSpeechSynthesizer` | `TextToSpeech` | `speechSynthesis`（仅用本机声音 **[待实测]**） |
| 定时通知 | `UNUserNotificationCenter` 本地通知（首次添加卡片时请求权限） | `AlarmManager.setAndAllowWhileIdle()`（有 1 小时内延迟偏差 **[待实测]**） | 页面关闭后无本地通知，存为日历文件 |
| 写备忘录 | 系统分享面板（避免申请读取全部提醒的 `EventKit` 权限 **[推断]**） | `ACTION_SEND` | 复制文字 |

## 备份

iOS 与 macOS 采用应用自建 iCloud 备份（建议 CloudKit 私有数据库，敏感字段放入 `CKRecord.encryptedValues`，加密密钥丢失提示待确认后才能在文案写“加密” **[待实测]**；免费个人签名下用本地模拟），不使用系统整机设备备份 **[推断]**。Android 与 Web 备份目标待定，全平台统一支持导出/导入。

所有端均主动排除系统自动备份：iOS / macOS 数据放 Application Support 目录并设置 `isExcludedFromBackup` **[待实测]**；Android 设 `android:allowBackup="false"` 并配置 `android:dataExtractionRules`；模型文件不进任何备份。

## macOS 特有

- 独立工程 `apps/macos/` 通过 [`apps/MiniCPM.xcworkspace`](../apps/MiniCPM.xcworkspace) 复用 `MiniCPMCore` 与 `MiniCPMUI`：采用 `Window` 单主窗（配合 `@SceneStorage` 记住侧栏与检查器开关）、`MacComposerTextView`（CJK 输入法 `hasMarkedText()` 保护、`Return` / `⌘Return` 发送切换、`⌘V` 直接粘贴图片或文件）以及完整快捷键（`⌘N`、`⇧⌘N`、`⌘K`、`⌘B`、`⌘I`、`⇧⌘M`、`⌘⌥T`、`⌘R`、`⇧⌘C`、`⌘⌫`、`⌘,`、`Esc`）。
- 菜单栏采用 `.window` 样式的弹出面板（复用 `ResourcePill`、`MemoryBreakdownBar` 与“释放模型内存”等快捷动作），关闭主窗默认留在菜单栏（设置可改）；支持拖放文件到窗口与 Dock 图标；设置窗口使用 `190pt` 固定不可折叠左侧栏（`~740×540`），移除移动网络项并增加“开机自动启动”占位项（待正式版接入 `SMAppService` **[待实测]**）以及文字大小、发送方式与强调色调节（默认跟随系统）。

## iOS 27 与 Web 特有

### iOS 27
- 最低版本 iOS 27，直接使用新版系统控件与 Liquid Glass，不写旧系统版本判断；支持可调窗口，形态全部走 `horizontalSizeClass`。
- 工具栏空间不足用 `visibilityPriority`、`ToolbarOverflowMenu`、`topBarPinnedTrailing`；`@State` 宏声明含默认值时不可在 `init` 二次赋值；`toolbarMinimizationBehavior` 在早期材料与正式 SDK 间命名不一致，当前不用。

### Web 特有
- 手机浏览器需 `interactive-widget=resizes-content` 与 `--safe-*` 安全区；隐藏开机启动、应用锁、加密保存、禁止截屏及本地服务地址/显卡层数；离线使用需 PWA + Service Worker，标签页切走后的资源表现待实测 **[待实测]**。

## 设置项平台差异、多语言与 Token

- **平台特有设置**：界面语言（iOS / Android 跳系统 App 设置，macOS 系统设置，Web 应用内）；文字大小（iOS/Android 跟随系统不重复设，macOS/Web 应用内）；禁止截屏（Android `FLAG_SECURE`，iOS 改为录屏 `sceneCaptureState` 遮盖，Web 不适用）；打开时验证（`LAContext` / `BiometricPrompt`，Web 无）；开机启动（仅 macOS `SMAppService`）；仅 Wi-Fi 下载与触感（仅 iOS/Android）。
- **多语言与 Token**：iOS / macOS 共用字符串收口到 `MiniCPMUI/Resources/Localizable.xcstrings`（`Bundle.module` + `L(...)`），各 App 仅保留各自入口及系统权限（`InfoPlist.xcstrings`）本地化；Android 用字符串资源 + `LocaleManager`，Web 用 ICU MessageFormat。[`node tools/tokens.mjs`](../tools/tokens.mjs) 校验全主题对比度与色相后，生成原型 CSS、Web 默认 `tokens.css`、MiniCPMUI 共享 `Colors.xcassets`（含 `Themes/`）、各 App 的 `AccentColor.colorset`、`ThemeCatalog.generated.swift` 与 `ThemeNames.generated.swift`。

## 开发交接方式

每个界面交付开发提供四项：带状态参数的原型链接（[`states.html`](../states.html)）、[状态规则与不变式](03-state-spec.md) 的状态转换与不变量、[设计语言、主题与组件](05-design-system.md) 的组件分类，以及本文对应平台约束。纯实时会话的平台差异见 [实时会话（下阶段）](09-live-session.md#平台实现差异)。
