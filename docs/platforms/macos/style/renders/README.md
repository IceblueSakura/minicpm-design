# macOS 真机效果图基线

本目录存放 **Sidelamp**（`Sidelamp · by OpenBMB`）macOS 端 3 表面 × 4 模型强调色、非抢焦伴侣浮条、全双工实时会话、桌前感知、双语本地化与设置的**真机原生 Retina 渲染图**。只保留真实运行 Mac App（`-preview-scenario` 种子态）截取的 PNG 原图，不放模拟生成图。视觉规则见 [../ui-spec.md](../ui-spec.md) 与 [设计系统](../../../../style/design-system.md)。

## 当前基线

当前存放 **23 张 macOS 原生 Retina 截图**（2026-12-12 整体刷新，Apple M5 · macOS 27.3 / Xcode 27.2，已全部切换为 `Sidelamp` 品牌资产、极简双栏主窗、置顶「今日」伴随流与正交 3 表面 × 4 模型强调色）：

- **主对话窗表面、强调色与双语基线（10 张）**：`mac-chat-{plain,xuan,lab}-{light,dark}.png`、`mac-chat-xuan-light-indigo.png`、`mac-chat-plain-dark-wisteria.png`、`mac-chat-plain-light-ready.png`、`mac-chat-plain-dark-en.png`；
- **全双工实时会话、对话活跃窗口与离开桌前软状态（5 张）**：`mac-live-{plain-light,plain-dark,xuan-light}.png`、`mac-live-lab-dark-ambient.png`（持续倾听 + `对话中`）、`mac-live-xuan-dark-away.png`（`离开桌前` + 摄像头 `L1`）；
- **非抢焦 `NSPanel` 伴侣浮条（6 张）**：`mac-companion-plain-{light,dark}-{collapsed,expanded}.png`、`mac-companion-plain-dark-ambient.png`（实时波形 + `对话中` + `L1`）、`mac-companion-plain-light-reminder.png`（卡片先行到点提醒）；
- **设置页外观色板与双语界面（2 张）**：`mac-settings-appearance-xuan-light.png`（3 表面 × 4 模型强调色）、`mac-settings-general-plain-dark-en.png`（英文界面与实时切换「界面语言」）。

## 文件命名规范

`<设备>-<画面>-<表面>-<外观>[-hc][-<变体>].png`

| 段 | 取值 |
|---|---|
| 设备 | `mac` |
| 画面 | `chat`、`live`、`companion`、`settings-appearance`、`settings-general` |
| 表面 | `plain`、`xuan`、`lab` |
| 外观 | `light`、`dark` |
| `-hc` | 增强对比度 |
| 变体 | 对比维度或场景标注，如 `indigo`、`wisteria`、`ready`、`en`、`ambient`、`away`、`collapsed`、`expanded`、`reminder` |

## 截屏要求

- 主窗口统一固定 `1280 × 800 pt`（`2560 × 1600 px` Retina），伴侣浮条与设置窗取内容自适应尺寸；使用 `screencapture -o -x -l <窗口号>` 截单窗不带阴影，保留 PNG 原图不做有损压缩。

## 渲染走查记录

| 日期 | 文件 | 系统和 Xcode 版本 | 设备 | 走查结论 |
|---|---|---|---|---|
| 2026-12-12 | `mac-chat-{plain,xuan,lab}-{light,dark}.png`、`mac-chat-xuan-light-indigo.png`、`mac-chat-plain-dark-wisteria.png`、`mac-chat-plain-light-ready.png`、`mac-chat-plain-dark-en.png`（10 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 全面替换 2026-12-05 旧命名与三栏基线；确认 `Sidelamp` 极简双栏、置顶「今日」伴随流、3 表面 × 4 模型强调色明暗对比与英文主窗无漏译 |
| 2026-12-12 | `mac-live-{plain-light,plain-dark,xuan-light}.png`、`mac-live-lab-dark-ambient.png`、`mac-live-xuan-dark-away.png`（5 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 确认收窄居中双轨陪伴态波形、持续倾听 `对话中` 活跃标记、`离开桌前` 软状态与 `L1` 麦克风/摄像头朱砂提示边界 |
| 2026-12-12 | `mac-companion-plain-{light,dark}-{collapsed,expanded}.png`、`mac-companion-plain-dark-ambient.png`、`mac-companion-plain-light-reminder.png`（6 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 确认无边框 Liquid Glass `NSPanel` 自适应尺寸、三档在场切换、实时波形字幕与卡片先行到点提醒（`延后 10 分钟 / 完成 / 取消提醒`） |
| 2026-12-12 | `mac-settings-appearance-xuan-light.png`、`mac-settings-general-plain-dark-en.png`（2 张） | macOS 27.3 / Xcode 27.2（27B52） | Apple M5 | 确认 3 表面 × 4 模型强调色选择面板与英文「设置 › 通用 › 界面语言」侧栏 8 项完整不截断、切换后主窗与设置窗实时生效 |
