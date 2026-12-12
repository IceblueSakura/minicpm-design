# 端到端需求核对总表

本文是 **Sidelamp**（`Sidelamp · by OpenBMB` 端侧全天候书桌伴侣）的**纯设计层需求核对索引**，按能力模块汇总完整产品级规格、权威规范入口、受约束的安全不变式与当前收敛状态，供需求评审与逐条核对使用。

> **使用约定**：本表仅作核对索引，不重复改写规范细则；任何条款以链接指向的唯一权威文档为准，且不包含工程分期裁切、代码包结构或项目里程碑。状态标注含义：**已定版**（设计已收敛）、**[待实测]**（需目标 Apple Silicon macOS 真机验收）、**[待定 / 随模型能力演进]**（仅锁高层底线，细节随真实端侧模型能力反馈调整）、**[待定 / 待实测]**（留待实机对照实验裁决）、**[待引擎支持后开放]** / **[待引擎特征提取就绪 / 待实测]**（设计规格与产品定位已定，待底层原生 C++ 引擎能力落地后开放）、**[待确认规划 / 待团队讨论]**（尚待团队进一步讨论是否立项的远期方向）。

---

## 1. 产品定位、命名分层与永久反目标

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 名称分层与品牌定名 | 正式应用名 **`Sidelamp`**（对外配合 `by OpenBMB` 生态背书）、底层 **`OpenBMB`** 模型生态与具体模型名严格分离；覆盖 `MiniCPM-o` / 下一代 Time-Aware Omni + LES 下的 `MiniCPM5` / `MiniCPM-V 4.7` + `MiniCPM-OCR` + `MiniCPM-SALA`（不引入独立 `VoxCPM` 与专用 `AgentCPM` 模型）；既有技术仓路径、`MiniCPM` Xcode Target 与 `$extensions.minicpm` 暂保持稳定 | — | [README.md](../../README.md) · [copy-i18n.md](../style/copy-i18n.md) | 已定版 |
| 产品主轴与双向飞轮定位 | 以「全天候陪伴 + 三档监听与时间感知」为主轴、「单一伴侣派发 LES 专才」为能力放大器、「`⌥⌘P` 透明诊断窗」为社区观测底座；100% 本地推理无远端回退（无 `place = remote`），以高频真实桌面场景反哺下一代模型与引擎演进；脱敏/整理等收作延伸技能池 | `I1` `I2` | [vision-and-principles.md](vision-and-principles.md) | 已定版 |
| 桌面生态聚焦（Apple Silicon macOS） | 现阶段彻底聚焦桌面端（Apple Silicon macOS UMA 主场 + EventKit 提醒/日历 + Continuity + iCloud），未来移动版以“桌面精简延展版”迭代 | — | [vision-and-principles.md](vision-and-principles.md) · [platforms/README.md](../platforms/README.md) | 已定版 |
| 永久反目标红线 | 不做拟人头像/卡通桌宠、不做多 Agent 看板/重型 Shell 代理、不做多模型跑分试验台、不做未经显式开启或无 `L1` 信号的采集、不默认把全天环境音或桌前画面落盘或送出设备（以去向为界）、不做云端回退/付费/遥测、不做赛博霓虹仪表盘 | `I2` `L1` | [vision-and-principles.md](vision-and-principles.md) | 已定版 |

---

## 2. 视觉风格、色彩门禁与双语文案

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 总体视觉气质与温润陪伴微调 | 依托 `Sidelamp`「经典青瓷罩书桌台灯 × 暖米柔光 × 沉稳炭墨」配色默契：保持 macOS 原生中性底面（`plain`）默认零断层、「暖纸 `xuan`」为首推护眼暖色选项；以圆润端帽波形（`.round`）、柔和时段微标与轻盈专才派发行营造书桌暖意（严拒卡通卖萌，绝不把模型色改为红/橙/黄以护 `L1` 门禁）；精密仪器风格收口至 `⌥⌘P` 诊断窗 | — | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 |
| 色彩语义与 1,600 组门禁 | 青瓷/靛蓝/紫藤/海青（模型前景色 + 深色沉稳实心按钮填充）、墨（你与中性气泡）、朱砂（专锁采集与高风险，Liquid Glass 上采用内嵌采集点/通道胶囊不叠硬边框）、琥珀（待确认/低把握核验）、4 枚锁定图表色；`node tools/tokens.mjs` 全量校验通过后单向导出 | `L1` | [design-system.md](../style/design-system.md) | 已定版 |
| 3 档表面 × 4 档模型强调色 | `plain` 原生（默认，深色原生炭灰）/ `xuan` 宣纸 / `lab` 实验台 × `celadon` 青瓷（默认）/ `indigo` 靛蓝 / `wisteria` 紫藤 / `cerulean` 海青；系统标准控件交给 macOS 原生强调色（取消私有键探测），模型色仅作用于模型语义元素防与朱砂冲突 | `L1` | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 |
| 标志图形、菜单栏三档态与圆润双轨波形 | 沉淀两套 Logo 与菜单栏三档图标方向（**现阶段优先方案 A「现代弧罩微光 × 双轨声息」**，**备选留档方案 B「斜落光锥 × 桌沿刻度」**）；菜单栏单色态直觉映射待命/轻量唤醒/持续倾听 + `L1` 朱砂点；双轨时间轴波形柔化为圆润短柱（`.round`），重叠铺 `overlap` | `L1` `L5` | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 方案已定 · 实机矢量落地待实施 |
| 中性文案、双语与合规句式 | 中性简洁措辞，无口语寒暄与语气词；无感叹号/卖萌/道歉；技术词仅作可隐藏小字旁注；聚焦 `zh-Hans` + `en` 双语（繁中留待社区扩展）；必留合规句式完整不拆拼 | `I1` | [copy-i18n.md](../style/copy-i18n.md) | 已定版 |
| 轻量随包字体与系统正文切换 | 仅随包轻量代码块字体 JetBrains Mono（SIL OFL）；回答正文走 macOS 原生无衬线/衬线（及本机已装字体）切换，不捆绑大体积中文字体包 | — | [design-system.md](../style/design-system.md) · [ui-spec.md](../platforms/macos/style/ui-spec.md) | 已定版 · OFL 展示 **[待实测]** |

---

## 3. 桌面原生表面、单一 SwiftUI 渲染边界与均衡 8 页设置

| 核对项 | 核对要点 | 关联不变式 | 权威规范 | 状态 |
|---|---|---|---|---|
| 原生桌面表面与单一 SwiftUI 渲染边界 | 全量可见 UI 与主题由单一 SwiftUI 视图层渲染（AppKit 仅封于非抢焦 HUD / 屏幕圈注薄 `NSPanel` 壳与系统服务 API；主窗多行输入区原生 SwiftUI 优先，仅实测 IME/粘贴缺陷时单点退守 `NSTextView`）；包含**菜单栏常驻在场态（`MenuBarExtra`：三档在场、采集信号、最近提醒、一键静音/切档）**、**按需浮现的极简非抢焦 HUD 胶囊**（持续倾听/开口回应/提醒/热键唤出时轻盈浮出，可停靠或收起，无输入框/切模/内存提醒/脱敏）、单层原生 Toolbar 极简双栏主窗、独立 SwiftUI 浮动隐私脱敏窗（次级延伸工具，`.windowLevel(.floating)` 默认置顶可切换）、`⌥⌘P` 活动监视器风格独立诊断窗、`⌘,` 均衡 8 页设置窗与原生 Sheet/原帧灯箱 | `L1` `I8` | [ui-spec.md](../platforms/macos/style/ui-spec.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 · 全屏空间置顶 / IME **[待实测]** |
| 极简防冲突快捷键（Keymap） | 全局仅「显隐状态与捕获 HUD」配默认键 `⇧⌘L`（可改），通用「按住说话」、附现场捕获/短时音频回录等其余全局动作按需配置；窗内走 macOS 标准键（`⌘N` / 主窗 `⌘K` / `⌥⌘P` / `⌘,` / `⌘V`） | `L1` `I5` | [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 |
| 「今日伴随流」+ 独立专题对话与轻量操作 | 侧栏固定置顶按日期延续的**「今日伴随流」**（承接全天候监听、提醒与 HUD 提问）+ 下方**独立专题对话** + 零落盘临时对话；统一底栏平滑切入/退出实时；`对话 \| 流图` 双视图；**深度思考开关（`MiniCPM5` `<think>` 折叠）**、编辑重问、重新生成（菜单内可换用其他模型）、引用追问、结果另存为；主工具栏不常驻模型切换控件，**但触发专才派发时回答上方默认呈现一条极轻的单行折叠派发行** | `I4` `I12` | [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 |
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
| 内存驻留与供电/在场档位联动 | 插电且处于「持续倾听」全天候在场态时常驻不强制 30 分钟卸载；非持续常驻空闲态默认 30 分钟自动释放统一内存（可调 15/30/60 分钟或从不）；离电或发热时按分层退让平滑降档至「轻量唤醒 / 静默待命」 | — | [information-architecture.md](information-architecture.md) · [live-session.md](live-session.md) | 已定版 |
| 托管下载为主与开发者导入 | 托管下载为主路径，支持暂停/继续、断点续传、未下完文件显示与清理、两次校验失败才删除；本地目录导入仅在开发者模式开放；外部模型导入**默认复制到自有托管目录**（跨卷校验空间、同 APFS 卷直接 `clonefile` 写时复制而不因逻辑体积误拦剩余空间，保障 LES 稳定直读，删除仅删自有副本）；空间不足可选原地只读关联（仅取消关联不删原件）；文件态与内存态分离 | `I9` | [information-architecture.md](information-architecture.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 |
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
| 用户主动开启的系统音频共听 | 零默认/静默/写盘式后台偷录；仅实时内主动开启，支持单应用或排除 Sidelamp 自身的全系统输出；首次给知情同意提示；与麦解耦 | `L1` `L2` | [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 已定版 · Process Taps **[待实测]** |
| 短时纯内存音频回录（类 Instant Replay） | 默认彻底关闭，须用户显式开启；允许独立勾选来源（**默认仅勾选指定应用/系统音，麦克风须单独勾选**），纯 RAM 环形缓冲 **15 / 30 / 60 秒（默认 30 秒）**、零默认落盘、待命期持续亮 `L1` 信号；进入非 `已结束` 实时会话自动挂起移交采集权；仅主动触发才截出送模，锁屏/来电/退出即清 | `L1` `L2` `I5` `I8` | [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 可选能力 · **[待实测]** |
| 三路音频留存、自适应回放与离线转写 | 麦声 / 模型声 / 系统共听声三开关默认全开（临时对话物理旁路 `I5`）；多段互不覆盖、按实存音轨降级呈现；支持实时字幕或事后离线 `SpeechAnalyzer` 转写 | `I1` `I5` `I9` | [live-session.md](live-session.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 · `SpeechAnalyzer` **[待实测]** |
| 三档在场态、开口尺度与背景留存边界 | 收敛为**三档在场态（静默待命 / 轻量唤醒 / 持续倾听）+ 任意状态通用的「按住说话」手势**；持续倾听默认「克制观察者」（可选极客「积极搭话」档）、背景音频流默认纯内存不落盘仅沉淀有效互动与提醒（附内存短时捞回 + 默认关闭的可选极客开关「24 小时纯文本回顾」，不含原声到期焚毁）；持续倾听全量进 KV + 分块时序摘要延伸长上下文（`[待定 / 待实测]`） | `L1` `I5` | [live-session.md](live-session.md) · [privacy-and-compliance.md](privacy-and-compliance.md) | 规则已定 · 轻量唤醒与分块摘要 **[待定 / 待实测]** |
| 桌前感知与离开桌前 | 摄像头桌前感知默认关、任意档位可开，开启即亮 `L1` 并标 `摄像头`；「持续倾听」档画面低频进 Omni、其余档只做本机检测；画面纯内存，仅随有效互动或显式要求归档关键帧；「离开桌前」软状态只停开口、回到桌前自动恢复，不属 `L2` 硬刹车 | `L1` `L2` `I5` | [live-session.md](live-session.md#3-桌前感知与离开桌前可选摄像头) · [privacy-and-compliance.md](privacy-and-compliance.md) | 规则已定 · 防抖与检测 **[待实测]** · 长时采样 **[待定 / 随引擎滑窗能力演进]** |
| 对话活跃窗口、关注说明与话轮反馈 | 活跃窗口内显示「对话中」且追问无需点名；积极搭话依据场景人设的自然语言关注说明主动开口（默认模板：久坐与疲惫、手势与实物；口头追加须确认）；预期回应时显示「正在想…」；自动打断后短时提供「接着说」，截断回应定稿标「已打断」 | `I13` `L5` | [live-session.md](live-session.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 规则已定 · 窗口与超时时长 **[待实测]** |
| 分层中断退让与热/电降载 | 持续倾听不设静音自动暂停；区分**安全硬刹车**（`L3` 拔耳机转外放、锁屏回来、主动通话暂停，必人工恢复）与**工况平滑降档**（来电/会议软件自动退让静音；离电或发热平滑降档至「轻量唤醒 / 静默待命」，插电降温后轻提示一键回升）；视觉另保持四档热保护降载 | `L1` `L2` `L3` `L5` | [live-session.md](live-session.md) | 已定版 · 阈值与会议检测 **[待实测]** |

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
| 旁路抽取与卡片先行 | 主实时模型只负责对话；提醒、偏好与伴随流条目在话轮边界由文字专才从用户侧转写异步抽取，以卡片为准（口头确认与点击等效）；到点与回桌卡片先行、Omni 语音为增强，离开桌前或锁屏走系统通知；宿主注入不下达“静默只调工具”指令；抽取不可用时如实说明未记下 | `I13` `I5` `I11` | [memory-agent-routing.md](memory-agent-routing.md#03-结构化动作的承载旁路异步抽取与卡片先行) | 契约已定 · 专才驻留方式 **[待定 / 随 LES 与引擎能力演进]** |
| 混合双轨时间感知提醒与下一代 Omni 四项高阶目标 | 短时一次性语境提醒留本机调度、到点卡片先行 + Omni 携上下文自然开口（不污染系统列表）；长期/周期必达提醒持久化本机并**默认同步 Apple Reminders（EventKit）**兜底离座；牵引下一代 Time-Aware Omni 落地 4 项高阶目标（对话式延后/销项与礼貌时机 / 隐式承诺捕捉 / 离座回桌衔接 / 时间锚点回溯与节律感知）；严守 `I5`/`I8`/`I9` | `I5` `I8` `I9` | [memory-agent-routing.md](memory-agent-routing.md) · [system-integration.md](../platforms/macos/features/system-integration.md) | 架构已定 · 高阶时间感知 **[待定 / 随模型能力演进]** · EventKit **[待实测]** |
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
| 极简主窗弱提示与活动监视器诊断窗分工 | 主窗采用极简双栏（无右侧检查器边栏）且默认 0 跳动数字，顶栏「诊断与性能」按钮以指针仪表图标常驻表达负载（无数字），可按需开启极简静态「上下文占用小圆环（悬停展示如 `12K/128K(10%)`）」；精简 HUD 不展示内存或性能数字；深度 RAM/UMA、分进程占用、多阶段耗时瀑布、KV/热档时序与脱敏诊断包（具体清单 `[待定]`）统一收口至 `⌥⌘P` 独立诊断与性能窗；设置内三档运行方式与折叠高级参数 | `I4` | [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md) | 已定版 · 诊断包清单 **[待定 / 随引擎遥测能力演进]** |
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

## 10. 核心安全不变式速查表（`I1–I13` & `L1–L5`）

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
| `I12` | 单一伴侣心智下触发专才派发时回答上方默认呈现轻盈单行折叠轨迹，且随时可手动切换；跨模型切模保草稿/活跃提醒与上下文连续、缺模诚实降级（具体路由与切换策略随 LES 演进） | [state-and-invariants.md](state-and-invariants.md) |
| `I13` | 只有用户本人的话轮能产生提醒、偏好、回溯依据与用户侧完成状态；模型输出与系统音绝不产生，归属不确定只出待确认卡；以实际记录为准 | [state-and-invariants.md](state-and-invariants.md) |
| `L1` | 仅当四通道（麦/镜头/屏幕/系统音，含持续倾听、按住说话与桌前感知）真实采集或显式开启的短时音频回录待命（且无未结束实时会话）时才亮朱砂并明示通道组合 | [live-session.md](live-session.md) |
| `L2` | 隐私安全硬刹车（拔耳机转外放、锁屏回来、主动通话暂停）后必经人工点击恢复；全天候工况变化（会议冲突、离电/过热）走自动退让或平滑降档，插电降温后仅作轻提示一键回升 | [live-session.md](live-session.md) |
| `L3` | 音频输出从耳机/AirPods 等私密设备变为外放时必先暂停等待确认；反向不暂停 | [live-session.md](live-session.md) |
| `L4` | 任一对话实时会话处于非 `已结束`（含 `暂停`）态时禁止未经同意粗暴抢占或掐断对话与丢弃上下文；跨会话切模需展示横幅 #9 并经确认结束与 `I4` 排空（具体专才转交形态随 LES 与引擎能力演进） | [live-session.md](live-session.md) |
| `L5` | 中断、暂停、重连或意外退出均保留已生成转写与按三路开关实存音频，并插入空白时长标记 | [live-session.md](live-session.md) |

---

## 11. 开放演进项与真机待测集中台账

以下两类条目在需求核对时应刻意保持开放或留待真机实测，避免在纸面上过早锁死：

### 待确认规划（`[待确认规划 / 待团队讨论]`）
1. **本地语义与视觉检索（RAG / Embedding）**（是否引入 `MiniCPM-Embedding` / `MiniCPM-Reranker` / `VisRAG` 作后台长会话多附件召回或相册/文件夹语义定位；绝不做重型知识库管理台，前置锁死 `I5`/`I9`/`I10` 缓存底线）— [memory-agent-routing.md](memory-agent-routing.md#13-本地语义与视觉检索方向待确认规划--待团队讨论)
2. **诊断窗决策事件时间轴的定位与流式显示方式**（是否把开口判定、视觉触发、宿主注入事件、旁路抽取结果与打断兜底合流为一条时间轴，以及它面向开发者还是社区用户、导出是否含正文；仅锁定导出不含对话正文的现有底线）— [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md)

### 开放演进项与待引擎支持项（`[待定 / ...]`、`[待引擎支持后开放]`、`[待引擎特征提取就绪 / 待实测]` 与 `[待定 / 待实测]`）
1. **意图路由、专家切换与实时转交具体策略**（自动路由触发、单槽切换 vs LES 极速换入/局部共驻、实时中转交形态；锁死透明、手动可控与 `L4`/`I4` 底线）— [memory-agent-routing.md](memory-agent-routing.md#3-意图路由专家切换与纯黑盒调度契约i12--待定--随-les-与引擎能力演进)
2. **脱敏引擎诊断包完整导出字段清单**（主窗微提示已收敛为默认 0 跳动数字 + 顶栏负载仪表 + 可选上下文小圆环；诊断包内部打包文件与遥测字段随引擎演进）— [information-architecture.md](information-architecture.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md)
3. **桌面个人事务 / Agent 执行细则**（具体工具列表、授权粒度、循环步数/预算与附现场默认捕获组合）— [memory-agent-routing.md](memory-agent-routing.md#2-可演进的桌面现场与个人技能池能力指引--待定--随模型能力演进)
4. **会话内长上下文召回机制**（原文检索工具、分段摘要或其他端侧友好策略）— [memory-agent-routing.md](memory-agent-routing.md#12-会话内记忆召回in-conversation-recall)
5. **按需联网搜索具体交互与检索引擎集成**（仅锁五条高层防线）— [memory-agent-routing.md](memory-agent-routing.md#23-按需联网搜索的最小高层契约待定--随模型能力演进)
6. **持续倾听分块时序摘要、轻量本地唤醒门控与下一代 Time-Aware Omni 四项高阶时间感知**（三档在场态与混合双轨提醒架构已定；极低功耗本地唤醒门控实现、多小时分块时序摘要具体粒度与下一代 Time-Aware Omni 的礼貌时机/隐式承诺/回桌衔接/时间锚点回溯随模型与实测演进）— [live-session.md](live-session.md) · [memory-agent-routing.md](memory-agent-routing.md)
7. **`MiniCPM-SALA` 超长低 KV 专才推理支持（`[待引擎支持后开放]`）** — [information-architecture.md](information-architecture.md) · [memory-agent-routing.md](memory-agent-routing.md)
8. **任意原始录音端侧即时特征提取克隆（`[待引擎特征提取就绪 / 待实测]`）** — [live-session.md](live-session.md)
9. **全双工引擎输出用户侧转写（`[待引擎支持后开放]`）与持续倾听长时低频视觉滑窗（`[待定 / 随引擎滑窗能力演进]`）** — [live-session.md](live-session.md#对底层实时引擎的纯黑盒期望)
10. **本机说话人 / 面容识别（`[待实测]`）**（达标前仅作 `I13` 归属的辅助线索，不作唯一依据；需以真实书桌远场、短句与外放干扰录音评估误识率）— [state-and-invariants.md](state-and-invariants.md)

### 关键真机待测项（`[待实测]`）
1. **公证非沙盒 DMG 接入 iCloud CloudKit 全闭环**（含 `Contents/embedded.provisionprofile`、加密同步、多机合并与删云）— [system-integration.md](../platforms/macos/features/system-integration.md#4-developer-id-公证独立分发-dmg-与-icloud-cloudkit)
2. **Core Audio Process Taps 主动系统音频共听与显式开启的短时纯内存音频回录**（单应用/排除自身全系统采集、RAM 环与 `VoiceProcessingIO` 切换衔接、功耗与控制中心双隐私灯表现）— [system-integration.md](../platforms/macos/features/system-integration.md#1-硬件媒体与设备传感归属-app-媒体宿主) · [live-session.md](live-session.md)
3. **iPhone Continuity Camera 切换、本地视频自适应抽帧预算、热/电四档降载阈值与离线 `SpeechAnalyzer` 转写** — [live-session.md](live-session.md) · [system-integration.md](../platforms/macos/features/system-integration.md)
4. **Apple 个人生态与图形脱敏实机权限及交互**（`AXUIElement` 安全输入跳过、`Vision` 人脸检测 + EXIF 剥离、`NSServices`/访达 Quick Actions、`NSMetadataQuery`、`PhotoKit`、`EventKit`、邮件草稿移交、`SMAppService` 开机自启、排除整机备份）— [system-integration.md](../platforms/macos/features/system-integration.md)
5. **macOS 界面表现实测项**（主窗多行输入区原生 SwiftUI 中文 IME 组合态与富粘贴实测［必要时单点退守 `NSTextView` 桥接］、状态与捕获 HUD 全屏空间置顶、VoiceOver 与全双工声学叠音、随包 JetBrains Mono OFL 展示）— [ui-spec.md](../platforms/macos/style/ui-spec.md) · [desktop-surfaces.md](../platforms/macos/features/desktop-surfaces.md)
