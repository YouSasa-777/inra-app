# Inra M3 验收记录

> 状态：**已完成，通过（带非阻塞遗留）** · 2026-12-22  
> 范围：可信、可读与全量交互（Trust 条、交互图表、本地规则洞察、授权覆盖与隐私地图、视觉审计）  
> 已安装构建：`e40af0c` · `Inra-m3-wording-signed.ipa`  
> 最新 CI 验证：`448908f` · run `50973980803`（M2 + M3 自动化测试通过）  
> 设备：iPhone 17（iOS 27.4 Beta）· Bundle `com.yousasa777.inra`

## 1. 结论

M3 的主要交付已落地并通过真机验证，可以进入 **M4 视觉系统 v2 × 身体 / 运动页重构**。  
状态是“通过，带非阻塞遗留”：报告里没有把未做的 VoiceOver / Dynamic Type 全量走查、摘要模块 Trust 化写成已完成。

已完成的核心：

- 统一 Trust 条覆盖 HRV / 静息心率 / 睡眠 / 恢复程度 / 身体电量 / 步数 / 晨间感受 / Apple 训练 / 训练负荷 / 骑行来源；
- 交互图表覆盖 HRV、静息心率、睡眠、摘要微图、身体电量全天图、训练负荷单序列与多序列；有日期、数值、基线差、选中标记、触觉与无障碍值；
- 摘要支持 7/14/30/90 天趋势范围切换，14 天新增并真机验证；
- 详情图表用方向锁定 UIKit 手势，纵向滚动不再被图表吞掉；
- 本地规则洞察 v1：规则、证据、规则版本、每日 1 条 / 滚动 7 天 3 条的展示预算；新增加 CI 自动化测试；
- 健康数据访问页说明实际覆盖、读取 / 写回清单、本机去向和权限排查；
- M3 视觉审计与措辞规范落盘，并直接修掉阶段文案、重复置信度 / 实验性标签、训练负荷的绝对化措辞。

## 2. 验收对照

| M3 验收项 | 结果 | 依据 |
| --- | --- | --- |
| 任一主图拖动读数、日期 / 值 / 基线关系 | **通过（摘要顶部身体电量卡有取舍，见 §4）** | HRV 30 天：11 月 30 日 43.7 ms，较基线 −7.5 ms；14 天：12 月 14 日 55.6 ms，+4.3 ms；身体电量已观测 91 / 100 @ 10:22、预测 58 / 100 @ 21:34；训练负荷疲劳 11 / 体能 5 @ 12 月 1 日；摘要 HRV 微图 47.5 ms，较基线 −3.8 ms |
| 7 / 14 / 30 / 90 范围可切换 | **通过** | `TrendRange` 新增 14；HRV 30→14 真机切换，图重绘为 14 个点并清空旧选区；同组件用于 RHR / 睡眠 / 身体趋势 |
| 主指标有来源、样本、缺失、置信 / 实验性 | **通过（主要详情页；摘要卡部分遗留）** | `InraTrustStrip` 在 HRV / RHR / 睡眠 hero 显示近 7 天有效日、基线 60 天、缺失；恢复 / 身体电量 / 步数 / 晨间 / Apple 训练 / 训练负荷 / 骑行来源均接入 |
| 图表缺测不补点、不连线 | **通过（代码 + 数据；未逐页造缺测）** | `TrendPoint.segment` 分组连线；`TrendLineChart` / `SummarySparkline` 只选择真实点；真实库缺测场景未通过清空数据库重演 |
| 图表 VoiceOver 值 / 提示 | **通过（代码 + 部分真机；逐控件走查遗留）** | 所有图表有 `accessibilityValue` / `accessibilityHint`，滚动提示已更新；尚未完整 VoiceOver 逐控件走查 |
| 图表不阻塞页面滚动 | **详情页通过；摘要微图 / 顶卡有取舍** | HRV 详情、体能页从图表区域起手纵向滚动真机通过；摘要顶部身体电量卡为滚动安全关闭摘要内拖动，详情仍可拖动 |
| 每条本地洞察可展开到数据与规则版本 | **通过** | 真机「今日一条 · HRV 高于个人基线」：近 7 天中位数 62.6 ms、60 天基线 51.3 ms、近期有效日 7、基线有效日 60、规则 `hrv-above-baseline.v1`、生成时间 12 月 22 日 12:27，仅保存在本机 |
| 本地规则阈值正确 | **通过（自动化）** | `scripts/ci/test-m3-insights.swift`：HRV below/above、睡眠 6h vs 7h、RHR +4 vs +3.9、high-risk 需要 history、recovery 40 / 80 与 confidence 门槛；CI run `50973980803` 全绿 |
| 每日 1 条、滚动 7 天最多 3 条 | **通过（自动化 + 代码路径）** | 测试用隔离 UserDefaults：day 1 / 2 / 3 依次选择 3 个不同规则，day 4 返回 nil，day 8 窗口滚出后允许重新出现；真机本地记录已写入 |
| 授权覆盖与隐私数据地图 | **通过（未授权状态未重演）** | 健康数据访问页真机显示 HRV 42.2 ms、静息 59、睡眠 10.2h、步数 1,625、最近训练力量训练；读取 / 写回 / 本机去向 / 权限排查完整；「暂无读数」说明无法区分未授权与无数据 |
| 一页一问与视觉审计 | **通过** | [M3-VISUAL-AUDIT.md](M3-VISUAL-AUDIT.md)；阶段文案 M1→M3、设置旧摘要收口、恢复 / 身体电量去重；M4 优先级清单已列 |
| 解释措辞不漏诊断口吻 | **通过（主要页面）** | [M3-WORDING.md](M3-WORDING.md)：负荷偏高 / 适宜 / 有余力 / 减量期；删除「最佳」「高风险」「疲劳已经退去」等；本地规则标题改「训练负荷偏高」 |
| Light / Dark、大字体、VoiceOver 全量可用 | **部分 / 遗留** | Light / Dark 与自定义主色在 M2 / 外观预设阶段验证；M3 主要在当前浅色 + 深色主背景；Dynamic Type、Reduce Motion、VoiceOver 逐页仍未完成 |
| 测试用例与真机截图 | **通过（M3 逻辑）+ 遗留（图表交互无自动化）** | M2 snapshot tests + M3 insight tests 通过；真机截图见 `.downloads/ui-shots/m3-*.png` 与 `docs/M3-PROGRESS.md` |

## 3. 真机验收记录

### 3.1 图表

- HRV 详情 `m3-hrv-trust.png`、`m3-hrv-14day-scrub.png`、`m3-uikit-hrv-scrub.png`；
- 摘要微图 `m3-summary-sparkline-scrub.png`、`m3-link-aware-sparkline.png`；
- 身体电量已观测 / 预测 `m3-bodybattery-scrub.png`、`m3-bodybattery-forecast-scrub.png`；
- 训练负荷单序列 / 双序列 `m3-trainingload-ramp-scrub.png`、`m3-trainingload-two-series-scrub.png`；
- 滚动修复 `m3-uikit-hrv-vertical-scroll.png`、`m3-uikit-lock-scroll-test.png`、`m3-final-scrollfix-after.png`。

### 3.2 Trust 条与洞察

- HRV hero Trust 条：Apple 健康、更新于 12 月 22 日 11:48、近 7 天 7/7 有效、基线 60 天有效、缺失无；
- 身体电量 hero：Inra 本机估算、实验性、置信度较可信、晨间起点 94、今日步数 1450（12:04 截图）；
- 恢复程度与训练负荷详情 Trust 条已真机打开（训练负荷：平衡、更新于 00:00、带 TSS 骑行 20 次、同步骑行 20 次、窗口 42 天）；
- 今日一条洞察与展开证据：`m3-insights-scroll1.png`、`m3-insight-expanded-scrolled.png`。

### 3.3 隐私与审计

- 数据访问页顶部 / 底部：`m3-health-coverage-top.png`、`m3-health-coverage-bottom.png`；
- 设置入口：`m3-settings-top.png`；
- 我的页脚注 M3：`m3-my-tab-stage.png`。

## 4. 非阻塞遗留

1. **摘要顶部 4×2 身体电量卡**：为了保留摘要纵向滚动，摘要内关闭拖动；详情页可拖动。若要在摘要恢复，需要替换 NavigationLink 的点击路由或做程序化导航取消。
2. **摘要微图**：为不触发卡片导航仍用 SwiftUI 拖动，纵向滑动若从很小的微图区域起手可能被捕获。
3. **摘要模块 Trust 化**：目前主要由模块徽标 / 既有状态词表达，没有每个模块统一的来源 / 样本 / 缺失行（M4 P1）。
4. **VoiceOver / Dynamic Type / Reduce Motion**：M3 新增了图表值、提示和洞察按钮语义，但未做逐页完整走查；M2 已记录的固定字号问题仍在。
5. **授权失败与空状态**：当前真实数据完整，未撤销 HealthKit 授权重演；页面文案与代码路径已覆盖。
6. **图表交互自动化**：方向锁定 UIKit 手势、浮层避让、摘要导航冲突没有单元测试 / UI 自动化；真机截图与人工验证为主。
7. **M3-2 文案**：本轮聚焦训练负荷与共享解释结构，其他详情页长解释仍待 M4 合并。

## 5. 自动化验证

CI workflow：`M0 - Build unsigned IPA`（`.github/workflows/m0-unsigned-ipa.yml`）。

- 构建：`scripts/ci/build-ios-unsigned.sh`；
- M2 snapshot tests：`scripts/ci/test-m2-snapshot.swift`；
- M3 insight tests：`scripts/ci/test-m3-insights.swift`，编译 `Inra/LocalInsights.swift` + 最小 App 类型替身；
- 最新手动运行：run `50973980803` @ `448908f`，build / M2 tests / M3 local insight rule and budget tests 全部通过；
- 最新安装：`e40af0c`（应用代码与 `448908f` 仅差测试 / workflow 文件）。

## 6. 关键文件与提交

- `Inra/ChartInteraction.swift`：Trust 条、读数浮层、最近点定位、方向锁定 UIKit 手势、触觉；
- `Inra/RecoveryViews.swift`：14 天范围、交互折线图 / 睡眠图；
- `Inra/SummaryModules.swift`：摘要微图 Canvas 时间轴、身体电量拖动；
- `Inra/CapacityView.swift`：训练负荷拖动与措辞；
- `Inra/ModuleDetailViews.swift`：HRV / RHR / 睡眠 / 恢复 / 身体电量 / 步数 / 晨间 / Apple 训练 / 训练负荷 Trust 条；
- `Inra/LocalInsights.swift`：规则引擎、洞察卡、预算存储；
- `Inra/HealthDataCoverageView.swift`：M3-5 数据访问页；
- `Inra/TrainingView.swift`：骑行来源 Trust 条；
- `docs/M3-PROGRESS.md`、`docs/M3-WORDING.md`、`docs/M3-VISUAL-AUDIT.md`：过程、措辞与审计；
- `scripts/ci/test-m3-insights.swift`：M3 自动化测试。

关键提交：`75338ba`（第一批）、`7630a49`（身体电量 / 训练负荷）、`05f3027`（洞察 v1）、`531738d`（数据访问页）、`3c4770b`（审计与修正）、`e40af0c`（措辞）、`448908f`（M3 CI 测试）。

## 7. 下一步

M4：视觉系统 v2 × 身体 / 运动页重构。优先处理本文件的 §4 与 [M3-VISUAL-AUDIT.md](M3-VISUAL-AUDIT.md) 的 P0：把「今日一条」上移、读数浮层避让刻度、解决摘要身体电量卡的拖动 / 点击 / 滚动冲突，并开始真正的可访问性全量走查。
