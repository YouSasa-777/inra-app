# Inra M4 设计 token 与共享组件清单

> 验收快照：`9058dd5` · 2026-12-24  
> 这份清单记录 M4 收口时实际在代码里使用的值；部分间距仍是页面内常量，本文件先作为可审计的 token 清单，不等同于已经完成全局常量重构。

## 1. 颜色

| 角色 | Token / 来源 | 说明 |
| --- | --- | --- |
| 页面底色 | `Color.inraCanvas` / `Color.inraBackground` | Light `#F4F2F7`，Dark `#07060B` |
| 普通卡片 | `Color.inraCard` | Light `#FFFFFF`，Dark `#15131C` |
| 详情/模块卡 | `Color.inraModuleCard`、`Color.inraModuleStroke` | Light `#FFFFFF` / `#E5E5EA`，Dark `#050506` / `#2C2C2E` |
| 输入区/次级底 | `Color.inraField` | Light `#F3F0F7`，Dark `#211D2B` |
| 主文字 | `Color.inraText` | 系统 `.label`，随 Light / Dark 自动切换 |
| 次文字/三级文字 | `Color.inraSecondaryText`、`Color.inraTertiaryText` | 分别用于正文辅助与弱提示，不承担主结论 |
| 分隔线 | `Color.inraSeparator` | Light `#E5E5EA`，Dark `#2C2C2E` |
| 主题强调色 | `Color.inraAccent`、`Color.inraAccentSecondary` | 由 `InraThemeColor` 选择并持久化 |
| 模块色 | `InraModulePalette` | 恢复、身体电量、疲劳、步数等按数据含义取色 |
| 运动语义色 | 心率 `#EA4C2F`、功率 `#BDFD4F`、踏频 `#7BE3E4`、速度蓝、热量粉、RPE 紫 | 骑行详情与 Apple 风格指标网格使用 |
| 分区色 | `RideZonePalette` | 心率 5 色；功率 8 色，含 `sweetSpotGreen`；区间条按同一色序 |

原则：颜色先表示角色（主数据 / 比较项 / 状态 / 警告），不做纯装饰；主题色只从现有主题 token 派生。

## 2. 字体与数字

- `Font.inraSystem(size:weight:design:)`：M4 收口新增的统一入口。用 `UIFontMetrics(forTextStyle: .body)` 缩放固定字号，**上限 1.25×**，防止固定宽度的图表列在 AX XXXL 时溢出；标题、指标数字、图表标签均已切到此入口。
- 正文、脚注、caption 等继续使用系统语义字体（`.body` / `.footnote` / `.caption`），交给 Dynamic Type 原生缩放。
- 数值使用 `.monospacedDigit()`；大号圆体数字使用 `.rounded` 设计；正文标题使用系统默认设计。
- 页头标题在滚动时由 34pt 收拢到 19pt；M4 收口的 368 处固定字体均已转换为 `inraSystem`，另有 2 处原本已是系统 `.body` 语义样式。

## 3. 间距、圆角、层级

| 组件 | 实测值（来源） |
| --- | --- |
| 普通卡片 `InraCard` | padding 20pt，圆角 26pt 连续曲线，描边 0.6pt |
| Hero 卡 `InraHeroCard` | padding 22pt，圆角 30pt 连续曲线，氛围色两枚模糊圆 |
| 骑行详情卡 `RideAppleCard` | padding 20pt，圆角 24pt 连续曲线，卡底使用统一 `inraModuleCard` |
| 页头操作胶囊 | 高 38pt，圆角 22pt，`ultraThinMaterial`（透明降级见第 5 节） |
| 渐变按钮 | 圆角 16pt，纵向 padding 14pt |
| 页面内容节奏 | 以 18pt 作为主要 section 间距，卡片内部以 8–16pt 分组 |

## 4. 共享视觉组件

| 组件 | 职责 | 文件 |
| --- | --- | --- |
| `InraAmbientBackground` | 全页氛围背景、顶部辉光、自定义图片 | `Inra/DesignSystem.swift` |
| `InraAnimatedTopGlow` / `InraTopGlowBand` | 低帧率动态辉光；Reduce Motion 时静态 | `Inra/DesignSystem.swift` |
| `InraCard` / `InraHeroCard` | 普通内容卡 / 强调状态卡 | `Inra/DesignSystem.swift` |
| `InraSectionTitle` / `InraEyebrow` / `InraMetricCell` | 小节标题、眉题、指标格 | `Inra/DesignSystem.swift` |
| `InraPageScaffold` | 紧凑滚动页头、下拉刷新与顶部操作容器 | `Inra/InraPageScaffold.swift` |
| `InraFrostedGradientBackground` | 页头渐隐磨砂底，可切换不透明降级 | `Inra/InraPageScaffold.swift` |
| `InraGradientButtonStyle` | 主按钮按下反馈（Reduce Motion 时无过渡动画） | `Inra/DesignSystem.swift` |
| `InraTrustStrip` | 数据可信度 / 样本 / 来源条 | `Inra/ChartInteraction.swift` |
| `ChartScrubReadout` | 图表拖动读数浮层，材料背景带透明降级 | `Inra/ChartInteraction.swift` |
| `RideAppleCard` | 骑行详情统一卡壳，暴露 Apple 风格色与字号 | `Inra/TrainingView.swift` |
| `RideZoneChartCard` / `RideZoneCapsuleChart` | 速度 / 心率 / 功率分段胶囊、时间 / 路程轴、区间设置、时间占比条 | `Inra/TrainingView.swift` |
| `RideMultiSeriesCurveChart` / `RideZoneDurationBar` | 多指标同坐标曲线 / 区间时长条 | `Inra/TrainingView.swift` |
| `SummarySparkline` / `SummaryBodyBatteryDayChart` | 摘要趋势小图 / 全天电量胶囊与预测 | `Inra/SummaryModules.swift` |
| `TrendLineChart` / `TrendSleepChart` / `CapsuleTrendChart` / `TrainingLoadChart` | 详情趋势曲线与训练负荷图表，共享胶囊 / 普通曲线样式 | `Inra/RecoveryViews.swift`、`Inra/CapacityView.swift` |

## 5. 动效与无障碍降级

- **Reduce Motion**：顶部动态辉光切静态相片；页面新增 / 渐变按钮反馈 / 评分背景过渡 / 折叠展开等显式动画有静态分支。摘要布局拖拽的交互位移动画仍保留（拖拽反馈本身是操作所需）。
- **Reduce Transparency**：共享 `InraPageScaffold`、`ChartScrubReadout`、运动编辑胶囊、体能力顶栏按钮、摘要外观按钮、地图编辑底部操作条等 `ultraThinMaterial` 在开启后改为不透明卡片色（96%–97% 画布色）。
- **Dynamic Type**：`inraSystem` 缩放上限 1.25×；系统语义字体跟随原生 Dynamic Type。AX XXXL 启动参数真机抽查摘要与运动列表。
- **VoiceOver**：图表、分区行、时间占比、同步状态等主要控件有 accessibilityLabel / Value；拖动读数本身隐藏（避免重复读），由图表摘要值承担。

## 6. 图表样式 token

| 样式 | 默认 | 存储键模式 | 覆盖 |
| --- | --- | --- | --- |
| 胶囊曲线 / 普通曲线 | 胶囊曲线 | `inra.chart_style.v1.<key>` | 14 张曲线图独立选择，直达开关，不展开菜单 |
| 时间 / 路程横轴 | 时间 | `RideZonePreferences` | 速度 / 心率 / 功率三张区间图 |
| 区间时长条 | 各区间时间 / 全部区间时间 × 92pt | `RideZoneDurationBarLayout` | 三张区间图共用；无最小长度 |
| 甜区 S | 88–94% FTP | `RidePowerZoneLayout` | 功率 8 区；其他 iGPSPORT 边界保留 |
