# macOS 真机效果图基线

本目录存放 macOS 端“纸与器”6 主题、非抢焦伴侣浮条与全双工主窗的**真机原生 Retina 渲染图**。只保留真实运行 Mac App 截取的 PNG 原图，不放模拟生成图。视觉规则见 [../ui-spec.md](../ui-spec.md) 与 [设计系统](../../../../style/design-system.md)。

## 当前基线

已于 2026-12-05 在 Apple M5（macOS 27.3 / Xcode 27.2）真机产出并确认定稿首批 **23 张 macOS 原生渲染图**，涵盖：
- 6 套主题（`plain` / `celadon` / `xuan` / `indigo` / `wisteria` / `lab`）浅色与深色主对话窗（12 张）；
- 真实非抢焦 `NSPanel` 桌面伴侣浮条收起胶囊态、展开控制态、拔耳机暂停态与深浅壁纸对比（6 张）；
- 主对话窗全双工实时控制条、双轨波形、暂停空白、双轨回放卡与历史微距检查器参考（5 张）。

> **基线演进说明**：该批 2026-12-05 真机基线早于主窗极简化定版、主题解耦（现拆分为 `3 档表面 × 4 档模型强调色`）、伴侣浮条精简（现收敛为无输入框的「状态与捕获 HUD 胶囊」）与后续命名收口——截图中的旧应用与说话人名 `MiniCPM`（现定版为暂定名 `Sideband` / 中性称呼“它”）、右侧检查器边栏与已禁用的 `⌘I` 开关（现统一收口至 `⌥⌘P` 独立诊断与性能窗）、回答正文使用的更纱黑体（现改用 macOS 原生无衬线/衬线字体，安装包仅随包 JetBrains Mono），以及 `mac-live-*` 顶部开发态 Fixture 切换栏均仅作历史视觉色温参考，不作为下游 UI 功能与文案依据；视觉色系、纸面基调、非抢焦玻璃浮条材料与双轨波形基线仍持续有效。

## 文件命名规范

`<设备>-<画面>-<主题>-<外观>[-hc][-<变体>].png`

| 段 | 取值 |
|---|---|
| 设备 | `mac` |
| 画面 | `chat`、`code`、`settings-appearance`、`live`、`companion` |
| 主题 | `plain`、`celadon`、`xuan`、`indigo`、`wisteria`、`lab` |
| 外观 | `light`、`dark` |
| `-hc` | 增强对比度 |
| 变体 | 对比维度标注，如 `collapsed`、`expanded`、`paused`、`replay`、`gallery`、`font-sarasa` |

## 截屏要求

- 窗口尺寸 `1280 × 800 pt` Retina；使用 `screencapture -o -l <窗口号>` 截单窗不带阴影，保留 PNG 原图不做有损压缩。

## 渲染走查记录

| 日期 | 文件 | 系统和 Xcode 版本 | 设备 | 走查结论 |
|---|---|---|---|---|
| 2026-12-05 | `mac-chat-{plain,celadon,xuan,indigo,wisteria,lab}-{light,dark}.png`（12 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 6 主题纸面与系统底色明暗对照通过；同步确认非激活深色窗下改用 `minicpmProminentPill` 修复主按钮对比度 |
| 2026-12-05 | `mac-companion-celadon-{light,dark}-{expanded,collapsed}.png`、`mac-companion-celadon-dark-{paused,gallery}.png`（6 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 验证无边框 `NSPanel` 使用 `.ultraThinMaterial` 消除边框色散，确认 `L1` 朱砂边界、双轨波形与 `L3` 拔耳机暂停态 |
| 2026-12-05 | `mac-live-{celadon-light,celadon-dark,xuan-light,lab-dark,celadon-dark-replay}.png`（5 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 确认实时控制条、双轨波形、暂停空白、双轨回放卡与右侧微距检查器层次 |
