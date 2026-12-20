# 竞品调研：Apple 健康 / Apple 健身 / Garmin Connect / Intervals.icu / Riduck

> 调研日期：2026-12-20 · 用途：为 [路线图 v0.8](ROADMAP.md) 提供依据  
> 方法：官方文档、新闻稿、学术验证、开发者/用户论坛、App Store 评论与社区反馈的桌面研究。没有逐屏实机测试全部竞品；评分与判断是产品研究，不是实验室测量。

## 0. 六个结论

1. **Apple 健康已不是单纯的数据仓库。** iOS 27.3（2026-12-14）加入 Apple Intelligence 驱动的 Insights、Longevity、Health Age；Apple Watch 还有睡眠分数、训练负荷、准备指数（Readiness）。
2. **Apple 的准备指数硬件门槛高。** 官方支持页把 Readiness 限定在 Apple Watch Series 12 / Ultra 4；老手表用户无法获得。Apple 没有公开权重。
3. **Garmin 是最全面的身体/训练系统，但信息架构过载。** 训练准备度、Body Battery、HRV Status、Sleep Score、Training Status、恢复时间等齐全；UI 被用户和设计评论批评为卡片大、信息多、缺乏层级。Connect+ 付费档引发反感。
4. **Intervals.icu 是专业分析工作台。** 深层自定义字段/活动流、功率曲线、自动区间、解耦、训练日历、Open API、MCP Connector、免费或 $4/月；但 UI 难、学习曲线陡、移动端弱，iPhone 仍是 Web App。
5. **Riduck 是最会讲“骑行故事”的垂直教练。** 大数据 FTP/VO₂max、竞赛排名、周总结、强弱项、动物训练类型、代谢、赛道模拟；但依赖功率计 + 1 秒记录 + Strava，仅骑行，模型不透明。
6. **Inra 的机会不是再加一个分数，而是“可信的个人解释层”。** 来源、样本、置信度、缺失、原因、下一步，五家都没有一家完整解决。

## 1. 定位对照

| 产品 | 定位 | 最强项 | 最大弱项 | 对 Inra 的启示 |
| --- | --- | --- | --- | --- |
| **Apple 健康** | 个人健康数据中心 + 新 AI 洞察层 | 数据广度、隐私、原生体验、HealthKit | 硬件门槛、浅层分析、可定制有限、授权变复杂 | 学隐私/通俗/整理；做它不做的跨来源与训练深度 |
| **Apple 健身** | 运动习惯与活动记录 | 三环、奖章、摘要可定制、Watch 集成、Fitness+ | 缺训练分析深度；恢复/训练洞察主要在 Health | 学习惯闭环；Inra 补“之后怎么恢复/怎么练” |
| **Garmin Connect** | 完整身体/训练生态 | 训练模型、长期基线、传感器、Connect IQ | 过载、黑箱、图表联动弱、硬件依赖、订阅争议 | 学模型与基线；避免卡片墙；用 Personal API 聚合 |
| **Intervals.icu** | 耐力训练分析工作台 | 自定义、功率/区间分析、API/集成、社区、价格 | UI/UX、学习成本、移动弱、数据依赖上游 | 学分析能力；但做移动优先、引导式洞察 |
| **Riduck** | 功率骑行表现教练 | 周总结、强弱项、排名、动物隐喻、模拟 | 窄、功率门槛、Strava 依赖、黑箱、可定制低 | 学“每周故事”和可记忆表达；保持广度与透明 |

## 2. 关键事实

### 2.1 Apple 健康

- **改版**：Insights 每天综合心脏、睡眠、准备度、健身、生命体征、经期；Longevity 做长期分析，Health Age 使用 VO₂max、静息心率、睡眠、HRV 等，需 Apple Watch。([Apple 新闻稿](https://www.apple.com/in/newsroom/2026/12/the-redesigned-apple-health-app-is-now-available/)、[Apple 英国新闻稿](https://www.apple.com/uk/newsroom/2026/11/redesigned-health-app-expands-language-support/))
- **睡眠分数**：0–100；睡眠时长 50 分、就寝时间规律性（近 13 晚）30 分、中断次数 20 分。([Apple 支持](https://support.apple.com/zh-mo/108906))
- **训练负荷**：最近 7 天的训练强度/时长与之前 28 天比较；每次训练的用力程度为 1–10 分评级。([Apple 支持](https://support.apple.com/en-mo/guide/watch/apde4c07a6cf/27/watchos))
- **准备指数**：0–10，输入为近期活动、训练负荷、生命体征、睡眠；按日更新。官方支持页只列 Series 12 / Ultra 4；[Notebookcheck](https://www.notebookcheck.net/Older-Apple-Watch-models-miss-out-on-Apple-s-biggest-new-health-feature.1396039.0.html) 报道旧款不支持。([Apple 支持](https://support.apple.com/zh-mo/guide/watch/flx4gnzby346/27/watchos/27))
- **数据管理**：可设数据来源优先级；可导出全部健康数据为 XML；iCloud 健康记录端到端加密。([数据管理](https://support.apple.com/zh-hk/108779)、[隐私](https://support.apple.com/zh-mo/111755))
- **iOS 27 HealthKit 授权**：用户可选择“过去 30 天 + 未来”或“全部历史 + 未来”；这会影响长期基线与趋势。([Apple Developer](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.healthkit.research))
- **Apple Watch 骑行**：可连接蓝牙功率/速度/踏频传感器，显示功率区间与 FTP 估算。([Apple 支持](https://support.apple.com/zh-tw/guide/watch/apd4cbc876c7/11.0))
- **Apple 健身**：摘要可添加/编辑/移动指标；奖章、趋势、活动三环；Fitness+ 2026 年加入 Gym Strength 四周渐进力量计划，订阅约 $9.99/月或 $79.99/年。([Apple 支持](https://support.apple.com/ro-md/guide/iphone/iph4c34a8a95/26)、[Athletech News](https://athletechnews.com/apple-gym-strength-personalized-strength-training-plans/))

### 2.2 Garmin Connect

- 首页自定义 In Focus/At a Glance；Training Readiness 0–100；Body Battery、Sleep Score（Firstbeat）、HRV Status、Training Status、恢复时间、Performance Condition、VO₂max、Race Predictor。([官方博客](https://www.garmin.com/en-SG/blog/fitness/how-to-use-garmin-connect-to-track-your-health-and-wellness/)、[Training Readiness](https://www.garmin.com/zh-CN/garmin-technology/running-science/physiological-measurements/training-readiness/)、[Sleep Score](https://www.garmin.com/en-US/blog/fitness/how-garmin-watches-track-your-sleep-calculate-sleep-score/)、[Body Battery](https://www.garmin.com/en-XD/garmin-technology/health-science/body-battery/))
- HRV Status 需要夜间佩戴，通常约 3 周建立基线。([Garmin 博客](https://www.garmin.com/en-MY/blog/healthnews/10-garmin-smartwatch-features-that-work-better-if-you-wear-your-smartwatch-to-sleep/))
- **Connect+**：2025 年推出，$6.99/月或 $69.99/年，30 天试用；Active Intelligence（AI 洞察）、Performance Dashboard。免费 Connect 核心功能仍在。用户对“硬件已贵还要订阅”反感；AI 被批评常是重复已有数据。([Garmin 新闻稿](https://www.garmin.com/en-US/newsroom/press-release/wearables-health/%65levate-your-health-and-fitness-goals-with-garmin-connect/)、[TechRadar](https://www.techradar.com/health-fitness/ill-switch-to-another-brand-i-polled-over-1-000-garmin-users-to-see-what-they-thought-of-garmins-connect-premium-tier-one-year-after-its-launch))
- **Garmin Personal API**：2026-10-21 起个人用户可在 Connect 生成 API key 访问自己的数据。可读取活动、睡眠、HRV 等并下载原始活动文件（字段随账户/地区而变）。([官方 FAQ](https://developer.garmin.com/gc-developer-program/personal/personal-faq/))
- **UI 批评**：用户称 2024 改版“大卡片、空白多、最近活动难找”；设计评论指出缺乏视觉层级、指标没有解释；第三方批评图表孤立、缩放/联动弱。([Garmin 论坛](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-mobile-andriod/442094/excellent-hw-but-terrible-sw/2054118)、[IxD@Pratt](https://ixd.prattsi.org/2026/09/design-critique-garmin-connect/)、[Gneta](https://www.gneta.app/blog/garmin-connect-charts-visualization))

### 2.3 Intervals.icu

- 官网称 220,000+ 活跃运动员、300M+ 活动、2018 年成立。核心：Fitness/Fatigue/Form、自动区间检测、训练日历、Workout Builder、功率曲线、HR 分析、多运动 zones、自定义图表；1200+ 集成（含 Garmin、Strava、Wahoo、Zwift、iGPSPORT）。
- 价格：**Free $0**；**Supporter $4/月**（MCP Connector、年度计划、完整 Strava 历史、自定义摘要、完全自定义 zones、CSV streams、Submaximal fatigue testing 等）。
- 已上线 Android 原生 App；iPhone/iPad 仍是 Safari Web App / 加到主屏幕，App Store 版本 coming soon。
- 活动时间线：**148 个可绘字段、70+ 活动流、70+ 每区间指标**，支持自定义字段、自定义 stream、自动区间检测、功率/心率异常点校正。功率页：42 天功率曲线、滚动曲线、室内/室外/不同功率计/赛季对比、W/kg、区间、直方图、best efforts。([官网](https://www.intervals.icu/)、[活动时间线](https://www.intervals.icu/features/activity-timeline/)、[功率分析](https://www.intervals.icu/features/power-charts/))
- **UI 批评**：论坛高赞“默认界面让新用户完全不知道发生了什么；同一功能多个配置入口；连长期用户也会忘记哪个菜单”；开发者承认 UX 太复杂并已开始招人改善；移动端有刘海遮挡/操作难反馈。([论坛](https://forum.intervals.icu/t/its-time-to-fix-the-ui/101779)、[活动页 UI 讨论](https://forum.intervals.icu/t/activity-page-ui-rework/131127))

### 2.4 Riduck

- 定位：最简单的功率骑行表现教练。官方要求：功率计/智能骑行台、可 1 秒采样的码表、心率带，且更适合每周 >100 km、参加竞技的公路骑手；不记录功率/心率或不用 Strava 的人不适合。([Before Sign-Up](https://riduck.gitbook.io/riduck-guide/english/start/sign-and-sync/before-signup))
- **My Status**：基于约 600,000 自行车手数据库的 Race Rankings/Solo Rankings；VO₂max 估算；FTP/TTE 估算与 12 周历史、7 区/5 区；Max HR。([My Status](https://riduck.gitbook.io/riduck-guide/english/browse/dashboard/status))
- **Training Trend**：过去 12 周周训练量；PMC；周均 RP、里程、wTSS；点击每周查看详情；PMC 最多 6 周；周训练量指南。([Training Trend](https://riduck.gitbook.io/riduck-guide/english/browse/dashboard/training-trend))
- **Training Analysis / 动物训练类型**：累计周区间时间；动物角色（Turtle 恢复、Cow 基础、Camel FATMAX、Wolf VO₂max、Leopard HIIT、Tiger Tabata、Lion 冲刺、Elephant 极化等）帮助记忆训练目标。([Animals](https://riduck.gitbook.io/riduck-guide/english/use/riduck-with-animals))
- **Metabolism**：估算脂肪/碳水利用、FATMAX、可持续时长与 TSS。([Metabolism](https://riduck.gitbook.io/riduck-guide/english/browse/metabolism))
- **LAB**：赛道/路段模拟器，可按功率估速度/时间或按速度估功率；估算 PR。([LAB](https://riduck.gitbook.io/riduck-guide/english/browse/lab))
- **准确度限制**：模型使用大数据/ML；FTP 与其他平台不同，官方建议重测或手动调整；VO₂max、排名、FATMAX 均为估算。([FTP 差异](https://riduck.gitbook.io/riduck-guide/english/troubleshooting/using-riduck/diffrent-ftp))
- **用户反馈**：只支持每秒记录（此前）、对功率计高度依赖、纯心率估算功率偏高、Strava 同步/账号/数据断点问题（小红书/App Store 评论；仅作为社区反馈，不是独立验证）。([反馈 1](https://www.xiaohongshu.com/discovery/item/66755514000000001d01801e)、[反馈 2](https://www.xiaohongshu.com/discovery/item/66e10e1c00000000260305d4)、[App Store 评论](https://apps.apple.com/kr/app/riduck/id6468761440?l=en-GB&see-all=reviews&platform=iphone))
- App Store 标为 Free；未查到清晰完整公开订阅价。数据导出/API 未见公开说明。

## 3. 数据准确度

**核心：把“测量、估算、复合评分”分开。**

| 层级 | 例子 | 证据/现实 |
| --- | --- | --- |
| 直接测量 | 胸带心率、功率计功率、体重、步数 | 也有传感器误差；腕式光学在间歇/高动作时更差；胸带/功率计是更好的参考 |
| 模型估算 | 热量、睡眠分期、VO₂max、eFTP、TSS、HRV 基线 | 依赖算法、个人输入、佩戴、数据质量；不是生理事实 |
| 复合评分 | 恢复、准备度、Body Battery、疲劳、Health Age | 产品体验层；多数不公开权重与验证 |

- Apple Watch 的 living systematic review：心率总体一致性较好，但准确性受强度、动作、贴合度影响；部分指标验证不足。([npj Digital Medicine](https://www.nature.com/articles/s41746-025-02238-1))
- FIU 2026（58 人、卧式自行车、COSMED K5 对照）：智能手表运动热量典型误差约 **15–25%**；Apple 相对最准；Garmin/Samsung 高估最多；体脂越高误差越大。([EurekAlert](https://www.eurekalert.org/news-releases/1142343))
- 六款腕上睡眠设备对照 PSG（2025）：Garmin Vivosmart 4 在 Wake/Deep Sleep 等指标上误差明显；型号/代际差异大。([Sleep Advances](https://academic.oup.com/sleepadvances/article/6/2/zpaf021/8090472))
- 复合评分综述（2025）：厂商普遍不公开准确公式，少有同行评议验证；Garmin Body Battery、Training Readiness 被点名；部分压力分数与主观感受不一致。([De Gruyter](https://www.degruyterbrill.com/document/doi/10.1515/teb-2025-0001/html))
- HRV 跨平台不可直接比较：Apple 的 SDNN 与 Garmin 偏 RMSSD 的夜间 HRV 定义/窗口不同。([综述](https://pcs.khmnu.edu.ua/index.php/pcs/article/view/543))

**对 Inra：** 每个数字至少显示来源、覆盖、样本量、基线状态、置信度/缺失；不把恢复/疲劳/电量当测量；热量只作趋势参考；睡眠分期不宣传精确分钟数。

## 4. 视觉、数据可读性与图表效率

### 4.1 快速评分（1–5，主观定位）

| 维度 | Apple 健康 | Apple 健身 | Garmin Connect | Intervals.icu | Riduck |
| --- | ---: | ---: | ---: | ---: | ---: |
| 数据广度 | 5 | 3 | 5 | 4 | 2 |
| 训练分析深度 | 2.5 | 3.5 | 5 | 5 | 4.5 |
| 恢复/准备度洞察 | 4 | 3 | 5 | 4.5 | 2.5 |
| 准确度透明度 | 3 | 3 | 3.5 | 3.5 | 2.5 |
| 视觉/审美 | 4.5 | 4.5 | 2.5 | 2 | 3.5 |
| 图表效率 | 3 | 2.5 | 3.5 | 5 | 3 |
| 新手可读性 | 4 | 4.5 | 2 | 1.5 | 3.5 |
| 数据自由/开放度 | 4 | 3 | 4 | 5 | 1.5 |

### 4.2 判断

- **Apple 健康**：层级清楚、语言通俗、原生可读性最好；新 Insights 补上“发生了什么”。弱点：可定制分析有限，解释停在摘要，缺深训练分析。
- **Apple 健身**：三环/奖章/摘要完成度、习惯设计最好；数据深度浅，恢复和训练洞察主要在 Health，而非 Fitness。
- **Garmin Connect**：专业覆盖广，但页面像数字墙；信息多、层级弱、缺解释；图表孤立、缺叠加/联动；改版后“大卡片、空区域”被用户批评。
- **Intervals.icu**：分析自由度最高、可叠加、自定义、自动区间；但默认界面对新手不友好、多个相似菜单、手机端弱。它证明“专业深度可以赢”，也证明“只有专业深度不够”。
- **Riduck**：把训练类型变成动物、把周总结做成故事，可记忆；但领域窄，可视化/可定制有限，动物隐喻不能代替准确解释。

### 4.3 高效图表的 7 个标准

1. **一图一问**：每张图回答一个明确问题。
2. **语境**：基线、目标、上一周期、最小有意义变化同时可见。
3. **交互**：拖动游标看日期/数值/差值；范围切换；必要时按事件标注。
4. **对照**：可比较上一周期或另一组；不孤立看一根线。
5. **缺失与异常**：缺测不补点不连线；异常值可隐藏/标注，不偷偷修正。
6. **不误导**：y 轴截断有刻度说明；不默认双 y 轴；相关不包装成因果。
7. **递进**：一眼结论 → 看趋势 → 查原始证据。

**Inra 的机会：** 每个模块页一张主图 + 少量可交互对照，不要把 Intervals 的完整工作台搬到手机第一层。

## 5. 采集链路、数据自由与价格

| 产品 | 采集/输入 | 数据输出/开放 | 价格 |
| --- | --- | --- | --- |
| Apple 健康 | iPhone、Watch、HealthKit App、蓝牙设备、手动、临床记录 | XML export；HealthKit 授权；iCloud 端到端加密 | 随系统/硬件 |
| Apple 健身 | Watch、iPhone、GymKit、Fitness+ | 与 HealthKit 互通；训练分析 API 弱 | 随系统；Fitness+ $9.99/月或 $79.99/年 |
| Garmin Connect | Garmin 手表/码表/传感器 | 账户导出；2026-10 起 Personal API | 硬件 + 免费核心；Connect+ $6.99/月或 $69.99/年 |
| Intervals.icu | 1200+ 集成、设备/平台导入 | Open API、OAuth、Webhooks；Supporter MCP Connector | Free $0；Supporter $4/月 |
| Riduck | 官方指南主要是 Strava；需要功率/心率/1 秒采样 | 未见公开 API/导出 | App Store Free；官方订阅价不明 |

**关键变化：** Garmin Personal API 使 Inra 有机会合法聚合 Garmin 数据；HealthKit 的 30 天授权要求 Inra 明确检测授权范围。

## 6. 对 Inra 的策略含义

1. **比 Apple 深，比 Garmin 轻，比 Intervals 易读，比 Riduck 广。**
2. **先建信任层，再做骑行深度。** 分数不是事实；来源/样本/置信度/解释要成为全局组件。
3. **把“洞察”放在 AI 前面。** 规则洞察、解释卡、实验卡先能独立成立；AI 只做解释/起草，可关闭。
4. **骑行深度不能丢。** 用 iGPSPORT FIT 做功率曲线、区间时间、CTL/ATL/TSB、自动区间 v1、强弱项。
5. **跨来源是长期护城河。** Apple Health + iGPSPORT 现有；Garmin Personal API 是下一步；来源优先级/去重/备份必须透明。
6. **模块化 + 独立详情页是已有优势。** 保持，不退回 Garmin 卡片墙。
7. **补齐 QA：** Light/Dark、大字体、VoiceOver、缺数据/无权限，和指标公式一样是功能。

完整分期与任务见 [路线图 v0.8](ROADMAP.md)。

## 7. 主要来源

- Apple：[改版 Health](https://www.apple.com/in/newsroom/2026/12/the-redesigned-apple-health-app-is-now-available/)、[睡眠/睡眠分数](https://support.apple.com/zh-mo/108906)、[训练负荷](https://support.apple.com/en-mo/guide/watch/apde4c07a6cf/27/watchos)、[准备指数](https://support.apple.com/zh-mo/guide/watch/flx4gnzby346/27/watchos/27)、[数据管理](https://support.apple.com/zh-hk/108779)、[隐私](https://support.apple.com/zh-mo/111755)、[HealthKit entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.healthkit.research)、[骑行传感器](https://support.apple.com/zh-tw/guide/watch/apd4cbc876c7/11.0)
- Garmin：[Connect 指南](https://www.garmin.com/en-SG/blog/fitness/how-to-use-garmin-connect-to-track-your-health-and-wellness/)、[Training Readiness](https://www.garmin.com/zh-CN/garmin-technology/running-science/physiological-measurements/training-readiness/)、[Body Battery](https://www.garmin.com/en-XD/garmin-technology/health-science/body-battery/)、[Sleep Score](https://www.garmin.com/en-US/blog/fitness/how-garmin-watches-track-your-sleep-calculate-sleep-score/)、[HRV Status](https://www.garmin.com/en-MY/blog/healthnews/10-garmin-smartwatch-features-that-work-better-if-you-wear-your-smartwatch-to-sleep/)、[Connect+](https://www.garmin.com/en-US/newsroom/press-release/wearables-health/%65levate-your-health-and-fitness-goals-with-garmin-connect/)、[Personal API](https://developer.garmin.com/gc-developer-program/personal/personal-faq/)、[论坛 UI 批评](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-mobile-andriod/442094/excellent-hw-but-terrible-sw/2054118)
- Intervals.icu：[官网](https://www.intervals.icu/)、[活动时间线](https://www.intervals.icu/features/activity-timeline/)、[功率图](https://www.intervals.icu/features/power-charts/)、[UI 论坛](https://forum.intervals.icu/t/its-time-to-fix-the-ui/101779)、[活动页 UI](https://forum.intervals.icu/t/activity-page-ui-rework/131127)
- Riduck：[指南](https://riduck.gitbook.io/riduck-guide/english)、[Before Sign-Up](https://riduck.gitbook.io/riduck-guide/english/start/sign-and-sync/before-signup)、[My Status](https://riduck.gitbook.io/riduck-guide/english/browse/dashboard/status)、[Training Trend](https://riduck.gitbook.io/riduck-guide/english/browse/dashboard/training-trend)、[Metabolism](https://riduck.gitbook.io/riduck-guide/english/browse/metabolism)、[LAB](https://riduck.gitbook.io/riduck-guide/english/browse/lab)、[Animals](https://riduck.gitbook.io/riduck-guide/english/use/riduck-with-animals)、[FTP](https://riduck.gitbook.io/riduck-guide/english/troubleshooting/using-riduck/diffrent-ftp)
- 验证：[Apple Watch 准确性 review](https://www.nature.com/articles/s41746-025-02238-1)、[FIU 热量研究](https://www.eurekalert.org/news-releases/1142343)、[六款睡眠设备 PSG](https://academic.oup.com/sleepadvances/article/6/2/zpaf021/8090472)、[复合评分审查](https://www.degruyterbrill.com/document/doi/10.1515/teb-2025-0001/html)
- 用户/设计反馈：[IxD@Pratt Garmin 设计评论](https://ixd.prattsi.org/2026/09/design-critique-garmin-connect/)、[TechRadar Connect+ 用户调查](https://www.techradar.com/health-fitness/ill-switch-to-another-brand-i-polled-over-1-000-garmin-users-to-see-what-they-thought-of-garmins-connect-premium-tier-one-year-after-its-launch)、[Riduck 用户反馈](https://www.xiaohongshu.com/discovery/item/66755514000000001d01801e)

