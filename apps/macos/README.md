# MiniCPM macOS 客户端

独立的 macOS 27 SwiftUI 工程，与 [`apps/ios/`](../ios/README.md) 共同在 [`apps/MiniCPM.xcworkspace`](../MiniCPM.xcworkspace) 下复用 [`../Packages/MiniCPMCore`](../Packages/MiniCPMCore) 与 [`../Packages/MiniCPMUI`](../Packages/MiniCPMUI)。Mac 只放桌面外壳：单主窗（`Window` + `@SceneStorage` 列状态记忆）、`190pt` 固定左侧栏设置窗口、`288pt` `.window` 菜单栏面板、`NSTextView` 桌面输入框（中文输入法保护、`SendKey`、`⌘V` 粘贴图片/文件）、检查器、Dock 文件拖放与完整键盘快捷键。架构见 [客户端架构](../../docs/08-client-architecture.md)，状态规则见 [状态规则与不变式](../../docs/03-state-spec.md)。

## 在 Mac 上开始

需要 Xcode 27（macOS Tahoe 26.6 或更新、Apple 芯片）。macOS 工程从相邻 checkout `../../../omni-duplex/macos/SessionHost` 引用 `OmniSessionHost`（相对 `apps/macos`）；iOS 工程不链接它。

1. 打开 [`apps/MiniCPM.xcworkspace`](../MiniCPM.xcworkspace)（或 `apps/macos/MiniCPM.xcodeproj`），选 `My Mac` 运行。
2. 开发团队是个人团队 `6NY7CFCMUH`，自动签名，开启 App Sandbox。`PRODUCT_BUNDLE_IDENTIFIER` 是占位的 `dev.icebluesakura.minicpm.macos`。
3. 命令行构建：`xcodebuild -scheme MiniCPM -destination 'platform=macOS' build`（日常分析用 `analyze`）。

`MiniCPM/` 是同步文件夹，加删文件不用改工程。

## M1 签名开发构建：真实模型导入与常驻

默认 Xcode 构建仍是设计原型。当前 M1 开发构建单独打开真实模型准备界面，不运行 `StubEngine`、不显示单工聊天、也不启用麦克风。打包直接使用独立 macOS 工程，不通过共用 workspace 构建 iOS。

从 `minicpm-design` 根目录，在含 CMake 的开发环境中执行（`OMNI_SIGN_IDENTITY` 填本机 Apple Development 身份；`VOICE` 是本地上游 checkout 的 `default_ref_audio.wav`）：

```sh
# 需要相邻的 omni-duplex checkout（至少含 91545b2）和它已配置的原生构建目录。
cmake --build ../omni-duplex/build/native --target omni-duplex-helper --parallel
VOICE=../llama.cpp-omni/tools/omni/assets/default_ref_audio/default_ref_audio.wav
OUT=$(mktemp -d /private/tmp/minicpm-m1.XXXXXX)
OMNI_SIGN_IDENTITY="$OMNI_SIGN_IDENTITY" bash apps/macos/build-duplex-app.sh \
  ../omni-duplex/build/native/omni-duplex-helper "$VOICE" "$OUT/build"
mkdir "$OUT/relocated"
mv "$OUT/build/MiniCPM.app" "$OUT/relocated/"
open -R "$OUT/relocated/MiniCPM.app"
```

在 Finder 打开选中的 App，再用 **选择模型目录…** 导入带一份 `MiniCPM-o-4_5-*.gguf` 主权重的完整本地目录。App 只读扫描所选目录，生成短期 bookmark，释放自身访问权后才启动或调用 Helper。其余必需资源由引擎校验，缺件时报告文件名。开发构建不持久保存 bookmark，也不把临时授权扩展到未选中的目录。详情见 [`omni-duplex` Helper 协议](../../../omni-duplex/docs/helper-protocol.md)（相邻 checkout）。

加载后从 **开发 › 验证常驻会话** 创建并结束两轮无音频会话；界面只在实际收到两次关闭确认后报告第二轮的 `create_session` → `session_ready` 用时。**释放模型内存** 应回到导入状态。缺件反例可用临时目录中的空文件 `MiniCPM-o-4_5-test.gguf`，预期报告缺少 projector，随后可重新导入完整目录。

本机构建已从 Finder 验证上述流程；两轮由同一 Helper 执行，该次第二轮 **502.8 ms**，未过 `<500 ms`。这次没有开启音频设备；AEC、路由切换和双轨通话仍 **[待实测]**。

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
