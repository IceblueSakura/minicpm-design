# 平台落地

本设计最初面向多平台探索；当前自研与工程聚焦 **macOS 桌面个人助手**，**iOS 已有其他团队独立开发**（本文中 iOS 条目保留作早期跨端参考，不再与 macOS 共享代码包或工程）；Android、Windows、Linux 与 Web 继续暂停参考，详见 [产品与原则](01-product.md#聚焦范围设计主导与多仓演进路线)。平台能力核对于 2026-11（基准为 macOS / iOS 27.2、Android 17 API 37）。

标记约定：无标记为已查官方文档；**[推断]** 为从文档推出的结论；**[待实测]** 必须在真机上验证。

## 总原则与各端一览

**外壳归平台，语义归产品。** 原型回答“有什么、在什么状态、说什么”，平台回答“长什么样”。

| | macOS（当前自研聚焦） | iOS / iPadOS（其他团队参考） | Android（暂停） | Web（暂停） |
|---|---|---|---|---|
| UI 框架 | SwiftUI + AppKit（`NSPanel` / `NSTextView` 等） | SwiftUI | Jetpack Compose (M3) | React + 原型样式 |
| 设计系统 | Liquid Glass（“纸与器” 2026-12-05 真机确认） | Liquid Glass | Material 3 Expressive | 本项目设计 |
| 桌面 / 窗口形态 | 伴侣浮条 HUD + 菜单栏 + 主对话窗（可缩窄适配紧凑） | iPhone / iPad 分屏 | 宽 < 600dp 或 ≥ 840dp | 宽 < 840px 或 ≥ 840px |
| 这台设备 | 本机引擎（沙盒 Helper 隔离） | 本机引擎（进程内） | 本机引擎 | 浏览器（WebGPU） |

## 导航与控件映射

系统自带的列表详情结构天然支持“对话为根、历史为上一层”，且直接具备返回手势与无障碍：

| 平台 | 导航与窗口结构 | 关键映射 |
|---|---|---|
| macOS | 三层协同：非抢焦 Liquid Glass 伴侣浮条（`NSPanel`）+ `MenuBarExtra(.window)` + 主对话窗（`Window` + `NavigationSplitView` + `.inspector` + `@SceneStorage` 列记忆） | 独立 `190pt` 固定侧栏 `Settings` 窗口（`⌘,`）、`NSTextView` 桌面输入（输入法保护、`⌘V` 粘贴图片/文档、`SendKey`）、Dock/窗口拖放、`.popover` / `Menu`、全局与窗内快捷键 |
| iOS / iPadOS（参考） | `NavigationSplitView`（`preferredCompactColumn` 为详情） | `.sheet` + `presentationDetents`、`.confirmationDialog`、`Menu`、`.contextMenu`、`Form` 进 `NavigationStack`、`.searchable`、自定义轻提示 |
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

- **内存探测与签名限制**：iOS 申请 `increased-memory-limit` 后用 `os_proc_available_memory` 动态读取可用内存（不可缓存），免费个人签名下能否生效 **[待实测]**；免费团队下 7 天过期、无 TestFlight 与 iCloud 见 [隐私与合规](04-privacy.md#个人设备测试)。
- **桌面与移动端的资源利用差异（16 GiB+ 基线与 32 GiB M5 基准）**：在 Apple M5（32 GiB）上实测 `MiniCPM-o 4.5 Q4_K_M` 稳态物理占用约 3.65 GiB（纯语音）至 4.88 GiB（含视觉）。macOS 主力面向 **16 GiB+ MacBook（安全推理预算约 9–10.5 GiB）与 32 GiB+ 进阶机型（安全预算约 21–24 GiB，以 32 GiB M5 为基准）**：16 GiB 默认单槽常驻（`I4` 排空卸载切模型）并配菜单栏一键释放内存；32 GiB+ 可运行 35B MoE 级多模态与超长上下文，并为未来受控只读常驻模型池预留条件；而 8 GB 移动设备需严格受限于进程内 Jetsam 边界与模块量化 **[待实测]**——这也是拆分独立 `minicpm-macos` 产品仓并围绕多模型分工演进的核心工程依据。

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

## macOS 桌面个人助手特有能力（当前主线）

- **三层桌面承载**：
  - **桌面伴侣浮条（HUD）**：采用非抢焦置顶 `NSPanel`（`.nonactivatingPanel` + Liquid Glass 材质），闲置隐藏、按需唤出，通话中自动常驻并支持自由拖拽吸附屏幕边缘；全屏应用空间下平时退回菜单栏，活跃采集或主动全局快捷键呼出时允许临时跨全屏置顶（`.canJoinAllSpaces` / `.fullScreenAuxiliary` 切换时机需真机核验 **[待实测]**）；展开态按能力附带框选截屏与单行快捷输入。
  - **菜单栏面板（`MenuBarExtra(.window)`）**：关主窗后常驻，展示模型与实时状态、内存占用条、伴侣浮条开关与“释放模型内存”快捷动作；“开机自动启动”接入 `SMAppService` **[待实测]**。
  - **主对话工作窗、精密仪器窗与设置窗**：单主窗 `Window`（`@SceneStorage` 记住侧栏与检查器开关）、`190pt` 固定侧栏独立 `Settings` 窗（`⌘,`）、`NSTextView` 桌面输入与 Dock/窗口拖放文档与图片；顶栏与输入框旁支持 `⌘K` 多模型快速切换（`MiniCPM5` / `MiniCPM-V` / `MiniCPM-o`，能力缺口一步切模型引导），右侧微距检查器（`⌘I`）与独立性能监测窗（`⌥⌘P`）采用原生 `Swift Charts` 呈现安静精密仪器级瀑布耗时、KV 槽位与 16G/32G 统一内存地图；文字大小与强调色默认跟随系统。当前专注本机推理，暂缓在线 API 接入。
- **进程拓扑与硬件媒体宿主**：
  - 通过独立沙盒 Helper / XPC 包装原生推理引擎，隔离模型崩溃与 GPU 悬停（`Quarantined`），并分别观测主 App 与 Helper 的 `phys_footprint`。
  - App 平台层统一持有 `AVAudioEngine` + `VoiceProcessingIO`（AEC、系统路由监听 `L3`、采集灯真相 `L1`、普通会话双轨通话留存）、`ScreenCaptureKit` / `SCContentSharingPicker`（看屏幕，严格区分预览与送入帧 **[待实测]**）与 `AVCaptureSession`（摄像头）。
  - 支持本地模型目录导入校验（只读安全书签授权）及后续断点下载器，模型权重常驻 Helper 内存并支持空闲/手动释放。

## iOS 27 与 Web 特有

### iOS 27
- 最低版本 iOS 27，直接使用新版系统控件与 Liquid Glass，不写旧系统版本判断；支持可调窗口，形态全部走 `horizontalSizeClass`。
- 工具栏空间不足用 `visibilityPriority`、`ToolbarOverflowMenu`、`topBarPinnedTrailing`；`@State` 宏声明含默认值时不可在 `init` 二次赋值；`toolbarMinimizationBehavior` 在早期材料与正式 SDK 间命名不一致，当前不用。

### Web 特有
- 手机浏览器需 `interactive-widget=resizes-content` 与 `--safe-*` 安全区；隐藏开机启动、应用锁、加密保存、禁止截屏及本地服务地址/显卡层数；离线使用需 PWA + Service Worker，标签页切走后的资源表现待实测 **[待实测]**。

## 设置项平台差异、多语言与 Token

- **平台特有设置**：界面语言（iOS / Android 跳系统 App 设置，macOS 系统设置，Web 应用内）；文字大小（iOS/Android 跟随系统不重复设，macOS/Web 应用内）；禁止截屏（Android `FLAG_SECURE`，iOS 改为录屏 `sceneCaptureState` 遮盖，Web 不适用）；打开时验证（`LAContext` / `BiometricPrompt`，Web 无）；开机启动（仅 macOS `SMAppService`）；仅 Wi-Fi 下载与触感（仅 iOS/Android）。
- **多语言与 Token**：[`node tools/tokens.mjs`](../tools/tokens.mjs) 在本仓校验全主题对比度与 OKLCH 色相后，生成原型 CSS、Web 默认 `tokens.css` 与 Apple 主题资产（`Colors.xcassets`、`AccentColor.colorset`、`ThemeCatalog.generated.swift`、`ThemeNames.generated.swift`）。已拆出的独立 `minicpm-macos` 仓通过 [`scripts/sync-tokens.sh`](../../minicpm-macos/scripts/sync-tokens.sh) 单向同步上述通过校验的 Token 资产至 `Packages/MiniCPMDesign`（含未来经 OKLCH 校验的图表序列色），不再跨仓直接写入；四语字符串由独立客户端使用原生 String Catalog（`Localizable.xcstrings` / `InfoPlist.xcstrings`）维护。

## 开发交接方式

每个界面交付提供四项：带状态参数的原型链接（[`states.html`](../states.html)）、[状态规则与不变式](03-state-spec.md) 与 [全双工实时会话](09-live-session.md) 的状态转换和不变量、[设计语言、主题与组件](05-design-system.md) 的组件与视觉规则，以及本文对应平台约束。
