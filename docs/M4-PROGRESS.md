# Inra M4 进度记录

> 状态：**已完成，通过验收（带非阻塞遗留）** · 开始于 2026-12-22（提前启动视觉与二级页面标准），2026-12-24 收口  
> 目标：视觉系统 v2 × 身体 / 运动页重构  
> 最终验收：[M4-RESULT.md](M4-RESULT.md)、[M4-DESIGN-TOKENS.md](M4-DESIGN-TOKENS.md) · 最终官方 CI `51520559462`  
> 当前已安装构建：`9058dd5` · `Inra-m4-final-official-signed.ipa`  
> 真机已完成：运动模块视觉合并上线（详情内联地图/透明挖空渐隐/固定定位点、折叠指标可选、预览指标按运动类型、浅色同色指标、电量去消耗柱），摘要身体电量与 HRV 等 curve 图统一为 Apple 短胶囊风格。

## 2026-12-24 M4 验收收口

- 新增 [M4-RESULT.md](M4-RESULT.md) 与 [M4-DESIGN-TOKENS.md](M4-DESIGN-TOKENS.md)：逐项核对 M4-1..M4-6，记录 DoD、before/after 截图路径、token / 组件清单、性能预算与 M4-5 预研结论；M4 按「通过（带非阻塞遗留）」关闭。
- 可访问性基础（commit `9058dd5`）：`Font.inraSystem` 用 `UIFontMetrics(.body)` 缩放固定字号并限制 1.25×；368 处 `.font(.system(size:…))` 统一替换（另有 2 处本来已是 `.body` 语义字体）。实际以 `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL` 启动真机，先以 1.45× 发现摘要标题截断，降到 1.25× 后摘要 / 运动列表可读（截图 `m4-accessibility-cap125-axxxl-summary.png`、`m4-accessibility-cap125-axxxl-activity.png`）；正常字号回归 `m4-accessibility-default-summary.png`。
- Reduce Motion：`InraGradientButtonStyle`、外观预设切换、体能窗口切换、评分背景、加载更多、骑行指标展开、摘要恢复默认 / 拖拽高亮等显式过渡接入 `accessibilityReduceMotion`；顶部动态辉光原本已静态化。Reduce Transparency：共享页头 / 读数浮层 / 外观按钮 / 体能与运动操作按钮 / 地图编辑器操作条 7 处 `ultraThinMaterial` 有 96%–97% 不透明卡片色降级（`InraPageScaffold` 两处、`ChartScrubReadout`、`SummaryAppearanceButton`、`CapacityView` 设置按钮、`TrainingView` 编辑胶囊与地图编辑条）。
- 性能记录：静态预算（顶部动态辉光 10 fps 且 Reduce Motion 停止；图表 Canvas 不在 TimelineView 逐帧重算；区间固定 90 桶、多指标约 54 窗口；时间条 O(区数)）；真机 6 秒 `developer dvt energy`（87 samples / 65 零 / 22 非零；非零中位数约 152.3、最大 342.4，含启动首次绘制，不作 FPS 基准）。未取得 Instruments FPS / 内存峰值，列为 M10 非阻塞遗留。
- 测试：可访问性分支 `51516419671`（1.45×）与 `51517272407`（9058dd5，1.25×）通过；合并 main 后官方 CI `51520559462` 构建 + M2/M3/M4 全过；下载签名并安装 `Inra-m4-final-official-signed.ipa`。

## 2026-12-23 运动模块合并 + 全站胶囊趋势

- 浅色字色按 Web 定稿：黄 `#B58A12`、黄绿 `#769B12`，紫/红/蓝保持原值，无描边。
- 全天电量详情去掉曲线下方的逐小时消耗柱；电量曲线与电量情况明细保留。
- 骑行详情：顶部内联 MapKit 地图可拖动/缩放，随内容上滚；底部对地图本身做透明挖空渐隐，露出完整 `InraAmbientBackground`（主色 + 顶部辉光 + 自定义图）；地图延伸到状态栏/导航栏下；定位点取骑行位置并单独持久化，不随地图视口中心移动；首屏只露 4 个核心指标，其余可展开；折叠的 1–4 项可在详情设置里选择。
- 运动预览：默认时长/平均心率/活动热量；距离、平均功率仅在骑行动感单车的可用指标中提供；按具体运动类型独立保存；Apple Health 的近期训练补读平均心率。
- 跨日：保留上一段睡眠，无步数显示 0，恢复电量跨日不回退；M2 snapshot 断言同步。
- Apple 短胶囊风格统一：摘要 `SummaryBodyBatteryDayChart`、`SummarySparkline`（HRV 等）、`TrendLineChart`、`TrendSleepChart`、`CapsuleTrendChart`、`TrainingLoadChart`、`RideZoneCapsuleChart`、`RideMultiSeriesCurveChart` 改为悬在数值高度的短胶囊，不画连接线；区间图柱身用纵向多区间渐变，低处蓝青、高处橙粉。
- 非曲线图（睡眠阶段时间轴、分类阶段/步数条、HR 功率散点）保持原样。
- 验证：测试 CI `51333315424` 通过，真机截图 `.downloads/ui-shots/capsule-style-summary.png`、`capsule-style-ride-zone2.png`；合并 main 后正式 CI `51334243673` 通过，官方签名包 `Inra-m4-motion-capsule-official-signed.ipa` 已安装。
- **宽度修整（2026-12-24，`56f5c7f`）**：首版 App 只缩短了胶囊高度，仍沿用旧柱宽，摘要 HRV 等小图看起来像粗圆块；Web 定稿和 `plugins/inra-fitness` 面板中是细长竖条。已同步收窄 `SummarySparkline`、`SummaryBodyBatteryDayChart`、`TrendLineChart`、`TrendSleepChart`、`CapsuleTrendChart`、`TrainingLoadChart`、`RideMultiSeriesCurveChart` 的宽度，真机截图 `.downloads/ui-shots/capsule-width-summary.png`。测试 CI `51342356587` 通过；main 的 `xcode-27` 流水线 `51486369330` 排队 15 分钟超时取消，未产出新的 main artifact，最终安装的是同 commit 的测试流水线签名包并复制为 `Inra-m4-motion-capsule-v1.1-signed.ipa`。
- **曲线图重做与图表样式选择（2026-12-24，`7afc0f7` + `8850739`）**：
  - 按新参考图与 `plugins/inra-fitness` 的测量/渲染规则，心率、功率区间图改为 90 个真实时间桶；每桶保留均值并计算 min/max 包络，胶囊上下端跟随数值范围，不再等长。
  - 心率轴下限 100、功率轴下限 -115；4 个时间刻度（0 / ⅓ / ⅔ / 1）；局部区间纵向渐变；拖动选中时白边 + 蓝色外环，其他胶囊 64% 不透明度。
  - 「外观 → 图表样式」新增 14 个独立选项（默认全部胶囊曲线）：身体电量、HRV、静息心率、睡眠、疲劳、体能、状态、日常训练负荷、训练负荷坡度、体能/疲劳叠加图、速度区间图、心率区间图、功率区间图、多指标曲线图。
  - 每个选项可选「胶囊曲线」或「普通曲线」，存 `UserDefaults` 键 `inra.chart_style.v1.<key>`，即刻更新所有出现该图的位置；普通区间曲线用该指标的平均色。
  - 验证：测试 CI `51489488291` 与 `51493013229` 通过；真机确认设置页、HRV 普通曲线及心率区间普通曲线切换，且其他图仍为胶囊；合并 main 后正式 CI `51494261495` 通过并安装 `Inra-m4-curve-style-official-signed.ipa`。截图 `.downloads/ui-shots/zone-band-heart-full.png`、`chart-style-options.png`、`chart-style-summary-hrv-line.png`、`chart-style-heartzone-line3.png`。
  - **交互收口（`79bed32`）**：`ChartStyleSettingRow` 的菜单 Picker 改成直接 Toggle，开 = 胶囊曲线、关 = 普通曲线；顶部新增 `ChartStyleLegendView`，并排示例展示同一组采样点：左开为短胶囊、右关为连续折线，并附文字说明。测试 CI `51495321962` 通过；真机验证 HRV 趋势开关点击即生效并已恢复默认；官方 CI `51496716577` 通过并安装 `Inra-m4-curve-style-toggle-official-signed.ipa`。截图 `.downloads/ui-shots/chart-style-toggle-page.png`、`chart-style-toggle-off.png`。
  - **曲线渐变、电量修复与甜区（`95e92ee`）**：
    - 普通曲线不再使用单色：`SummarySparkline`、`SummaryBodyBatteryDayChart`、`TrendLineChart`、`TrendSleepChart`、`CapsuleTrendChart`、`TrainingLoadChart`、`RideZoneCapsuleChart`、`RideMultiSeriesCurveChart` 全部改成与胶囊一致的纵向渐变 stop；心率使用 5 区蓝→青→黄绿→橙→粉，功率使用 8 区渐变。
    - 身体电量全天图胶囊长度乘 `2/3`（最大 18pt→12pt、最小 8pt→5.3pt），摘要/详情同组件一起生效。
    - `RecoveryAssessment` 新增 `bodyBatteryMidnightAnchor` / `bodyBatteryMidnightAnchorDay`，`InraAppModel` 通过 `BodyBatteryContinuityStore` 将最后可信值跨刷新/重启带到新一天 00:00；`RecoveryEngine.bodyBatteryTimeline` 在 `wakeTime < dayStart` 时改用 `BodyBatteryTimelineContinuation` 从锚点到当前值线性连续生成，不再把昨天 wake 钳到 00:00 重画昨天 morning=81 再硬接到 current=52。标签通过 `BodyBatteryDayChartLabels.duplicates` 去除同点/近点同值重复（修掉“8181”）。
    - 功率 `WorkoutZoneSettings` 新增可选 `ftp`，`IGPSPORTClient` 从 `member.ftp` 读取；`RidePowerZoneLayout` 在旧 6 边界的基础上把 Tempo 上界改为 87% FTP、插入 94% FTP 的 `区间S · 甜区`（共 8 区），其余 iGPSPORT 边界保持；自定义 6 边界自动拆分或直接输入 7 边界。`RideZonePalette` 新增 8 色顺序，`RideZoneChartCard` 使用“1/2/3/S/4/5/6/7”标签与 80pt 标题宽，Apple Health 写回同样使用含 S 的 8 区边界。
    - 自动化：`scripts/ci/test-m2-snapshot.swift` 新增 Sweet Spot 边界与 FTP 推导断言；`scripts/ci/test-m4-bodybattery.swift` 新增跨午夜连续样本无跳变和标签去重断言。测试 CI `51500202443` / `51501867498` 通过；官方 CI `51502370223` 通过并安装 `Inra-m4-gradient-battery-sweetspot-official-signed.ipa`。
    - 真机截图：`.downloads/ui-shots/gradient-battery-sweetspot-summary.png`（短胶囊）、`gradient-zone-chart-view.png`（心率普通曲线分区渐变色）、`sweet-spot-power-list.png`（区间S · 甜区 34:24 / 182–196W）、`gradient-summary-hrv-line-crop.png`（HRV 普通曲线纵向渐隐）。真机上测试用的 HRV 与心率开关已恢复默认胶囊。
  - **区间时间条改为成比例（`6681d99`）**：`RideZoneChartCard.zoneRow` 原来每个区间的 `Capsule` 固定 29pt，只是颜色图例。现在改用 `RideZoneDurationBar`：行内共用 92pt 完整底轨，填充宽度由新增纯函数 `RideZoneDurationBarLayout.fractions(for:)` 计算（`t_i / Σt_i`），没有最小长度；`data.zoneDurations` 不变，因此时间数字、颜色、区间 S 与边界都不改。说明文字补充“横条长度按该区间时长占全部区间时间的比例绘制”，VoiceOver 读出百分比。应用在共享的 `RideZoneChartCard`，所以速度、心率、功率三张区间图一起生效。M2 测试新增 1h:2h = 1:2、单区占满、全零不除零断言；测试 CI `51505019883`、官方 CI `51505756988` 均通过，官方包 `Inra-m4-zone-duration-bars-official-signed.ipa` 已安装。真机截图 `.downloads/ui-shots/zone-duration-bars-heart.png`、`zone-duration-bars-power.png`、`zone-duration-bars-speed.png`。

## 第一项：二级页面标准 v0.3 + 身体电量样板

按用户 2026-12-22 的明确要求，先把身体电量详情页作为新二级页面标准的第一页：

### 状态卡

- 删除下侧「晨间 … → 当前 …」「Inra 本机估算 · 置信度 · 晨间起点 · 今日步数」等小字；
- 删除右侧「晨间起点」第二数值；
- 更新时间上移到右上角，和「身体电量」标题同一水平线；
- 只保留标题、更新时间、当前数值 / 100、进度条；
- 估算公式与实验性说明收进默认折叠的「估算方式」。

### 全天电量图

- 删除标题下侧「实线：已有数据 · 虚线：…」；
- 删除底部「实线是…虚线是…」说明段；
- 所有图表的详细读数只在按住交互时显示，松手立即隐藏；
- 图表首次使用的交互教程本阶段暂不做，后续单独规划首次使用引导；
- 身体电量读数改为只显示：具体时间、数值、主要消耗方式；不显示日期、不显示「已观测」；
- 真机按住示例：`11:52  87 / 100  日常清醒`；训练时间窗内：`11:22  88 / 100  力量训练`；
  - 训练时间窗内显示训练名称，睡眠段显示「睡眠回充」，未来段显示「预测」；
- 图下方新增 24 小时消耗柱状图：低消耗短绿、中黄、高红，无数据时段不显示。

### 电量情况卡

- 「今日消耗」改名「电量情况」，删除「从晨间起点到当前估算」副标题；
- 从静态指标行改为事件行：
  - 睡眠：`10.2 小时  +40`
  - 力量训练：`10:51 · 38 分钟  −1`
  - 步行：`1,951 步  −4`
  - 日常清醒：`3.0 小时  −6`
- 事件耗电通过现有模型的消耗比例分摊，并用最大余数取整，保证负向合计等于「晨间 − 当前」。
- 柱状图与事件行是同一模型的去向拆分，不是新增传感器测量；口径记入 [SECONDARY-PAGES-DESIGN.md §9](SECONDARY-PAGES-DESIGN.md#9-新二级页面标准v03--2026-12-22)。

### 真机验证

- 截图：`.downloads/ui-shots/bodybattery-redesign-top.png`（状态卡 + 图 + 柱）、`bodybattery-redesign-ledger.png`（电量情况）、`bodybattery-readout-active.png`（按住时读数）、`bodybattery-readout-hidden.png`（松手后隐藏）、`bodybattery-readout-training.png`（训练窗内读数）；
- CI：run `50977111743`，构建 + M2 snapshot tests + M3 insight tests 通过；
- 数据：`94 → 83`，模型总消耗 `−11`；事件行 `−1 − 4 − 6 = −11`；睡眠回充 `+40`。

## 第二批：HRV / 静息心率 / 睡眠 / 恢复程度主卡迁移

提交 `ed1e261`，已安装并真机验证：

- HRV / 静息心率 / 睡眠详情共用模板：
  - 主卡改为 `Label + 更新于 HH:mm（右上）`，保留主数值、状态、与基线的关系句；
  - 删除主卡里的 InraTrustStrip 小字；
  - 趋势卡删除「7 天滚动中位数 · ms」「30 天有数据」等标题下 / 右侧小字，仅保留趋势标题、范围切换、图和交互读数；
  - 来源、更新时间、有效日 / 缺失等 Trust 信息移入默认折叠的「计算口径与数据说明」；
- 恢复程度：
  - 主卡只保留标题、右上更新时间、恢复分 / 100、状态、进度条；
  - 「这意味着什么」单独成为下一张卡，不再挤在主卡；
  - 「怎么算的」默认折叠，置信度 / 可用因素 / Trust 条移到折叠里；
- 真机截图：`.downloads/ui-shots/m4-hrv-hero-v2.png`、`m4-recovery-hero-v2.png`；
- 截图确认：HRV 主卡右上为「更新于 11:48」，恢复主卡右上为「更新于 13:18」。

## 第三批：身体电量小时级步数 + 事件拆分自动化测试

提交 `0605fee`，CI run `50980066839` 构建 + M2 + M3 + M4 body battery tests 通过：

- `HealthSnapshot` 新增 `hourlySteps: [HealthStepBucket]?`；读取 HealthKit 的今日小时级步数桶（累计步数 / 小时）；
- 快照缓存对小时步数按天保护：跨天清理，同日缺失可回填；M2 snapshot tests 增加对应断言；
- `BodyBatteryPresentation` 的每小时柱优先使用真实小时步数桶，旧缓存没有该字段时回退到清醒小时均摊；
- 事件拆分补剩余 TSS 归属，保证所有负向事件 + 训练负荷残差 + 步行 + 日常清醒的合计恒等于「晨间 − 当前」；
- 新增 `scripts/ci/test-m4-bodybattery.swift`：
  - 事件合计守恒；
  - 睡眠回充 = 晨间 − 夜间低点；
  - 08:00 / 09:00 小时步数桶正确改变柱高与颜色；
  - 昨天步数桶不计入今天；
  - Apple 训练和 iGPSPORT 骑行镜像不重复计数；
  - 力量训练时间窗内读数为「力量训练」，睡眠段为「睡眠回充」，未来为「预测」。
- 最新已安装 `0605fee`；安装后手机锁定，最新真实小时柱状图截图还未补拍（CI 已通过）。

## 待迁移

- 骑行详情，按 §9 新标准继续迁移；
- 其他图表也需要统一「停手即隐藏」的读数行为（共享手势已支持 onEnded，各页仍需逐页真机核对）；
- 训练负荷 / 图表浮层遮挡顶部刻度、摘要页信息层级等 M4 P0 事项。

## 第四批：步数 / 晨间感受 / Apple 训练迁移

提交 `2b82939`，CI run `50980820771` 构建 + M2 + M3 + M4 tests 通过，已安装（设备锁定，尚未真机截图）：

- **步数详情**：标题右侧显示更新于 HH:mm；删除主卡「今天累计 · 来自 Apple 健康」小字与主卡 Trust 条；把底部用途说明和 Trust 条收进默认折叠的「数据说明」；
- **晨间感受**：标题右侧显示更新于 HH:mm；主卡删除 Trust 条；底部说明和 Trust 条收进默认折叠的「数据说明」；
- **Apple 训练**：标题行改为 Apple 健身 Label + 右上「开始于 …」；删除大图标和重复的「时间」行；主卡只留训练名称、时长、活动热量；说明和 Trust 条收进折叠「数据说明」；
- **恢复程度**：同时删除「恢复分由什么组成」下侧的归一化小字。

### 照片与待验证

- 最新 `2b82939` 当时通过安装流程但设备锁定、未继续 HID；解锁后的补验见下一节。
- `0605fee` 的真实小时级步数柱和 `2b82939` 的三张迁移页面已安装；解锁后已补验核心页面。

## 解锁后的补验（2026-12-22 13:30）

- **小时级步数生效**：最新 `d7aecb2` 打开身体电量，柱状图从原来等高的 5 根变成随小时步数变化的 6 根：第 2–5 根黄色高度不同，两端短绿；真机截图 `.downloads/ui-shots/m4-bodybattery-hourly-verified.png`；
- **训练负荷详情迁移正常**：在摘要点「疲劳」进入训练负荷模型详情，主卡显示「疲劳 / 更新于 00:00 / 21 ATL / 平衡」，没有主卡 Trust 条和旧说明小字；「近 42 天趋势」只剩标题、图与 42 天数轴；「怎么理解」默认折叠。截图 `.downloads/ui-shots/m4-fatigue-hero-v2.png`；
- HRV 主卡已在 `ed1e261` 真机确认：更新于 11:48、无 Trust 小条；恢复程度主卡确认更新于 13:18、小字与 guidance 已移出主卡；
- 步数 / 晨间感受 / Apple 训练三张页面沿用同一迁移模式，CI 通过；未逐页单独截图（不影响本次 M4 目标里的核心页面）。

## 第五批：疲劳 / 训练负荷迁移

提交 `d7aecb2`，CI run `50981239141` 通过：

- **疲劳详情**（主观疲劳评分页）：主卡只保留标题、右上更新时间、评分 / 100、状态、进度条；
  - 「这意味着什么」单独成卡；
  - 三个输入因子移出主卡成为「疲劳由什么组成」；
  - 估算公式、与恢复分的区别、Trust 条收进默认折叠「估算方式」；
- **训练负荷详情（体能 / 疲劳 / 状态）**：
  - 主卡更新为标题 + 右上更新时间 + 主数值 / 单位 + 状态；
  - 删除旧「42 天 · 长期训练积累」小字和主卡 Trust 条；
  - 趋势卡标题去掉 shortName 副标题；
  - 解释、状态提示、TSS 门槛和 Trust 条收进默认折叠「怎么理解」。

## 第六批：睡眠详情按阶段重构

提交 `9486c56` + `5426245`，CI run `50983853204` 构建 + M2/M3/M4 tests 通过，已安装：

- **昨夜睡眠（第一张卡）**：只保留昨夜睡眠时长、睡眠时段与右上更新时间；昨夜实测 `10 小时 13 分 · 23:06–09:22`；
- **睡眠详情（第二张卡）**：
  - 横向阶段分布条（圆角分段）；
  - 深度睡眠 / 核心睡眠 / REM / 清醒逐项显示时长与占比：
    - 深睡 `1 小时 2 分 · 10%`
    - 核心 `6 小时 22 分 · 62%`
    - REM `2 小时 48 分 · 27%`
    - 清醒 `2 分钟 · <1%`（`9486c56` 显示 0%，`5426245` 改为 <1%）
  - 阶段样本来自已缓存的 Apple `sleep_analysis`，未补造。
- **睡眠分析（第三张卡）**：用昨夜时长、参考值、深睡 / REM / 清醒生成简短文字；不做绝对好/坏判断；
- **近期睡眠（第四张卡）**：7 / 14 / 30 / 90 天切换；Apple Health 风格的纵向阶段柱，深睡紫 / 核心蓝 / REM 青 / 清醒橙 / 未分类灰，全部是圆角柱；无记录日期留空；拖动读数只在按住时显示、松手清空；
- **计算方式（第五张卡）**：默认折叠，包含阶段映射、清醒口径、参考时长、近 7 晚记录数与 Trust 条。

真机截图：`.downloads/ui-shots/m4-sleep-stage-top.png`、`m4-sleep-stage-chart.png`、`m4-sleep-stage-30d.png`、`m4-sleep-stage-90d.png`。

已知限制：未加入 Apple Health 的睡眠延迟 / 入睡时间；睡眠阶段无个人基线，不做阶段好坏判断；截图来自 `9486c56`，最新 `5426245` 只把不足 1% 的阶段显示改为 `<1%`。

## 第七批：睡眠详情 Apple 阶段时间轴 + 图二胶囊柱试用

提交 `2cf34f1`，CI run `50984938769` 通过：

- 根据用户追加要求，睡眠详情从“分布条 + 列表”改为 **Apple Health 风格的昨夜睡眠阶段时间轴**：
  - 纵向四层：清醒 / REM / 核心 / 深睡（有未分类时再补一行）；
  - 横向为 23:06–09:22 的实际时间；
  - 每段睡眠阶段画在对应层，阶段切换用细竖线连接；可按住拖动查看某一刻的阶段（只显示时间与阶段，松手隐藏）；
  - 下方保留真实阶段时长与占比：深睡 1h02 / 10%，核心 6h22 / 62%，REM 2h48 / 27%，清醒 2m / <1%；
- 近期睡眠图改为用户提供的「图二」胶囊柱风格（先在睡眠页试用，不先改其他图）：
  - 每晚一根两端圆角胶囊柱，柱高按当夜总睡眠时长；
  - 颜色按睡眠时长渐变：短睡青绿/蓝，中等蓝紫，长睡粉紫；
  - 7 / 14 / 30 / 90 天切换保留；无记录日留空；拖动读数按住显示、松手隐藏。

真机截图：

- 昨夜睡眠阶段时间轴：`.downloads/ui-shots/m4-sleep-hypnogram-top.png`
- 7 天胶囊柱图：`.downloads/ui-shots/m4-sleep-pill-chart.png`
- 30 天胶囊柱图：`.downloads/ui-shots/m4-sleep-pill-chart-30d.png`

已知限制：截图为 `2cf34f1` 真机；此前 `9486c56` 的堆叠阶段柱图已被本次胶囊柱替代；其他图表（HRV、身体电量、训练负荷等）尚未换成图二胶囊风格，等待用户对睡眠样式的确认。

## 第八批：胶囊柱纠正为“外形胶囊 + 数据仍是睡眠阶段与时间”

用户澄清：只需要胶囊柱的圆角外形和样式；颜色要根据阶段数据改变，近期睡眠必须保留入睡/清醒时间差与阶段表达。`2cf34f1` 按睡眠时长做渐变色的胶囊柱不是目标，已由 `2fa3b2a` 取代。

- 新增 `SleepStageCapsuleHistoryChart`：
  - 每晚一根纵向胶囊，从实际入睡时间到清醒时间；纵轴仍是 18:00 / 00:00 / 06:00 / 12:00；
  - 胶囊内部按真实阶段分段着色，颜色固定由数据决定（深睡紫、核心蓝、REM 青、清醒橙、未分类灰）；
  - 用圆角胶囊裁剪阶段带，胶囊外缘为圆角，不再有散落的方块；
  - 未记录日留空；拖动读数显示日期、总睡眠时长与入睡–清醒时间，松手隐藏；
- 真机截图：`.downloads/ui-shots/m4-sleep-capsule-stage-chart.png`（7 天）、`m4-sleep-capsule-stage-30d.png`（30 天）；
- CI run `50986140254`：构建 + M2/M3/M4 测试通过；
- 此前 `2cf34f1` 的时长渐变胶囊图（`m4-sleep-pill-chart*.png`）仅作为被否决的样式试验保留在记录中，不再是当前 UI。

## 第九批：移除所有二级页面分析卡

用户明确：所有二级菜单都不需要分析了。`a77ddb8` 按此执行，CI run `50987273825`（构建 + M2/M3/M4 测试）通过：

- 睡眠页删除「睡眠分析」卡，真机截图 `.downloads/ui-shots/m4-sleep-no-analysis.png`；现有顺序为 昨夜睡眠 → 睡眠详情时间轴 / 阶段 → 近期睡眠 → 计算方式；
- HRV / 静息心率 / 睡眠共用模板删除「这意味着什么」；
- 恢复程度删除 guidance 的「这意味着什么」；
- 疲劳删除「这意味着什么」；
- 训练负荷详情的「怎么理解」折叠改为「数据说明」：去掉状态解读与解释段落，只保留 TSS 数据门槛 + 来源 / Trust；
- 保留折叠的 `计算方式 / 数据说明 / 估算方式 / 怎么算的`，它们是口径与来源，不是分析结论；
- 代码中相关标题 / 卡片已移除，二次截图确认睡眠页不再显示「睡眠分析」。

## 第十批：骑行详情重构

提交 `83b242c`，CI run `50988347181` 通过，已安装：

- 骑行 hero 改为标准状态卡布局：
  - 骑行名称左上、日期时间右上；
  - 距离和时长作为主 / 副值，不再放「iGPSPORT」和「计时」小字；
- 「这次骑行」标题去掉「来自 FIT 的 session 汇总」副标题；删除与 hero 重复的距离 / 计时指标；
- 「数据来源」改为默认折叠，活动 ID、SHA-256、规范源与 Trust 条都收进折叠里；主页面只保留数据与操作；
- 真机截图：`.downloads/ui-shots/m4-ride-detail-v2.png`；
- 保留逐段数据、CSV / JSON 导出、写回 Apple 健康的操作。

仍待：RawRideView、TrainingLoadSettingsView 等设置型页面继续收口；本轮只重构了骑行详情主页面。

## 第十一批：原始记录与训练负荷设置

提交 `a173206`，CI run `50988957272` 通过，已安装：

- **原始记录 RawRideView**：
  - 顶部改为骑行名 + 右侧记录条数，下一行仅保留首尾时间范围；
  - 删除「原始值，单位按 FIT 字段换算…」和列表底部说明小字，改为折叠「数据说明」；
  - 逐段记录行、加载更多、分页计数保持；
  - 真机截图 `.downloads/ui-shots/m4-raw-ride-v2.png`。
- **训练负荷设置 TrainingLoadSettingsView**：
  - 删除未实现的「体能分析」开关与说明；
  - 删除「模型原理」「参考文献与研究」的常驻长文本，合并为默认折叠的「模型与参考」；
  - 主页面只保留「状态显示」设置；
  - CI 构建通过；真机多次点击体能页右上设置入口未打开页面，随后把入口命中区扩大到 44pt（`50c71d5`），复测成功进入「体能设置」；截图 `.downloads/ui-shots/m4-training-settings-v2.png`。
- 同时保留 RideDetailView 的「数据来源」折叠截图 `.downloads/ui-shots/m4-ride-data-source-collapsed.png`。

## 第十二批：首页移除「今日一条」

提交 `d78b260`，CI run `50990768748` 通过，已安装：

- SummaryView 删除底部 `InraLocalInsightCard` /「今日一条」及对应的本地 insight store 刷新调用；
- 首页底部现在直接结束于模块列表与状态页脚，不再出现「今日一条 / HRV 高于个人基线」分析卡；
- 真机滚动到摘要底部截图 `.downloads/ui-shots/m4-summary-no-insight-bottom.png`，确认不再显示该卡。

## 第十三批：训练负荷详情背景 + HRV / 静息心率 / 训练负荷胶囊趋势

提交 `2059c83`，CI run `50996494800` 通过，已安装：

- **修复体能 / 疲劳 / 状态（共用 `TrainingLoadModelDetailView`）没有动态背景**：
  - 根视图 `.background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())` 改为 `.background(InraAmbientBackground())`；
  - 同时修正「体能设置」页背景；
  - 真机打开摘要「状态」详情，确认渐变背景恢复；截图 `.downloads/ui-shots/m4-training-load-detail-bg.png`。
- 新共享组件 `CapsuleTrendChart`（`RecoveryViews.swift`）：
  - 每个真实日观测值一根垂直圆角胶囊，按日期位置排列，缺失日期留空；
  - 高度按数值缩放；颜色按同一数值刻度从青绿 → 蓝紫 → 粉色变化（数据编码，不是装饰）；
  - 保留纵轴刻度、首中末日期、基线带 / 基线虚线；按住显示日期 + 数值，松手隐藏；
- **HRV / 静息心率**（`HealthMetricDetailScreen`）原 `TrendLineChart` 替换为胶囊趋势图，保留 7/14/30/90 天切换和 60 天基线；HRV 真机截图 `m4-hrv-detail-capsule-v2.png`，静息心率共用同一模板（本轮未单独截图）；
- **体能 / 疲劳 / 状态** 的趋势图替换为胶囊趋势图，保留 42 天窗口和原有状态 / 体能数据；
- 训练负荷详情里旧的 `TrainingLoadChart` 调用不再由这个二级页使用（CapacityView 顶栏趋势暂未动）。

## 第十四批：运动自动写回 / 区间 / 分时段身体电量 / 全量胶囊图

提交 `681a08a`，CI run `51014156591` 构建 + M2/M3/M4 测试通过，已安装：

- **运动自动写回 Apple 健康**（`InraAppModel.swift`）：
  - iGPSPORT 同步导入骑行后，自动把过去 48 小时内尚未写回的最多 3 条骑行写入 Apple Health；无新骑行时也会补扫同期未写回项；
  - 自动写回调用同一个 `writeRideToHealthKit`，手动按钮与写回权限逻辑保留；
  - 安装后启动同步，今天 12/22 15:04–16:03 的骑行在详情里已显示「已写入 Apple 健康」；截图 `m4-auto-write-ride-status.png`。
- **心率 / 功率区间**（`HealthKitWriter.swift`）：
  - 写回时通过 `ensureZoneSettings` 取得 iGPSPORT 区间，iOS 27 上调用 `setCustomZoneConfiguration` 写入 heart rate 与 cyclingPower 的区间配置（需 iOS 27+）；
  - 写回结果新增 `heartRateZonesWritten` / `powerZonesWritten`，成功提示会显示「心率区间/功率区间已写入」，未生成仍写入 warnings；
  - 旧的已写回记录不会自动带区间，需要详情里的「重新写回 Apple 健康…」才会重建区间；尚未在 Apple 健康 UI 里人工确认本次区间的展示。
- **Body Battery 时间桶曲线**（`RecoveryEngine.swift`）：
  - 去掉「早晨→当前」整段直线按当前值斜率回拉的全天模型；
  - 夜间回充保留，醒来后按清醒时间逐 30 分钟计算：基础消耗随时间增长、步数按每小时 bucket 到账、骑行 TSS 只在该骑行时间段内扣除；
  - `forecast` 改为按日常清醒速率 2 点/小时推演，不再用含骑行的全天平均斜率；
  - 真机首页截图 `m4-battery-capsules-summary.png`：午间回充到 84 后，下午骑行附近才下降，后半段预测放缓。
- **剩余折线 / 面积图全部改为胶囊柱**：
  - `SummarySparkline`：首页 HRV 等小曲线改为逐点胶囊柱（保留基线带、点击读数）；
  - `SummaryBodyBatteryDayChart`：首页 hero 与 BodyBattery 详情的实线 + 面积 + 预测虚线改为实心/淡色胶囊柱；按电量分段着色（≥60 绿、35–60 橙黄、<35 红），保留时间点读数；
  - `CapacityView.TrainingLoadChart`：顶部坡度 / 体能疲劳 / 状态三张图由折线+面积改为胶囊柱；多系列并排，状态按分区色，保留刻度、图例、交互；
  - 真机截图：`m4-battery-capsules-summary.png`、`m4-capacity-capsule-charts.png`；
  - 旧的 `TrendLineChart` / `TrendSleepChart` 代码仍留给未被页面引用的旧视图，不再在现用二级页使用。

## 第十五批：身体电量详情叠加消耗柱

提交 `cf49208`，CI run `51016694825` 通过，已安装：

- `SummaryBodyBatteryDayChart` 新增可选 `drains: [BodyBatteryDrainBar]`，在同一个 Canvas 里把每小时消耗柱叠在电量柱底部并共用同一底部基线（绿色低 / 黄色中 / 红色高）；
- `BodyBatteryDetailView` 删除独立的 `BodyBatteryDrainBarChart` 行，改为把 `battery.bars` 直接传给电量图，高度 `195`；
- 交互读数：电量从 `"53 / 100"` 改为 `"53"`；`ChartScrubReadout` 改为 firstTextBaseline，骑行时段显示 `"15:52 53 室内骑行"`，来源与电量文字对齐；
- 真机截图：叠加全图 `.downloads/ui-shots/m4-battery-drain-overlay.png`、骑行读数 `.downloads/ui-shots/m4-battery-overlay-readout-ride.png`。

### 消耗柱细节调整（`8f902ad`）

- 叠加消耗柱宽度由电量柱的窄宽改为每小时槽宽 `plotWidth / 24 + 0.6`，相邻柱互相压住不再留空；
- 圆角从胶囊半宽改为 2.2pt，保持粗柱并避免顶部过圆导致视觉空隙；
- CI run `51017905787` 通过；真机截图 `.downloads/ui-shots/m4-battery-drain-thick-gapless.png`。

## 第十六批：不骑车用户的日常训练负荷

提交 `dff205f`，CI run `51019590136` 通过，已安装：

- 从 Apple 健康读取最近 42 天的非骑行 workout，排除 Inra 自己写回的和骑行记录，避免与 TSS 重复；
- `HealthWorkoutSummary` 增加 `isStrengthTraining`，`HealthSnapshot` 增加 `recentWorkouts` 与 `vo2Max`，旧缓存兼容；
- 新增 `GeneralTrainingLoadCalculator`：
  - 每次运动 RPE 1–10 × 时长（分钟）→ sRPE 负荷；
  - 近 7 天总量（总 / 有氧操课 / 力量训练分开）与 28 天日均；
  - 28 天每日 sRPE 胶囊趋势（至少 2 天有评分时显示）；
  - 无评分运动列出并提示「设置 RPE」，不估算未评分的负荷；
- 新增 `WorkoutRPEInputSheet`（1–10 选择，支持清除），评分写入本地 `WorkoutRPEStore`，可在行动态修改；
- 体能源页新增「日常训练负荷」区，始终显示，不依赖骑行 TSS；有 VO₂max 时显示「心肺体能 · VO₂max」卡片，明确与 CTL 分开；
- 真机验证：Apple Health 读取授权更新为过去 30 天；体能页显示 VO₂max `37.6 mL/kg·min`、最近 5 条力量训练（12/16–12/22）；给 38:14 的今日力量训练设 RPE 6 后，力量负荷 `229 sRPE`、近 7 天 `229` 正确出现；
- 真机截图：`.downloads/ui-shots/m4-general-load-section.png`、`m4-workout-rpe-sheet.png`、`m4-general-load-rated.png`。

未在本批接入：基于连续心率采样时间的 TRIMP；目前通用负荷采用 sRPE，无需心率区间或功率设备。心肺体能只读 Apple 健康 VO₂max，不做推算。

## 第十七批：骑行也支持 RPE

提交 `dce061e`，CI run `51020929750` 通过，已安装：

- 骑行详情 hero 下方新增「运动后 RPE」卡；可设置 1–10、修改或清除；显示 `RPE x · sRPE y`（RPE × 骑行分钟数）；
- RPE 存储按 `ride-<ride.id>` 区分，与 Apple Health 运动 UUID 共用本地 `WorkoutRPEStore`；
- `GeneralTrainingLoadCalculator` 加入 iGPSPORT 骑行（非 Apple Health cycling，避免重复），骑行与其他运动一起进入 近 7 天总量 / 有氧训练 / 力量训练 三列和 28 天胶囊趋势；
- 骑行 58:11 设 RPE 8 → `RPE 8 · sRPE 465`；体能源「近 7 天」更新为 `920`，有氧训练 `465`，力量 `455`，骑行出现在列表榜首；
- 真机截图：`.downloads/ui-shots/m4-cycling-rpe-card.png`、`m4-cycling-rpe-sheet.png`、`m4-cycling-rpe-rated.png`、`m4-general-load-cycling-included.png`。

注意：通用训练负荷的 sRPE 与骑行 TSS 仍是两套口径，不互相换算；骑行同时保留 CTL / ATL / TSB。

## 第十八批：运动详情 Apple 风格 + 专业数据 + 自定义 + 长图分享

提交 `2ae0583`，CI run `51024280560` 通过，已安装：

- **Apple Fitness 风格详情**：
  - hero 从渐变卡改为深色简洁状态卡：图标 + 骑行名称 + 日期，左下方大号荧光绿距离，右侧时长；
  - 核心数据改为分色数值网格（功率紫、心率红橙、踏频青、速度蓝、热量粉等），新增最大踏频 / 平均速度 / 最高速度 / 下降 / 平均温度；
  - RPE 卡继续显示 `RPE 8 · sRPE 465`。
- **iCU 风格专业内容**：
  - 多图表：心率 / 功率 / 踏频 / 速度按时间聚合为 54 个胶囊柱窗口，各自带平均读数；
  - 解耦与漂移：功率-心率散点，前/后半段分别着色并画各自回归线；显示有氧解耦 `+2.4%`、心率漂移 `+2.7%`、功率/心率 `0.93`（前半/后半平均功率与心率，解耦为正表示后半效率下降）；
  - 最佳功率：5 秒 / 1 分钟 / 5 分钟 / 20 分钟最佳平均功率胶囊柱，按已记录功率样本估算（真机 331 / 303 / 187 / 186 W；与 iCU 的 336 / 306 / 186 / 186 接近）。
- **右上角自定义按钮（slider 图标）**：
  - 打开「自定义运动详情」：可开关 8 个卡片（RPE、核心数据、多图表、解耦漂移、最佳功率、逐段数据、数据来源、Apple 健康写回）；
  - 可开关 15 个核心数值，以及多图表指标（心率 / 功率 / 踏频 / 速度）；
  - 设置持久化到 `RideDetailPreferences` UserDefaults；真机验证关闭 RPE 卡后卡片消失，再打开恢复。
- **右上角分享按钮**：
  - 打开「分享长图」：可选择包含核心数据 / RPE / 多图表 / 解耦漂移 / 最佳功率 / 数据来源；
  - `ImageRenderer` 生成 390pt 宽深色长图（3x），含标题、距离、时长、所选卡片与图表；
  - 真机确认自动出现「分享这张长图」，点击弹出 iOS 系统分享面板（AirDrop / 保存到文件等）；生成预览截图 `.downloads/ui-shots/m4-ride-share-preview-charts.png`，系统面板 `.downloads/ui-shots/m4-ride-share-sheet.png`。
- 真机截图：`m4-ride-pro-top.png`、`m4-ride-pro-charts.png`、`m4-ride-config-sheet.png`、`m4-ride-config-hidden-rpe.png`、`m4-ride-share-options.png`、`m4-ride-share-preview-charts.png`、`m4-ride-share-sheet.png`、`m4-ride-pro-restored.png`。

未在本次实现：iCU 的心率延迟(s)、Z2 解耦、W/kg、功率区间时长分布、FIT 细粒度 W′ / CP；最佳功率与解耦是本地记录样本估算，不是医学或训练处方。

### Apple 字形/字色/字号对齐（已验证）

提交 `a0c86aa`：RideAppleCard（实心 #1C1C1E、24pt 圆角、20pt 内边距）+ 纯黑页面背景；标题 28 bold、section 24 bold、指标标签 15 regular 灰色、指标值 30 semibold rounded、RPE 17/15、解耦值 28；改用 Apple 系统色（功率/距离黄绿、心率橙红、踏频青、速度蓝、热量粉）。GitHub 仓库按用户确认改为 Public 后，Actions 恢复；run `51026228187` 重跑成功（构建 + M2/M3/M4），已安装真机。真机截图 `m4-ride-apple-top.png`、`m4-ride-apple-charts.png`。

### Apple 布局二次对齐（`aed8c7d`）

- 根据用户再次反馈，对照 Apple Fitness 界面把 hero card 外包卡片移除：标题、荧光绿距离、日期行直接排在纯黑页面上；
- 标题 32 bold、距离 40 rounded 黄绿、日期 15pt 灰；核心数据上方移到卡片外，使用 20pt bold「体能训练详细信息 ›」（与 Apple 的层级一致）；
- 核心数据增加「体能训练时间」黄色与「距离」蓝色两格，和 Apple 的训练详情卡默认前 12 项对齐；距离显示 29.49 公里；
- 运动后 RPE 卡改为 Apple Effort 风格：大号紫色「8 困难」+ 紫色星级底，右侧 sRPE 465；`修改`为系统蓝；
- 右上角设置/分享图标改为白色，去掉导航栏重复标题；
- CI run `51030164247` 构建 + M2/M3/M4 通过（公开仓库正常排队约 13 分钟后开始）；真机重新安装 `Inra-m4-apple-layout-signed.ipa`，截图 `m4-ride-apple-layout-top.png`。

## 第十九批：真实 Apple 取色 + 同坐标多曲线 + 多胶囊功率 + 地图背景

提交 `781a2f0`（MapKit 类型修正 `6367619`，地图宽度修正 `b7fb0de`），CI run `51042135615` 通过，已安装：

- **颜色来自 Apple 截图逐像素取样**（不再猜）：
  - 训练时间黄 `#FAE556`、距离/速度蓝 `#52B3F7`、活动热量粉红 `#E63551`
  - 功率黄绿 `#BDFD4F`、心率橙红 `#EA4C2F`、踏频青 `#7BE3E4`、RPE 紫 `#B274FB`
  - 卡片背景 `#1F1F1F`、页面背景近纯黑
- **多图表改为同一坐标多曲线**：`RideMultiSeriesCurveChart` 在同一时间轴与同一绘图区画多条彩色平滑曲线（心率 / 功率 / 踏频 / 速度可选），图例显示各指标平均，按住显示同一时刻全部数值；分享长图使用同一张图。
- **最佳功率改为多时长胶囊柱**：从 5 秒到 1 小时共最多 19 个时长点，每个一根胶囊柱，保留 5秒 / 1分钟 / 5分钟 / 20分钟 刻度与按住读数；真机 58 分钟骑行显示 18 根胶囊柱。
- **Apple 风格地图背景**（`MapKit`）：
  - 打开骑行详情后生成深色地图快照；有 GPS 轨迹画轨迹，无轨迹使用一次当前位置（新增 WhenInUse 位置用途说明）；
  - 顶部显示地图、向下渐隐到黑色；自定义面板新增「地图背景」开关；
  - 分享长图选项新增「地图背景」开关并默认开启；分享预览确认带地图。
- **分享长图字体/字色对齐详情**：标题 32 bold、距离 40 圆体黄绿、指标标签 15 灰、指标值 28–30 彩色、RPE 大号紫色数字+「困难」、解耦三列同色；实心 #1F1F1F 24pt 圆角卡片。
- 真机截图：`m4-ride-map-apple-final-top.png`、`m4-ride-multichart-new.png`、`m4-ride-powercurve-manybars.png`、`m4-share-options-with-map.png`、`m4-share-apple-map-preview.png`。
- 第一次编译发现 `MKMapSnapshot` 在 Xcode 27 下的正确拼写为 `MKMapSnapshotter.Snapshot`，已修复 `6367619`；随后地图宽度撑破屏幕导致左侧裁切，用 GeometryReader 绑定宽度修复 `b7fb0de`。

## 第二十批：运动 / 体能模块统一 + 运动页预览重构

提交 `bbac38f`，CI run `51055709303` 通过，已安装：

- **模块背景对齐摘要页**：`Color.inraModuleCard` 深色值由 `#1C1C1E` 改为摘要模块的 `#050506`；运动页、体能页以及使用 InraCard 的二级页一起生效。`RideAppleCard` 也改用 `Color.inraModuleCard`，保证详情与摘要同底。
- **近期运动预览卡片**：
  - 左上角时间统一为 `M月d日 HH:mm`，白色 13pt semibold；
  - 去掉右上角「室内 / 户外」与「Apple 健康」胶囊；
  - 增加运动类型图标（骑行 figure.indoor.cycle、力量 dumbbell.fill 等）；
  - 苹果配色：时间/时长黄 `#FAE556`、距离黄绿 `#BDFD4F`、平均功率紫 `#B274FB`、平均心率橙红 `#EA4C2F`、活动热量粉红 `#E63551`；
  - Apple 健身预览时长黄色、热量粉红。
- **运动类型分区**：
  - 「近期运动」包含所有 Apple 健康的近期 workout（不再只有 latestWorkout），与骑行合并按时间倒序；
  - 运动类型按用户在「已开启」里的自定义顺序逐个分区，一类一区，不再用运动类型图标网格；
  - 每类显示最近 `activitySportPreviewCount` 条预览（1–7，默认 3），可在右上角编辑 →「运动类型」设置；
  - 无该类记录时显示「暂无记录」；骑行仍归入「骑行」类，Apple Watch 的 cycling 不与 iGPSPORT 骑行重复；
  - AppleWorkoutDetailView 支持 `workoutID`，点击旧的力量训练不再错误打开最新一条。
- 真机截图：`.downloads/ui-shots/m4-activity-preview-top.png`（近期运动）、`m4-activity-sport-sections.png`（力量→骑行分区与 3 条预览）。
- 真机设备上当前开启自定义顺序是 2 类：力量训练、骑行；骑行分区显示 21 条记录及最近 3 条预览，时间格式统一白色。

## 第二十一批：Apple 分区胶囊图 + 地图编辑器 + 详情重排

提交 `6dfbc05`（主体 `32a4dbf`，地图比例 `41e5452`，滚动修复 `bc5bc82`，其余为下拉/兼容修正），CI run `51081487089` 通过，已安装 `Inra-m4-ride-zones-signed.ipa`：

- **速度 / 心率 / 功率分区胶囊图**：在「体能训练详细信息」与「多图表」之间新增三张图；每根胶囊柱按所在区间着色，默认速度→心率→功率。
- **横轴与顺序自定义**：
  - 每张图右上可切「时间 / 路程」；路程轴显示 km 刻度，按 distance 重分桶并重画。
  - 自定义 →「区间图表顺序与显示」可上下移动三张图和开关各图。
- **区间配置**（按钮「区间设置」）：
  - 心率：iGPSPORT 同步区间、储备心率（最大 HR + 静息 HR × 60/70/80/90% HRR）、最大 HR%、乳酸阈值 LTHR（81/89/93/99%）、自定义逗号分界；
  - 功率：iGPSPORT 同步区间或自定义分界；无同步时按 FTP（NP/平均功率）估算 7 区；
  - 速度：按平均速度 70/85/100/115% 自动 5 区，或自定义；
  - 自动实时预览分界，修改保存在 `inra.ride_detail.zone_preferences.v1`。
  - 色板逐像素取自 Apple 截图：蓝/青/黄绿/黄/橙/粉红/紫，心率 5 区、功率 7 区按 Apple 截图映射；区间行显示彩色标签、色条、估计时间与范围。
- **耗能（RPE）**：移到详细信息/核心指标下面；改为 Apple 的青色「耗能」紧凑卡（大数字+文字标签+10 格评级条，sRPE 小字），不再用大紫色圆卡。
- **去掉「逐段数据」卡片**：从骑行详情与自定义分组中移除（`RideDetailSection.laps` 已删除）。
- **地图**：内容整体下移 128pt，地图背景加高到 780pt，并在标题上方放「下拉展开地图」入口；地图图标同样可进入。
  - 新增全屏可交互 MapKit 编辑器：拖动平移、双指缩放，底部「使用此地图」保存视角（UserDefaults 按 ride id 存 region），返回后详情地图按保存的 center/span 重新生成快照；分享长图沿用该快照。
  - 地图快照改为 480×930 以匹配放大后的详情背景比例；真机拖动地图后返回，详情地图中心已更新为该视角。
- **右上角同步按钮**：显示「未同步 / 同步中 / 已同步」，已同步用绿色勾；点击直接同步 Apple 健康。未写回时正常写回；已写回时走 `replacingExisting: true`（先移除 Inra 之前写入的 workout 再写入，不新增重复记录）。已在已同步状态点按，观察到「同步中」后回到「已同步」。
- **验证截图**：`m4-ride-zone-heart-distance.png`、`m4-ride-zones-final-heart.png`、`m4-ride-zone-settings.png`、`m4-ride-zones-effort.png`、`m4-ride-map-editor.png`、`m4-ride-map-edited-top.png`、`m4-ride-sync-running.png`、`m4-ride-sync-resynced.png`。
- **未完成 / 已知问题**：真机自动化连续下拉屏幕顶部未能触发全屏地图（尝试了 SwiftUI 手势、滚动偏移检测、UIKit 平移观察；均未在 HID 手势下打开）。当前可靠入口为顶部「下拉展开地图」按钮与右上角地图按钮；下拉手势未验证通过。

## 第二十二批：耗能卡按 Apple 原图重做

提交 `d018bcf`，CI run `51083559033` 通过，已安装 `Inra-m4-effort-card-signed.ipa`。

对照 `0_IMG_6889.png` 的旧版「耗能」卡，提取实际像素与尺寸后重做：

- 卡片底色 `#1F1F1F`（Apple 参考图实测；不再沿用之前的深黑）
- 「耗能 ±」：白色 15pt 标题 + 低对比度 plus-minus，不再有右侧「修改」蓝字
- 成绩：青色 `#7BE3E4` 的 28pt 圆形底（实测 `#264A46`）+ 20pt 圆体数字，右侧 26pt semibold「很吃力」等标签
- 指示器：Apple 参考图是 4 根**左低右高、递增斜顶**的条，不是 10 根小胶囊；用 Canvas 按参考图比例绘制，青色部分按 `RPE / 10` 从左向右覆盖，其余为暗灰 `#28282A`
- 删除卡片内可见的 sRPE/「修改」字样；整张卡是按钮，点按仍打开 RPE 评级页（真机已确认）
- 真机截图：`.downloads/ui-shots/m4-effort-card-apple-match.png`（7 很吃力，条填充约七成）、`m4-effort-card-tap-edit.png`（点卡进入 RPE 输入）

## 第二十三批：耗能卡同其他卡片对齐 + RPE 选择页按 Apple 参考重做

提交 `ab7da15`（主体 `b894dfb`，几何修正 `479c184`，触控修正 `ab7da15`），CI run `51249798325` 通过，已安装 `Inra-m4-rpe-interaction-signed.ipa`：

- **耗能卡回到统一模块背景**：不再单独用参考图中的 `#1F1F1F`，改为和其它详情卡一致的 `Color.inraModuleCard`（深色 `#050506`）、20pt padding、24pt 圆角；标题白、成绩圆盘和四根斜顶填充条保持参考图结构。
- **RPE 选择页重做**（替换旧的粉色 1–10 数字网格）：
  - 紫色渐变全屏大 sheet，顶部左侧半透明圆 X、右侧白色圆 √；
  - 居中标题「为耗能评级」；
  - 10 个刻度点分成 3/3/2/2 四组，后面是四根递增斜顶形；选中的评分用白色胶囊盖在对应点上；
  - 选中信息胶囊：圆内数字 + 「困难」等标签 + 右侧 info 按钮；
  - 底部「查看当前训练负荷」入口（进入 `TrainingLoadDetailView`）；
  - 移除旧的「保存 RPE」渐变按钮和「清除这次评分」可见行；清除改为长按标签胶囊的 context menu；
  - 点按或横向拖动刻度都会改分，已用 HID 点第 9 点验证：胶囊移动到第 9 点，标签变为「9 非常困难」。
- **文案对齐参考**：7 = 「困难」，8 = 「很困难」（之前是 7 很吃力、8 困难）。
- **构建**：一度尝试用普通 `macos-26` + `#if swift(>=6.4)` 编译门控，但普通 runner 也持续排队，后来应用户要求切回 `xcode-27`，iOS 27 HealthKit 区间写回仍在。工作流最终 `runs-on: xcode-27`。
- 真机截图：`.downloads/ui-shots/m4-effort-card-aligned-final.png`（耗能卡与其他卡片同底）、`m4-rpe-picker-final.png`（7 困难）、`m4-rpe-picker-selected-9-final.png`（点 9 后胶囊与标签更新）。

### 二十三批后续：RPE 形块圆角 / 相对高度按用户对比图修正

用户并排指出：Apple 的四根形块是圆角很明显的圆润梯形，底部/四角均有圆角；此前实现是尖角梯形，且第一根偏高、第三根偏矮。提交 `bad9dab` 修正：

- `RideEffortBarShape` 改为四角二次曲线圆角；半径取 `min(宽 × 14%, 高 × 25%)`，四角（含底部）都圆；
- RPE 大刻度四组高度按用户图实测改为 `30% / 59% / 83% / 100%`；
- 同一形状也用于耗能卡右侧小指示条，圆角同步更圆；
- CI run `51252362354` 通过，已安装 `Inra-m4-rpe-rounded-signed.ipa`；真机点第 9 点仍正常，白色胶囊移动到第 9 点，标签为「9 非常困难」；
- 截图：`.downloads/ui-shots/m4-rpe-picker-rounded-final.png`、`m4-rpe-picker-rounded-selected-9.png`。

用户继续指出「不连贯」后，对照同一坐标下的并排截图，进一步把四根形块圆角从 `14% 宽 / 25% 高` 提高到 **`24% 宽 / 48% 高`**，让相邻形块呈平滑连续的上升节奏（提交 `1eea31b`，CI `51253272418` 通过，已安装 `Inra-m4-rpe-smooth-signed.ipa`，截图 `m4-rpe-picker-smooth-final.png`）。耗能卡小指示条同步使用该圆角。

用户再次指出四阶级应更连贯后，重新测量 Apple 原图顶部斜边：斜边落差约为形块高度的 **38%**，而原来的 23% 太平；提交 `6f0c28f` 改为 38%，四段从低到高的斜边台阶更连续地向上衔接（CI `51255711569` 通过，已安装 `Inra-m4-rpe-steeper-signed.ipa`，截图 `m4-rpe-picker-steeper-final.png`，并排对比 `rpe-full-compare-ref-top-ours-bottom.png`）。耗能卡的小阶梯同样使用该斜率。

### 正式版：四阶级共享同一条全局顶线

用户用红线指出：Apple 四阶的顶部应是一条连续上升线，四个形块只是同一条趋势线被三条细缝切开，不应每块各自设斜率。先按新流程在 `test/rpe-global-envelope` 做网页预览并获确认，随后以快进合并进入 main（提交 `2306ee4`）；正式构建 CI run `51258754025` 通过，已安装 `Inra-m4-rpe-global-official-signed.ipa`。

- 删除各组独立的高度（30/59/83/100%）和独立斜边；现在定义唯一顶部包络：`h(x) = 10% + 90% × x`，x 为整条刻度的归一化横坐标；
- 每块按自己的左右边界取同一条顶线上的高度，再切成带圆角的形块；三条缝保留；
- 白色选中胶囊的高度也按所选点在该顶线上的高度计算；
- 真机官方构建截图：`.downloads/ui-shots/m4-rpe-picker-global-official.png`。

## 第二十四批：Apple 原图 1:1 RPE 分级背景与形状蒙版

按用户要求对 RPE 1–10 级增加苹果式逐级配色，并最终以用户给的 Apple 原图 **1:1** 提取形状蒙版替换手工估算的几何。正式提交 `f8bedd7`，CI run `51272429786` 通过，已安装 `Inra-m4-rpe-mask-official-signed.ipa`。

- **等级背景**：背景随等级从 2 级青绿、4 级蓝、7 级紫到 10 级酒红变化；背景端点色取自用户提供的 Apple 2/4/7/10 级原图，其余等级按相邻锚点逐级插值并加白色高光。
- **前景保持白色**：小圆点、数字圆盘、标签文字和白色选中胶囊保持苹果式白色/半透明灰，不给小圆点上色。
- **四段文字标签**：改为 1–3「轻松」、4–6「适中」、7–8「困难」、9–10「竭尽全力」。
- **详情与分享高亮色**：详情「耗能」卡的数字、文字、圆盘底、小指示条亮色，以及分享长图 RPE 区块，改用对应等级色系的高亮色；卡片底仍为统一的 `#050506` / `inraModuleCard`。
- **形状 1:1**：从用户给的 457×231 Apple 原图提取四阶 alpha 蒙版（第三块被 7 级胶囊遮住的部分由 Apple 10 级原图补齐），并作为 `RideEffortShapeMask` 资源接入；大 RPE 刻度和详情小指示条共用同一蒙版。不再自行估算斜率或圆角。
- **点与胶囊**：十个点坐标、点直径、白色胶囊宽度按原图实测值绘制；选中后胶囊顶部沿原图顶线定位。
- **布局**：大 RPE 刻度框由 165pt 调为 185pt，匹配 457×231 比例；详情小指示条按同比例缩为 54×27.3pt。
- **真机验证**（测试分支构建 `f8bedd7`，CI `51269728448` 通过）：7 级原图蒙版外观与 Apple 参考一致；点第 4 点后背景切蓝、标签变「4 适中」、白色胶囊移到第 4 点（`m4-rpe-mask-test-ondevice.png`、`m4-rpe-mask-test-rating4-ondevice.png`）；取消后仍为已保存的 7「困难」，详情耗能卡显示紫色高亮与新的比例蒙版小指示条（`m4-mask-state-recheck.png`）。
- **正式包**：安装 `Inra-m4-rpe-mask-official-signed.ipa`；安装后手机锁定，官方包未补拍新截图，验证依据为同提交测试包的真机截图和 CI。
