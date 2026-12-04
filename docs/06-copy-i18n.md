# 文案与多语言

第一阶段支持 English、简体中文、繁體中文（台灣）、繁體中文（香港）。网页原型目前仅含简体中文；iOS 客户端已通过原生 String Catalog 接入四语，以简体中文作为源语言。

## 文案原则与技术词的位置

| 原则 | 例子 |
|---|---|
| 先说发生了什么，再说能做什么 | 连不上本机模型。它没有响应，你写的内容会留在这里。 |
| 写结果，不写机制 | 回答更完整，响应更慢 |
| 第二人称称呼用户，第三人称“它”称呼模型 | 它现在听不到也看不到 |
| 不用感叹号，不卖萌，不道歉 | 用“没有发出去”，不用“抱歉，发送失败了！” |
| 状态短，说明完整 | 状态词 2–6 字，说明是完整句子 |
| 隐私声明说事实 | 只在这台设备上处理，内容不会离开 |
| 按钮用动词，写清后果 | 下载 6.0 GB、外放继续、带上摘要新开 |

模型用“它”，产品名用 MiniCPM；实时转写里说话人叫“你”和“MiniCPM”。错误文案结构：**一句话说事实 + 一句话说下一步 + 动作按钮**（用户输入若保留则明确写出）。

### 技术词的位置

主文案、按钮、状态词和错误文案**不使用**技术词（推理、量化、token、KV、上下文窗口、Agent、Skill、Harness、后端、WebSocket、参数名）。技术词仅作为**小字**紧跟在白话后面，出现在：回答下方的测量行、运行详情、运行方式档位小字、运行参数、规格精度标记（`Q4`、`F16`）、侧栏资源状态明细及开发者页面；去掉小字后白话依然完整。关闭“显示技术信息”后，这些小字与测量一起隐藏。

| 白话 | 旁注小字 |
|---|---|
| 对话记忆长度 | `n_ctx` |
| 回答长度上限 | `max_tokens` |
| 轻量 / 完整 | Q4 / F16 |
| 生成速度 | tok/s |
| 上下文缓存 | KV |

## 语言标识与术语表

| 语言 | BCP 47 | Apple | Android 资源目录 | 网页 `lang` |
|---|---|---|---|---|
| English | `en` | `en` | `values` | `en` |
| 简体中文 | `zh-Hans` | `zh-Hans` | `values-b+zh+Hans` | `zh-Hans` |
| 繁體中文（台灣） | `zh-Hant-TW` | `zh-Hant-TW` | `values-b+zh+Hant+TW` | `zh-Hant-TW` |
| 繁體中文（香港） | `zh-Hant-HK` | `zh-Hant-HK` | `values-b+zh+Hant+HK` | `zh-Hant-HK` |

Apple 的台湾与香港资源必须分开建，不能将香港文案放进通用繁体资源；语言列表用各语言自己的名字显示，不翻译。iOS 界面语言跟随系统，应用内“界面语言”直接跳转到系统的 App 设置，不在应用内另存第二套语言偏好。

### 术语表

以下为第一版术语，**繁体两列仍需母语审校**，不能通过简繁自动转换生成：

#### 核心概念与场景

| 概念 | 简体中文 | 台灣 | 香港 | English |
|---|---|---|---|---|
| 对话 / 新对话 / 临时对话 | 对话 / 新对话 / 临时对话 | 對話 / 新對話 / 臨時對話 | 對話 / 新對話 / 臨時對話 | Chat / New chat / Temporary chat |
| 实时会话 | 实时会话 | 即時對話 | 即時對話 | Live |
| 应用场景 | 应用场景 | 應用情境 | 應用場景 | Scene |
| 记忆 / 已记住的内容 | 记忆 / 已记住的内容 | 記憶 / 已記住的內容 | 記憶 / 已記住的內容 | Memory / Saved memories |
| 主动提醒 / 定时通知 | 主动提醒 / 定时通知 | 主動提醒 / 定時通知 | 主動提示 / 定時通知 | Nudges / Scheduled notification |
| 这台设备 / 本机处理 | 这台设备 / 本机处理 | 這部裝置 / 在裝置上處理 | 此裝置 / 在裝置上處理 | This device / On device |
| 规格（轻量 / 完整） | 规格（轻量 / 完整） | 規格（輕量 / 完整） | 規格（輕量 / 完整） | Size (Lite / Full) |
| 模型类型（全能 / 看图） | 全能 / 看图 | 全能 / 看圖 | 全能 / 看圖 | All-in-one / Vision |
| 拍照提问 / 说话输入 | 拍照提问 / 说话输入 | 拍照提問 / 語音輸入 | 拍照提問 / 語音輸入 | Ask with a photo / Dictate |
| 备份 / 远看模式 | 备份 / 远看模式 | 備份 / 遠看模式 | 備份 / 遠看模式 | Backup / Far view |
| `life` | 生活助手 | 生活助理 | 生活助手 | Everyday |
| `work` | 工作助手 | 工作助理 | 工作助手 | Work |
| `game` | 游戏助手 | 遊戲助理 | 遊戲助手 | Gaming |
| `community` | 社区助手 | 社群助理 | 社群助手 | Community |

“主动提醒”指模型在实时对话里先开口，“定时通知”指系统到点发通知，不可混用；“社区”在港台线上语境用“社群”。

#### 差异较大的日常词

| 简体中文 | 台灣 | 香港 | English |
|---|---|---|---|
| 隐私 / 移动网络 | 隱私 / 行動網路 | **私隱** / **流動數據** | Privacy / Cellular |
| 麦克风 / 摄像头 / 屏幕 | 麥克風 / 相機 / 螢幕 | **咪高風** / 相機 / 螢幕 | Microphone / Camera / Screen |
| 软件 / 网络 / 撤销 | 軟體 / 網路 / 復原 | **軟件** / **網絡** / **還原** | Software / Network / Undo |
| 设置 / 默认 / 文件 / 数据 | 設定 / 預設 / 檔案 / 資料 | 設定 / 預設 / 檔案 / 資料 | Settings / Default / File / Data |
| 联网 / 缓存 / 视频 / 音频 | 連網 / 快取 / 影片 / 音訊 | 連線 / 快取 / 影片 / 音訊 | Online / Cache / Video / Audio |

#### 实时控制与状态（下阶段）

| 类别 | 简体中文 | 台灣 / 香港 | English |
|---|---|---|---|
| 控制（中文 ≤4 字，英文 ≤6 字符） | 麦克风、画面、定格提问、先听我说、转文字、更多、继续、结束 | 麥克風(港:咪高風)、畫面、定格提問、先聽我說、轉文字、更多、繼續、結束 | Mic, Video, Freeze, Wait, Type, More, Resume, End |
| 状态词 | 聆听中、正在听你说、正在回应、听到你了，先停下、已暂停、正在重连、正在重启 | 同术语映射 | Listening, Hearing you, Replying, Go ahead, Paused, Reconnecting, Restarting |
| 取景标签 | 本机处理 · 每秒看 1 帧 / 正在上传 · 每 2 秒看 1 帧 / 模型看不到画面 | 同术语映射 | On device · 1 fps / Uploading · 0.5 fps / Video off |

## 全球发布合规文案

以下为合规必留句式草案（中文占位符用 `{host}`、`{运营方}`，英文用 `{host}`、`{operator}`，禁止拆分拼接）：

| 位置 | 简体中文 | English |
|---|---|---|
| 欢迎页与新对话空状态 | 你在和 AI 模型对话，它可能出错，重要信息请核实。 | You are talking to an AI model. It can be wrong. Check anything important. |
| AI 回答无障碍标签 | 以“AI 回答”开头 | Starts with “AI answer” |
| 体检等医疗场景 | 仅帮助理解，不能替代医生。 | This only helps you read it. It is not a substitute for a doctor. |
| 在线备用说明与按钮 | 开启后，当这台设备跑不了时，你发出的文字、图片和文件会发送到 {host} 处理。{host} 由 {运营方} 运营，处理方式见其隐私政策。端侧对话不受影响。（开启并同意 / 暂不开启） | When this device cannot run the model, the text, images, and files you send go to {host}. {host} is operated by {operator}. See their privacy policy. On-device chats stay on this device. (Turn on and agree / Not now) |
| 发送前 / 回答下方 | 将发送到 {host} / 经 {host} 处理 | Will be sent to {host} / Processed by {host} |
| 欢迎页底部 / iCloud 备份 | 隐私政策 · 使用条款 / 存在你自己的 iCloud，开发者看不到。 | Privacy Policy · Terms of Use / Stored in your iCloud. The developer cannot see it. |

“关于与法律”页包含：版本号、隐私政策、使用条款、开源许可（含 MiniCPM 模型许可与字体 OFL 全文）、联系反馈、无障碍说明。

## 长度预算、排版与字符串组织

- **长度预算**：实时控制中文 4 字/英文 6 字符；状态词中文 9 字/英文 16 字符（超出换行）；取景标签中文 12 字/英文 20 字符；常规按钮中文 8 字/英文 18 字符（超出纵排）；设置项名称允许换行且隐私文字绝不截断。
- **Dynamic Type 与辅助功能字号**：iOS 不为了英文长文案缩小字号；辅助功能大字号下设置项的说明与操作改为纵向排列，对话长横幅移入可滚动内容区，输入区保持固定在底部。
- **格式规则**：容量、时长、相对日期一律用系统格式化器后再插入完整句子；简体中英数字间留空格；引号简体用“ ”、繁体用「 」、英文用 “ ”；英文同一句多个数量各自使用平台复数 substitution。
- **平台字符串管理**：
  - **iOS**：使用 SwiftUI 源文字面量与 `Localizable.xcstrings`（系统权限说明在 `InfoPlist.xcstrings`），动态文案用 `String(localized:)`，同词异义（如欢迎的 Continue 与恢复下载的 Resume）用带 `defaultValue` 和注释的 `LocalizedStringResource` 区分。
  - **Web / Android**：Web 暂停期间待重构时再把组件内中文抽入消息表并跟随 `lang`；使用按界面位置命名的语义键（如 `live.dock.mute`、`privacy.promise.local`），不用序号。
  - **非界面内容不翻译**：用户输入、对话标题、真实文件名、记忆、模型回答和模型提示词不随界面语言自动翻译。
- **字体、回答语言与方向**：台湾与香港繁体按 `lang` 选字形（Apple 平台有 PingFang SC/TC/HK；Web 按 `lang` 切换；Android 需实机确认 **[待实测]**）。回答语言与界面语言分开设置；香港粤语能力取决于模型支持。原生端使用 leading / trailing，双轨波形时间轴始终从左到右。
