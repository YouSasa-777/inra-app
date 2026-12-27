# Inra 组件与 token 目录

> **v1.0 · 2026-12-27 · 现状清单**
> 规范决定“该怎么用”；本目录记录“代码里现在有什么”。只列已核实存在的符号。代码实现是值的真相，本目录和 [DESIGN-LANGUAGE.md](DESIGN-LANGUAGE.md) 是使用边界的真相。

## 1. 状态定义

- **Approved**：可跨页面组合的正式基础组件 / token；新界面优先用。
- **Scoped**：已批准，但只适用于其领域（摘要微图、骑行记录详情等），不能升级成通用壳。
- **Debt**：现有实现或页面组合尚未通过统一语言验收；可以继续维护，但**不能复制到新功能**，也不能因为它现在存在就宣称规范已覆盖。
- **Pending**：产品方向尚未确认；不得先写死。

## 2. 基础角色与 token

| 角色 | 代码入口 | 状态 | 规则 |
| --- | --- | --- | --- |
| 页面/背景 | `Color.inraCanvas`、`Color.inraBackground`、`Color.inraField` | Approved | 由页面壳和组件使用；页面不另造底色 |
| 文字 | `Color.inraText`、`Color.inraSecondaryText`、`Color.inraTertiaryText` | Approved | 三级语义固定；三级色不承担结论 |
| 卡片/表面 | `Color.inraCard`、`Color.inraModuleCard`、`Color.inraModuleStroke` | Approved | 由批准的 surface 组件拥有；页面不手绘外壳 |
| 强调 | `Color.inraAccent`、`Color.inraAccentSecondary` | Approved | 跟随主题；用于焦点/主操作/强调数据，不做正文装饰 |
| 模块语义色 | `InraModulePalette` | Scoped | 按指标语义取色；不是每个新页面可以新增一个颜色 |
| 运动/区间色板 | `RideZonePalette`、`RidePowerZoneLayout` 等已批准色序 | Scoped | 骑行详情内部保持同一色序与图例；不能外溢成全局状态色 |
| 动态字体 | `Font.inraSystem(size:weight:design:)` | Approved | 固定版式/图表/紧凑指标使用；按 body 缩放，封顶 1.25× |
| 系统文字 | `.body`、`.footnote`、`.caption`、`.caption2`、`.monospacedDigit()` | Approved | 正文、说明、列表、设置优先 |
| 主题/外观配置 | `InraThemeColor`、`InraAppearanceMode`、`InraColorMode`、`InraChartStyle` 等 | Scoped | 只由外观配置与图表样式读取，不在页面私存另一套主题 |

权威实现位置：

- 颜色、字体入口、间距与基础卡片：`Inra/DesignSystem.swift`
- 主题、模块色和图表样式：`Inra/InraAppearance.swift`、`Inra/AppearancePresets.swift`
- 页面壳与磨砂：`Inra/InraPageScaffold.swift`
- 图表读数与来源条：`Inra/ChartInteraction.swift`

**实现说明：** `InraCard` 当前自带 20pt 内边距、26pt 连续圆角、极细发丝边界与轻阴影；`InraHeroCard` 为 22pt / 30pt。普通页面不能拿这些数值去自建另一个“差不多”的卡；差异由正式组件变体承担。`M4-DESIGN-TOKENS.md` 是 2026-12-24 的验收快照，若与当前代码数值不同，以代码为准并应更新本目录。

## 3. Approved · 可组合基础组件

| 组件 | 位置 | 用途 | 不要这样用 |
| --- | --- | --- | --- |
| `InraPageScaffold` | `InraPageScaffold.swift` | 主入口页的统一标题收拢、滚动、下拉刷新与操作容器 | 不给每个二级页重新套一层或复制自定义顶栏；二级页保留原生返回 |
| `InraAmbientBackground` | `DesignSystem.swift` | 主入口与普通内容页的氛围背景 | 不手动在每页重铺另一套背景；纯设置页走中性背景 |
| `InraFrostedGradientBackground` | `InraPageScaffold.swift` | 滚动页头/历史页的渐隐磨砂 | 不当普通正文卡面；不省略 Reduce Transparency 降级 |
| `InraCard` | `DesignSystem.swift` | 普通内容分组 surface | 不嵌套同权重卡，不给内容再加自绘边框/圆角/阴影 |
| `InraHeroCard` | `DesignSystem.swift` | 单一强调状态的 hero surface | 不把每个普通指标都做成暗色发光 hero；一屏至多一张 |
| `InraSectionTitle` / `InraEyebrow` | `DesignSystem.swift` | 小节标题与短眉题 | 不用来重复大标题、堆英文标签或写长句 |
| `InraMetricCell` | `DesignSystem.swift` | 一组的次级指标格：标题、数值、单位、可选脚注 | 不当第二个 hero；不把同样信息在卡片别处再写一次 |
| `InraGradientButtonStyle` | `DesignSystem.swift` | 一个视图的主操作按钮 | 不用于每个行尾动作；不与同权重彩色按钮并列 |
| `InraTrustStrip` | `ChartInteraction.swift` | 来源、更新时间、样本/覆盖事实、实验性徽标 | 不把大段科普塞进 facts；同一个来源不在别处重复 |

## 4. Scoped · 领域组件

| 组件 | 位置 | 适用范围 |
| --- | --- | --- |
| `InraLocalInsightCard` | `LocalInsights.swift` | 有规则版本、依据和预算的本地洞察；不是任意提示卡 |
| `InraFactorLine`、`RecoveryHeroCard`、`RecoveryScoreSummaryCard` | `RecoveryViews.swift`、`ModuleDetailViews.swift` | 恢复/身体电量已有因子与结论；重构这些页时仍要按 P2 契约收口 |
| `SummarySparkline`、`SummaryBodyBatteryDayChart` | `SummaryModules.swift` | 摘要模块里的微图/全天图；不直接搬作其他页大图 |
| `SummaryRingGauge`、`SummaryRingDescriptor` | `SummaryRingGauge.swift` | 摘要 2 格的正式环形组件：状态分区、个人参照断口、身体电量单色环；笔触只读该指标的 `InraChartStyle`，数值、断口、阈值和比较不随画法改变。不要拿它做无定义的“完成百分比” |
| `SummaryStatusRingModel`、`SummaryReferenceRingModel`、`SummaryLevelRingModel` | `SummaryRingModel.swift` | 环形组件的纯逻辑：恢复/Form 分区、个人近 7 日参照（至少 3 个有效日）、身体电量范围；修改须跑 Summary ring tests 与设计检查 |
| `TrendLineChart`、`TrendSleepChart`、`CapsuleTrendChart`、`TrainingLoadChart` | `RecoveryViews.swift`、`CapacityView.swift` 等 | 趋势与训练负荷图表；复用交互读数、缺测和样式规则 |
| `ChartScrubReadout` | `ChartInteraction.swift` | 图表拖动读数浮层；透明降级由组件负责 |
| `RideAppleCard`、`RideZoneChartCard`、`RideZoneCapsuleChart`、`RideMultiSeriesCurveChart`、`RideZoneDurationBar` | `TrainingView.swift` | 骑行单次记录详情的卡壳、分区与多序列图；不用于设置/普通说明 |
| `RideSummaryCard`、`RecentHealthWorkoutCard`、`AppleWorkoutDetailView` 的既有卡 | `TrainingView.swift`、`ModuleDetailViews.swift` | 记录入口与现有详情；改版时需要按 P3/P4 重新审阅，不能固化为通用卡 |

## 5. 明确属于 Debt 的区域

以下“页面组合”尚未达到 v1.0 的页面契约。保留运行、可以局部修 bug，但**不是新界面的设计参考**：

- 摘要里部分仍以旧 hero + 数据行堆叠的指标详情；需要按统一 P2 阅读顺序逐页审计；
- 运动主入口目前的近期、类型、预览、历史、编辑、同步混排；
- 体能页仍独立作为一级入口，页面内部也待并入派生分析层级；
- Coach 相关页面的产品任务与页面结构尚未正式设计，现有功能实现不能当样板；
- “我的”页只有部分资料/状态改版，连接、权限、外观、AI、数据管理仍未统一；
- 历史页新建的本地筛选控件、胶囊、状态卡是否是长期通用组件尚未评审，暂留该领域，不先复制到别页；
- 摘要模块旧实现中的尺寸说明与 4×1 仪表用法早于“格数→信息量”契约：现有 4×1 仍只给仪表，部分 2 格 Web 草案曾塞入短趋势；新实现必须按 PAGE-CONTRACTS §2.1，不能把旧尺寸行为当标准；
- 大量 `Color(red:)` / `Color(hex:)` 等旧字面色值及页面内几何常量是 token 债务。检查器只封顶现有量，禁止新写。

**重要：** Debt 不是说这些文件里的专业逻辑、图表算法或无障碍处理无效；只是其页面组织/视觉写法不能自动升级为规范。

## 6. Pending · 等待产品确认

- 底部导航是否改为三栏，以及体能具体放运动还是摘要；
- Coach 成为情境入口、可固定入口，还是其他位置；
- 各领域新术语、指标显示名和最终导航名称；
- 新版 Coach 页型 P7 的具体样稿。

这些内容尚未写入代码或规范硬约束。如果确认，先更新 [DECISIONS.md](DECISIONS.md)，再作为正式模板实现。

## 7. 机器可检查的约定

- `scripts/ci/design_standard_manifest.json` 保存规范文档、批准组件/入口的路径与名称；
- `scripts/ci/check_design_standard.py` 验证文件存在、目录中的批准符号在源码中存在、AGENTS 入口仍引用规范；
- 同时统计排除权威 token 文件后的原始字面色值与原始固定字号用量，不得超过清单中的 **legacy debt budget**。新 UI 不应增加债务；确需新增正式颜色时，应先进入 token 文件并记录决策，而不是直接抬高功能页预算；
- 机器检查不判断布局是否好看、信息是否重复或用户是否看得懂。这些由页面契约的交付单、真机截图和用户确认负责。
