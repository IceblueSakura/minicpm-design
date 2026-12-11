# macOS 真机效果图基线

本目录存放 macOS 端主题底面、非抢焦伴侣浮条与全双工主窗的**真机原生 Retina 渲染图**。只保留真实运行 Mac App 截取的 PNG 原图，不放模拟生成图。视觉规则见 [../ui-spec.md](../ui-spec.md) 与 [设计系统](../../../../style/design-system.md)。

## 当前基线

当前存放首批 **23 张 macOS 原生 Retina 截图**（Apple M5 · macOS 27.3 / Xcode 27.2），作为色彩色温、深浅主题纸面与玻璃材料对比的真机参考基线：
- 主对话窗浅色与深色表面色彩对比参考（12 张）；
- 非抢焦 `NSPanel` 桌面伴侣浮条材料、`L1` 朱砂信号与 `L3` 拔耳机暂停态参考（6 张）；
- 主对话窗全双工实时控制条、双轨波形、暂停空白与回放卡参考（5 张）。

> **参考边界**：该批截图用于验证色彩色系、纸面基调、非抢焦玻璃材料与波形对比度；产品最新命名（**`Sidelamp`**）、Logo 图标、极简双栏布局（无右侧检查器边栏）与交互文案一律以 [ui-spec.md](../ui-spec.md) 与 [design-system.md](../../../../style/design-system.md) 为准，待 `Sidelamp` 实机界面更新后整体刷新本目录。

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
