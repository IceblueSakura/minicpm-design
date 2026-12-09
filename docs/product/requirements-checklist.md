# 端到端需求核对总表

本文是 **Sideband**（暂定应用名，OpenBMB 端侧桌面伴侣）的**纯设计层需求核对索引**，按能力模块汇总完整产品级规格、权威规范入口、受约束的安全不变式与当前收敛状态，供需求评审与逐条核对使用。

> **使用约定**：本表仅作核对索引，不重复改写规范细则；任何条款以链接指向的唯一权威文档为准，且不包含工程分期裁切、代码包结构或项目里程碑。状态标注含义：**已定版**（设计已收敛）、**[待实测]**（需目标 Apple Silicon macOS 真机验收）、**[待定 / 随模型能力演进]**（仅锁高层底线，细节随真实端侧模型能力反馈调整）、**[待定 / 待实测]**（留待实机对照实验裁决）、**[待引擎支持后开放]** / **[待引擎特征提取就绪 / 待实测]**（设计规格与产品定位已定，待底层原生 C++ 引擎能力落地后开放）、**[待确认规划 / 待团队讨论]**（尚待团队进一步讨论是否立项的远期方向）。

---

## 1. 产品定位、命名分层与永久反目标

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 名称分层与生态范围 | 暂定应用名 `Sideband`、底层 **`OpenBMB`** 模型生态与具体模型名严格分离；覆盖 `MiniCPM-o` + LES 下的 `MiniCPM5` / `MiniCPM-V 4.7` + `MiniCPM-OCR` + `MiniCPM-SALA`（不引入独立 `VoxCPM` 与专用 `AgentCPM` 模型）；技术仓路径与 `$extensions.minicpm` 暂不变 | — | [README.md](../../README.md) · [copy-i18n.md](../style/copy-i18n.md) | 已定版（应用名暂定） |
| 纯端侧隐私定位 | 100% 本地推理，彻底移除远端推理回退（无 `place = remote`）；聚焦高隐私日常个人事务 | `I1` `I2` | [vision-and-principles.md](vision-and-principles.md) | 已定版 |
| Apple 桌面生态聚焦 | 深度聚焦 Apple Silicon macOS + iCloud + Continuity，不做跨 OS 最大公约数抽象 | — | [vision-and-principles.md](vision-and-principles.md) · [platforms/README.md](../platforms/README.md) | 已定版 |
| 永久反目标红线 | 不做拟人头像/卡通桌宠、不做多 Agent 看板/重型 Shell 代理、不做多模型跑分试验台、不做默认/静默/写盘式后台偷录回溯、不做云端回退/付费/遥测、不做赛博霓虹仪表盘 | `I2` `L1` | [vision-and-principles.md](vision-and-principles.md) | 已定版 |

---

## 2. 视觉风格、色彩门禁与双语白话

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 总体视觉气质与“纸与器” | 「现代文房纸器 × Apple 原生工具 × 安静精密仪器」；功能层用 `.ultraThinMaterial`，内容层用不透底主题纸面；放松像素级微约束 | — | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 |
| 色彩语义与 1,600 组门禁 | 青瓷/靛蓝/紫藤/海青（模型前景色 + 深色沉稳实心按钮填充）、墨（你与中性气泡）、朱砂（专锁采集与高风险，Liquid Glass 上采用内嵌采集点/通道胶囊不叠硬边框）、琥珀（待确认/低把握核验）、4 枚锁定图表色；`node tools/tokens.mjs` 全量校验通过后单向导出 | `L1` | [design-system.md](../style/design-system.md) | 已定版 |
| 3 档表面 × 4 档模型强调色 | `plain` 原生（默认，深色原生炭灰）/ `xuan` 宣纸 / `lab` 实验台 × `celadon` 青瓷（默认）/ `indigo` 靛蓝 / `wisteria` 紫藤 / `cerulean` 海青；系统标准控件交给 macOS 原生强调色（取消私有键探测），模型色仅作用于模型语义元素防与朱砂冲突 | `L1` | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 |
| 标志图形与双轨波形 | 静态十短线品牌标（上五墨下五青瓷）；左→右时间轴双轨波形，重叠铺 `overlap`；23 张真机 Retina 渲染基线 | `L1` `L5` | [design-system.md](../style/design-system.md) · [renders/README.md](../platforms/macos/style/renders/README.md) | 已定版 |
| 纯端侧白话、双语与合规句式 | 无感叹号/卖萌/道歉；技术词仅作可隐藏小字旁注；聚焦 `zh-Hans` + `en` 双语（繁中留待社区扩展）；必留合规句式完整不拆拼 | `I1` | [copy-i18n.md](../style/copy-i18n.md) | 已定版 |
| 轻量随包字体与系统正文切换 | 仅随包轻量代码块字体 JetBrains Mono（SIL OFL）；回答正文走 macOS 原生无衬线/衬线（及本机已装字体）切换，不捆绑大体积中文字体包 | — | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 · OFL 展示 **[待实测]** |

---

## 3. 桌面原生表面、单一 SwiftUI 渲染边界与均衡 8 页设置

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 原生桌面表面与单一 SwiftUI 渲染边界 | 全量可见 UI 与主题由单一 SwiftUI 视图层渲染（AppKit 仅封于非抢焦 HUD / 屏幕圈注薄 `NSPanel` 壳与系统服务 API；主窗多行输入区原生 SwiftUI 优先，仅实测 IME/粘贴缺陷时单点退守 `NSTextView`）；包含精简状态与捕获 HUD 胶囊（无输入框/切模/内存提醒/脱敏，捕获交付主窗当前对话草稿）、菜单栏 `MenuBarExtra`、单层原生 Toolbar 极简双栏主窗、独立 SwiftUI 浮动隐私脱敏窗（`.windowLevel(.floating)` 默认置顶可切换）、`⌥⌘P` 活动监视器风格独立诊断窗、`⌘,` 均衡 8 页设置窗与原生 Sheet/原帧灯箱 | `L1` `I8` | [ui-spec.md](../platforms/macos/style/ui-spec.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 · 全屏空间置顶 / IME **[待实测]** |
| 极简防冲突快捷键（Keymap） | 全局仅「显隐状态与捕获 HUD」配默认键 `⇧⌘L`（可改），附现场捕获/短时音频回录等其余全局动作默认全部不绑定；窗内走 macOS 标准键（`⌘N` / 主窗 `⌘K` / `⌥⌘P` / `⌘,` / `⌘V`） | `L1` `I5` | [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 |
| 唯一对话容器与轻量操作 | 统一底栏平滑切入/退出实时；`对话 \| 流图` 双视图；**深度思考开关（`MiniCPM5` `<think>` 折叠）**、编辑重问、重新生成（菜单内可换用其他模型）、引用追问、结果另存为；主界面不常驻模型切换控件，参与模型逐轮写入折叠步骤行 | `I4` `I12` | [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 |
| 九类交互状态空间与横幅优先级 | 空态/准备加载/活跃执行/待确认/局部中断/降级边界/权限离线/可恢复错误/锁定遮蔽全覆盖；11 级全序状态横幅一次只显示最高一条 | `I1`–`I8` `L1`–`L5` | [information-architecture.md](information-architecture.md) · [state-and-invariants.md](state-and-invariants.md) | 已定版 |
| 均衡 8 页原生设置结构 | `通用` / `外观` / `声音与人设` / `实时会话` / `模型与运行（含完整模型库、自动释放与折叠高级参数）` / `隐私与安全` / `数据与同步` / `关于` | `I1`–`I12` | [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 |
| 附件预处理与排队重试 | 附件预处理失败绝不跳过附件仅发纯文字；破坏性切换必经排空 + 最多排队 1 条消息；`retrySend(itemID)` 仅重跑指定失败项 | `I4` | [state-and-invariants.md](state-and-invariants.md) | 已定版 |

---

## 4. 本机模型库、透明意图路由与黑盒引擎

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 四类角色模型库与 UMA 拟合 | 区分全双工（`MiniCPM-o`）/ 文字与文档（LES `MiniCPM5` + 超长低 KV `MiniCPM-SALA` `[待引擎支持后开放]`）/ 视觉（LES `MiniCPM-V 4.7`）/ 文档解析（`MiniCPM-OCR`）四类角色；按当前 Apple Silicon 统一内存当场给四档结论 | `I6` | [information-architecture.md](information-architecture.md) | 已定版 · `MiniCPM-SALA` **[待引擎支持后开放]** |
| 高精度文档解析与低把握核验 | 扫描 PDF、翻拍账单/体检单、复杂表格公式与屏幕局部不可复制区经 `MiniCPM-OCR` 纯本机转结构化 Markdown/表格，可无缝交文字专才分析；低把握数值/印章区支持琥珀色轻标提醒人工复核 | `I2` `I5` | [information-architecture.md](information-architecture.md) · [copy-i18n.md](../style/copy-i18n.md) | 已定版 |
| 录屏与短视频本机时间戳精看 | 仅承接本地视频文件（不内置录屏器）；`AVFoundation` 自适应抽帧 + 可选离线转写送 `MiniCPM-V 4.7` 输出可点击时间戳摘要，点击开高清原帧灯箱支持圈注/OCR；普通对话只存关键帧缩略图与引用，不整文件拷贝大视频 | `I1` `I4` `I5` `I9` | [information-architecture.md](information-architecture.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 · 抽帧预算 **[待实测]** |
| 闲置自动释放内存与离电省电 | 闲置自动释放统一内存**默认开启（30 分钟，可调 15/30/60 分钟或从不）**；离电自动切省电档**默认关闭**由用户按需开启 | — | [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 |
| 托管优先与外部导入策略 | 托管下载支持断点续传与删除；外部模型导入**默认复制到自有托管目录**（跨卷校验空间、同 APFS 卷直接 `clonefile` 写时复制而不因逻辑体积误拦剩余空间，保障 LES 稳定直读，删除仅删自有副本）；空间不足可选原地只读关联（仅取消关联不删原件）；文件态与内存态分离 | `I9` | [information-architecture.md](information-architecture.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 |
| 本机能力态与载入崩溃防循环 | `backendState` 区分 `notResponding` / `noModel` / `ready`；锁定模型缺模态时保留草稿并就地引导切换；载入崩溃标记阻断自动重载循环 | `I2` `I6` | [state-and-invariants.md](state-and-invariants.md) | 已定版 |
| 意图路由、专家切换与实时转交 | 锁死四条高层底线（当前模型透明、随时可手动切换、活跃实时不粗暴掐断 `L4`、切模不丢输入与缺模诚实降级）；具体自动路由策略、单槽 vs LES 流式换入/共驻及实时转交形态随 LES 能力演进 | `I4` `I12` `L4` `L5` | [memory-agent-routing.md](memory-agent-routing.md) · [live-session.md](live-session.md) | 底线已定 · 机制 **[待定 / 随 LES 与引擎能力演进]** |
| 纯黑盒原生 C++ 引擎与 LES 分层 | 引擎纯内存默认零落盘、不写含正文日志；强制守 `I4` 排空与真值遥测；不规定进程拓扑与内部路由算法；宏观调度与微观层内 LES 诚实分层 | `I4` `I5` `I6` | [memory-agent-routing.md](memory-agent-routing.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 |

---

## 5. 全双工实时视听、声音人设与三路回放

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 四轴状态机与 `L1–L5` | 生命周期 / 话轮 / 通道 / 质量四轴正交；四通道朱砂真相 `L1`、暂停人工恢复 `L2`、私密转外放先停 `L3`、不硬切 `L4`、保留转写音频与空白标记 `L5` | `L1`–`L5` | [live-session.md](live-session.md) | 已定版 |
| 独立解耦通道控制与打断 | 打断（`epoch` 递增 + 因果裁剪）、先听我说、单独静音麦、画面/圈注/相机切换、系统音开关、定格转文字、结束永远在最末可点 | `L1`–`L5` | [live-session.md](live-session.md) | 已定版 |
| 声音库与本地自定义参考音色 | 预置音色与离线音色包不重载主权重热切（任意原始录音端侧即时特征提取克隆 `[待引擎特征提取就绪 / 待实测]`）；本地自定义参考音色纯本地不进 iCloud、录/导前给本人授权告知、一键物理擦除；单工文字朗读仅在 `MiniCPM-o` 驻留时复用参考音色，其余专才驻留走系统离线 `AVSpeechSynthesizer` | `I9` `I10` | [live-session.md](live-session.md) · [privacy-and-compliance.md](privacy-and-compliance.md) | 已定版 · 原始录音特征提取 **[待引擎特征提取就绪 / 待实测]** |
| 轻量场景人设预设与单文件分享 | 组合称呼、系统指令、回答语言、默认音色、主动提醒与路由偏好；支持单文件导出分享（严禁含对话、全局偏好与自定义音色）；临时对话可手动选用通用预设但不留痕 | `I5` `I10` | [live-session.md](live-session.md) · [privacy-and-compliance.md](privacy-and-compliance.md) | 已定版 |
| 屏幕圈注与 Continuity Camera | 区分本地预览与真实送帧；单帧定格与极简圈注（框选/画笔/撤销）；窗口/区域/全屏看屏自动遮蔽密码与黑名单窗口；Mac 镜头与 iPhone Continuity Camera 切换 | `L1` `I8` | [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 · Continuity Camera **[待实测]** |
| 用户主动开启的系统音频共听 | 零默认/静默/写盘式后台偷录；仅实时内主动开启，支持单应用或排除 Sideband 自身的全系统输出；首次给知情同意提示；与麦解耦 | `L1` `L2` | [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 · Process Taps **[待实测]** |
| 短时纯内存音频回录（类 Instant Replay） | 默认彻底关闭，须用户显式开启；允许独立勾选来源（**默认仅勾选指定应用/系统音，麦克风须单独勾选**），纯 RAM 环形缓冲 **15 / 30 / 60 秒（默认 30 秒）**、零默认落盘、待命期持续亮 `L1` 信号；进入非 `已结束` 实时会话自动挂起移交采集权；仅主动触发才截出送模，锁屏/来电/退出即清 | `L1` `L2` `I5` `I8` | [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 可选能力 · **[待实测]** |
| 三路音频留存、自适应回放与离线转写 | 麦声 / 模型声 / 系统共听声三开关默认全开（临时对话物理旁路 `I5`）；多段互不覆盖、按实存音轨降级呈现；支持实时字幕或事后离线 `SpeechAnalyzer` 转写 | `I1` `I5` `I9` | [live-session.md](live-session.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 · `SpeechAnalyzer` **[待实测]** |
| 热/电四档降载与长闲置暂停 | 视觉四档（正常 / 放慢 / 只用声音 / 临界暂停）与纯语音临界暂停；默认 10 分钟静音前 30 秒提示并正式暂停 | `L1` `L2` `L5` | [live-session.md](live-session.md) | 已定版 · 阈值与供电信号 **[待实测]** |
| Omni 倾听模式与长上下文管理 | 收敛为两种模式：① **按下按键倾听**（仅按键期间采麦进输入，不听时模型仍会说，未按且他通道关时灭 `L1`）；② **自由对话**（全量连续进入 KV，不再做 VAD 静音门控，并按时间块写时序摘要作为模型历史上下文延伸时长，具体分块与摘要方案 `[待定 / 待实测]`，临时对话仅驻内存 `I5`） | `L1` `I5` | [live-session.md](live-session.md) | 模式已定 · 分块摘要 **[待定 / 待实测]** |

---

## 6. 轻量记忆、桌面现场、个人操作与按需联网搜索

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 少量全局用户偏好 | 类 Gemini 网页版少量精炼偏好；写入当场内联“已记住：……”附不限时撤销与编辑；设置内可增删改/暂停；临时对话**彻底隔离（不写且不自动注入）** | `I5` | [memory-agent-routing.md](memory-agent-routing.md) · [privacy-and-compliance.md](privacy-and-compliance.md) | 已定版 |
| 会话内记忆按需召回 | 长对话原文完整存于普通 Workspace；早期内容由模型自行通过工具或其他合适机制按需召回，调用以折叠步骤行透明留痕 | `I11` | [memory-agent-routing.md](memory-agent-routing.md) | 契约已定 · 机制 **[待定 / 随模型能力演进]** |
| 本地语义与视觉检索（RAG / Embedding） | 后台按需检索方向（如 `MiniCPM-Embedding` / `Reranker` / `VisRAG`），绝不做重型知识库管理台；若启用须严格遵守临时对话禁建（`I5`）、删会话/撤权同步清缓存（`I9`）与永不进 iCloud（`I10`） | `I5` `I9` `I10` | [memory-agent-routing.md](memory-agent-routing.md#13-本地语义与视觉检索方向待确认规划--待团队讨论) | **[待确认规划 / 待团队讨论]** |
| 桌面现场四步分离与敏感避让 | 干净唤起零抓取；附现场仅内存预览芯片（点 `×` 剔除、可圈注、发送才送模）；自动跳过密码管理器剪贴板、安全密码输入、锁屏与黑名单窗口 | `I5` `I8` `I11` | [information-architecture.md](information-architecture.md) · [memory-agent-routing.md](memory-agent-routing.md) | 底线已定 · 捕获组合 **[待定 / 随模型能力演进]** |
| 独立隐私脱敏工具窗（Local Redaction） | 完全独立于模型对话与 HUD，采用支持始终置顶（`.windowLevel(.floating)`，默认置顶且可一键切换）的原生 SwiftUI 独立工具窗，从菜单栏面板、应用菜单栏与系统右键唤起（不进对话内 Sheet 或主窗输入区，用完即关不拉起主窗）；纯本机产出脱敏副本（绝不代发外部请求、绝不覆盖原件、明示人工核对）；文本规则 + `MiniCPM5` 一致占位符替换；图片默认 Apple `Vision` 本地文字框与人脸定位 + 确定性规则零冷启实心遮罩去 EXIF（可用时按需 `MiniCPM-OCR` / `MiniCPM5` 增强）；**「真名 ↔ 占位符」还原映射表仅驻留当前内存，绝不落盘、锁屏/离开/退出即清且不记导出路径** | `I2` `I5` `I8` `I9` `I10` | [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) · [privacy-and-compliance.md](privacy-and-compliance.md) | 已定版 · 图形/右键 **[待实测]** |
| 个人数据协助、系统右键与批量提案 | 相册整理（归类/截屏大扫除/连拍择优）、个人文件夹整理、系统右键快捷服务（`NSServices`/访达 Quick Actions）、日历/提醒/备忘录/邮件草稿；过程折叠留痕；高风险改动须确认（大批量采用“对话摘要卡 + 原生 Sheet 微调”）；清理走废纸篓/最近删除、绝不静默自动发信 | `I2` `I5` `I9` `I11` | [memory-agent-routing.md](memory-agent-routing.md) · [privacy-and-compliance.md](privacy-and-compliance.md) | 底线已定 · 工具与授权 **[待定 / 随模型能力演进]** |
| 定时通知生命周期闭环 | 本地到点通知、尊重专注模式、可在对应对话与设置中查看或取消；临时对话禁建（`I5`）、删普通对话同步注销（`I9`）、锁定时点通知先解锁（`I8`） | `I5` `I8` `I9` | [information-architecture.md](information-architecture.md) · [state-and-invariants.md](state-and-invariants.md) | 已定版 · 系统通知 **[待实测]** |
| 按需联网搜索最小高层契约 | 仅在用户逐次明确确认后发送精简搜索词（绝不附带对话原文）；受 `I3` 离线硬阻断；拒绝或离线温和回退本机回答；真实发出才入 `I7` 联网记录并在步骤行透明留痕 | `I2` `I3` `I7` `I11` | [memory-agent-routing.md](memory-agent-routing.md#23-按需联网搜索的最小高层契约待定--随模型能力演进) | 底线已定 · 触发与实现 **[待定 / 随模型能力演进]** |

---

## 7. 隐私治理、安全锁、同步与合规

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 三个承诺与四类显式外网 | 隐私声明严格随 `syncOn` 切换；外网仅限 iCloud 私有同步、模型下载/更新检查、逐次确认的按需联网搜索、同意发送的脱敏崩溃报告，全部受 `I3` 硬阻断 | `I1` `I2` `I3` `I7` | [privacy-and-compliance.md](privacy-and-compliance.md) | 已定版 |
| 统一信任与审计视图 | 集中展示系统权限体检、隐私窗口黑名单、本机访问留痕（临时对话不入）与最近 7 天真实联网记录 | `I5` `I7` `I8` | [privacy-and-compliance.md](privacy-and-compliance.md) | 已定版 |
| 应用访问锁与防泄露 | Touch ID / Apple Watch / 密码验证；锁定态不暴露正文与无障碍树；退后台停止生成与排队 | `I8` | [privacy-and-compliance.md](privacy-and-compliance.md) · [state-and-invariants.md](state-and-invariants.md) | 已定版 |
| Workspace 安全删除与一键清空 | 路径防穿越 + `O_NOFOLLOW`；删会话立蔽检索 + 7 秒撤销 + 原子删目录 + 取消通知 + 异步注销 Spotlight；存储管理分级清理；一键清空全部隐私数据不可撤销 | `I9` | [privacy-and-compliance.md](privacy-and-compliance.md) · [state-and-invariants.md](state-and-invariants.md) | 已定版 |
| iCloud 选择性私有同步 | 默认关、排除整机备份；可选轻量（正文/偏好/人设）或含媒体音频；永久排除权重/自定义音色/草稿/令牌；串行互斥、删云先关、多机合并与离线自动恢复 | `I1` `I3` `I10` | [privacy-and-compliance.md](privacy-and-compliance.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 · 公证 DMG 端到端 **[待实测]** |
| 数据可携带性与发布合规 | 单文件便携导出/导入（含 AI 生成标记）；脱敏引擎诊断包导出前预览清单；集中政策链接、开源许可全文、AI 身份与医疗告知、Data Not Collected | `I1` | [privacy-and-compliance.md](privacy-and-compliance.md) · [copy-i18n.md](../style/copy-i18n.md) | 已定版 |

---

## 8. 按需精密观测仪器（极简主窗 + 独立诊断窗）

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 极简主窗弱提示与活动监视器诊断窗分工 | 取消主窗右侧检查器边栏，主窗默认 0 跳动数字，顶栏「诊断与性能」按钮以指针仪表图标常驻表达负载（无数字），可按需开启极简静态「上下文占用小圆环（悬停展示如 `12K/128K(10%)`）」；精简 HUD 不展示内存或性能数字；深度 RAM/UMA、分进程占用、多阶段耗时瀑布、KV/热档时序与脱敏诊断包（具体清单 `[待定]`）统一收口至 `⌥⌘P` 独立诊断与性能窗；设置内三档运行方式与折叠高级参数 | `I4` | [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 · 诊断包清单 **[待定 / 随引擎遥测能力演进]** |
| 统一数值口径与真值诚实 | 严格区分预估内存 / 实测 `phys_footprint`（模拟态标模拟）/ 磁盘占用；缺失指标直接省略绝不补 `0`；纯文本模型绝不画空白音视频柱 | — | [information-architecture.md](information-architecture.md) · [design-system.md](../style/design-system.md) | 已定版 |
| 安静精密视觉与 `Swift Charts` | 沿用当前主题纸面，严禁黑底霓虹；等宽数字、指针悬停读数、4 枚锁定低眩光图表色；伴侣浮条默认不显示性能数字 | `L1` | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 |

---

## 9. macOS 系统生态 API 与公证分发

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 音频媒体与路由 | `AVAudioEngine` + `VoiceProcessingIO`（多声道混缩单声道再重采样）；CoreAudio 监听默认输出触发 `L3` | `L1` `L3` | [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 |
| 桌面、图形与个人生态 API 边界 | `AXUIElement`（检 `IsSecureEventInputEnabled`）、`NSPasteboard`（跳过敏感标记）、`AVFoundation`（本地视频硬件抽帧）、`Vision` + `ImageIO`（本地人脸定位与 EXIF 剥离）、`NSServices` & 访达 Quick Actions、`CoreSpotlight`（仅自身会话私有捐赠）、`NSMetadataQuery`、`FileManager`（`trashItem`）、`PhotoKit`、`EventKit`、`UNUserNotificationCenter`、Quick Look、Share Extension、`LAContext` | `I5` `I8` `I9` `I11` | [system-integration.md](../platforms/macos/features/system-integration.md) | API 边界已定 · 实机行为 **[待实测]** |
| 公证独立 DMG 与 CloudKit 前提 | Developer ID + Hardened Runtime 深度签名（含嵌套推理子进程）+ 公证装订；非沙盒接入 CloudKit 须配显式 Bundle ID、生产容器、`aps-environment` 与 `Contents/embedded.provisionprofile`；排除整机备份 | `I10` | [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 · 全链路 **[待实测]** |

---

## 10. 核心安全不变式速查表（`I1–I12` & `L1–L5`）

| 编号 | 一句话核对锚点 | 权威定义 |
|---|---|---|
| `I1` | 隐私去向声明严格匹配 `syncOn` 真值，绝不隐瞒同步事实 | [state-and-invariants.md](state-and-invariants.md) |
| `I2` | 所有模型推理 100% 本地执行，绝无静默外传或远端推理回退 | [state-and-invariants.md](state-and-invariants.md) |
| `I3` | 离线模式硬阻断全部外网请求且不报成功，本机能力不受阻断 | [state-and-invariants.md](state-and-invariants.md) |
| `I4` | 破坏性重载或独占切换必经 `jobs == 0` 排空栅栏；最多排队 1 条且删/离即撤（多专才是否支持 LES 换入/共驻待演进） | [state-and-invariants.md](state-and-invariants.md) |
| `I5` | 临时对话应用存储零落盘、三路音频物理旁路、彻底隔离全局偏好（不写不自动注入）、禁建通知、零索引与零同步（未脱敏临时媒体禁另存；独立脱敏工具窗始终与会话解耦且零落盘不记路径） | [state-and-invariants.md](state-and-invariants.md) |
| `I6` | 载入崩溃标记阻止下次启动自动重载循环，停在提示态待人工操作 | [state-and-invariants.md](state-and-invariants.md) |
| `I7` | 联网记录仅记真正发出的外部请求，离线阻断或取消绝不留痕 | [state-and-invariants.md](state-and-invariants.md) |
| `I8` | 锁定态与录屏遮盖不暴露正文与无障碍树（点通知先解锁）；看屏命中密码/黑名单自动遮蔽 | [state-and-invariants.md](state-and-invariants.md) |
| `I9` | 防路径穿越与符号链接逃逸；7 秒撤销删目录 + 取消通知 + 异步注销索引；音色即时物理擦除；外部导入绝不删原件；异步任务不复活已删会话 | [state-and-invariants.md](state-and-invariants.md) |
| `I10` | iCloud 选择性同步永久排除权重/自定义音色/草稿/令牌；串行互斥、删云先关、多机合并、离线恢复自动续传 | [state-and-invariants.md](state-and-invariants.md) |
| `I11` | 本机读取、个人整理与可选按需联网搜索透明留痕；高风险变更预览确认可逆，绝不静默自动发信或出网 | [state-and-invariants.md](state-and-invariants.md) |
| `I12` | 当前服务模型透明且随时可手动切换；跨模型切模保草稿与上下文连续、缺模诚实降级（具体路由与切换策略随 LES 演进） | [state-and-invariants.md](state-and-invariants.md) |
| `L1` | 仅当四通道（麦/镜头/屏幕/系统音）真实采集或显式开启的短时音频回录待命（且无未结束实时会话）时才亮朱砂并明示通道组合 | [live-session.md](live-session.md) |
| `L2` | 任何原因进入正式暂停停采后，必须经用户显式点击才恢复采集 | [live-session.md](live-session.md) |
| `L3` | 音频输出从耳机/AirPods 等私密设备变为外放时必先暂停等待确认；反向不暂停 | [live-session.md](live-session.md) |
| `L4` | 任一对话实时会话处于非 `已结束`（含 `暂停`）态时禁止未经同意粗暴抢占或掐断对话与丢弃上下文；跨会话切模需展示横幅 #9 并经确认结束与 `I4` 排空（具体专才转交形态随 LES 与引擎能力演进） | [live-session.md](live-session.md) |
| `L5` | 中断、暂停、重连或意外退出均保留已生成转写与按三路开关实存音频，并插入空白时长标记 | [live-session.md](live-session.md) |

---

## 11. 开放演进项与真机待测集中台账

以下两类条目在需求核对时应刻意保持开放或留待真机实测，避免在纸面上过早锁死：

### 待确认规划（`[待确认规划 / 待团队讨论]`）
1. **本地语义与视觉检索（RAG / Embedding）**（是否引入 `MiniCPM-Embedding` / `MiniCPM-Reranker` / `VisRAG` 作后台长会话多附件召回或相册/文件夹语义定位；绝不做重型知识库管理台，前置锁死 `I5`/`I9`/`I10` 缓存底线）— [memory-agent-routing.md](memory-agent-routing.md#13-本地语义与视觉检索方向待确认规划--待团队讨论)

### 开放演进项与待引擎支持项（`[待定 / ...]`、`[待引擎支持后开放]`、`[待引擎特征提取就绪 / 待实测]` 与 `[待定 / 待实测]`）
1. **意图路由、专家切换与实时转交具体策略**（自动路由触发、单槽切换 vs LES 极速换入/局部共驻、实时中转交形态；锁死透明、手动可控与 `L4`/`I4` 底线）— [memory-agent-routing.md](memory-agent-routing.md#3-意图路由专家切换与纯黑盒调度契约i12--待定--随-les-与引擎能力演进)
2. **脱敏引擎诊断包完整导出字段清单**（主窗微提示已收敛为默认 0 跳动数字 + 顶栏负载仪表 + 可选上下文小圆环；诊断包内部打包文件与遥测字段随引擎演进）— [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md)
3. **桌面个人事务 / Agent 执行细则**（具体工具列表、授权粒度、循环步数/预算与附现场默认捕获组合）— [memory-agent-routing.md](memory-agent-routing.md#2-桌面现场与个人事务操作方向待定--随模型能力演进)
4. **会话内长上下文召回机制**（原文检索工具、分段摘要或其他端侧友好策略）— [memory-agent-routing.md](memory-agent-routing.md#12-会话内记忆召回in-conversation-recall)
5. **按需联网搜索具体交互与检索引擎集成**（仅锁五条高层防线）— [memory-agent-routing.md](memory-agent-routing.md#23-按需联网搜索的最小高层契约待定--随模型能力演进)
6. **自由对话分块时序摘要长上下文方案**（模式已收敛为「按键倾听（不听时也会说）+ 自由对话全量进 KV」，不再做 VAD 静音门控；自由对话下按时间块写时序摘要作历史上下文的具体分块粒度、摘要生成与回注方案待定）— [live-session.md](live-session.md#omni-倾听模式与长会话上下文管理)
7. **`MiniCPM-SALA` 超长低 KV 专才推理支持（`[待引擎支持后开放]`）** — [information-architecture.md](information-architecture.md) · [memory-agent-routing.md](memory-agent-routing.md)
8. **任意原始录音端侧即时特征提取克隆（`[待引擎特征提取就绪 / 待实测]`）** — [live-session.md](live-session.md)

### 关键真机待测项（`[待实测]`）
1. **公证非沙盒 DMG 接入 iCloud CloudKit 全闭环**（含 `Contents/embedded.provisionprofile`、加密同步、多机合并与删云）— [system-integration.md](../platforms/macos/features/system-integration.md#4-developer-id-公证独立分发-dmg-与-icloud-cloudkit)
2. **Core Audio Process Taps 主动系统音频共听与显式开启的短时纯内存音频回录**（单应用/排除自身全系统采集、RAM 环与 `VoiceProcessingIO` 切换衔接、功耗与控制中心双隐私灯表现）— [system-integration.md](../platforms/macos/features/system-integration.md#1-硬件媒体与设备传感归属-app-媒体宿主) · [live-session.md](live-session.md)
3. **iPhone Continuity Camera 切换、本地视频自适应抽帧预算、热/电四档降载阈值与离线 `SpeechAnalyzer` 转写** — [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md)
4. **Apple 个人生态与图形脱敏实机权限及交互**（`AXUIElement` 安全输入跳过、`Vision` 人脸检测 + EXIF 剥离、`NSServices`/访达 Quick Actions、`NSMetadataQuery`、`PhotoKit`、`EventKit`、邮件草稿移交、`SMAppService` 开机自启、排除整机备份）— [system-integration.md](../platforms/macos/features/system-integration.md)
5. **macOS 界面表现实测项**（主窗多行输入区原生 SwiftUI 中文 IME 组合态与富粘贴实测［必要时单点退守 `NSTextView` 桥接］、状态与捕获 HUD 全屏空间置顶、VoiceOver 与全双工声学叠音、随包 JetBrains Mono OFL 展示）— [ui-spec.md](../platforms/macos/style/ui-spec.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md)
