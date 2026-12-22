# Inra M3 进度记录

> 状态：**进行中** · 开始于 2026-12-22（早于基准窗口 12-28）  
> 目标：可信、可读与全量交互  
> 当前已安装构建：`75338ba` · `Inra-m3-trust-charts-signed.ipa`

## 已完成的第一批

### M3-3（第一批）：交互图表底层 + 折线/睡眠图

- `TrendRange` 新增 **14 天**；HRV / 静息心率 / 睡眠与身体趋势页的范围现在为 7 / 14 / 30 / 90 天；
- `TrendLineChart`（HRV、静息心率及身体趋势页）支持：
  - 在图表上按住拖动选择最近的真实数据点；
  - 顶部浮动读数：日期、数值、与基线差值；
  - 竖向虚线、高亮数据点；
  - 切换到其他数据点时触发 `UISelectionFeedbackGenerator`；
  - 切换时间范围后清空读数；
  - `accessibilityValue` 读出当前选中点的日期、数值和基线差；
- `TrendSleepChart` 支持同样的拖动选择、日期/睡眠时长读数和选中柱高亮；
- 缺测点不补点、不连线；拖动只选择真实存在的点；
- 公共读取组件与拖动定位函数在 `Inra/ChartInteraction.swift`。

真机验证：

- HRV 30 天图拖动到 **11 月 30 日**：读数 `43.7 ms`，`较 60 天基线 -7.5 ms`；
- 切到 14 天后图重绘为 14 个数据点，之前选中的读数清空；
- 14 天图再次拖动到 **12 月 14 日**：读数 `55.6 ms`，`较 60 天基线 +4.3 ms`；
- 截图：`.downloads/ui-shots/m3-hrv-trust.png`、`m3-hrv-14day-scrub.png`。

### M3-1（第一批）：Trust 条

- 新增公共组件 `InraTrustStrip`：来源、更新时间、覆盖/样本、缺失、快照/实验性徽标；
- HRV / 静息心率 / 睡眠共用详情页已接入：
  - 来源：Apple 健康；
  - 更新于：实际样本时间；
  - 近 7 天有效天数 / 基线有效天数 / 缺失天数；
  - 快照显示时显示「含快照值」。
- Trust 条替换了原来的「来自 APPLE 健康」重复行；
- HRV 在快照状态下仍标出快照，不把旧读数冒充实时读数。

截图：`.downloads/ui-shots/m3-hrv-trust.png`

### 验证

- GitHub Actions run：构建通过 + M2 snapshot day-boundary tests 通过；
- 真机 iPhone 17 / iOS 27.4 Beta；
- 测试后恢复用户的浅色设置、深色主色、原模块颜色和运动设置；
- 当前只验证了 HRV 主图和 14 天切换；静息心率、睡眠和身体趋势页共用同一组件，待逐页截图确认。

## 还没做（M3 继续）

### M3-3 剩余

- 摘要内 4×2 宽趋势卡内的 `SummarySparkline` 拖动读数；
- 摘要模块卡内的微图是否支持轻量拖动（要处理与整卡点击/长按编辑的手势冲突）；
- `SummaryBodyBatteryDayChart` 的全天图拖动：看某个时间点的身体电量、实线/虚线区分；
- `TrainingLoadChart`（体能 / 疲劳 / 状态，42 天）拖动读数与多序列值；
- 统一把 7/14/30/90 及 42 天的范围选择扩展到所有适用的图表；
- 逐页检查缺测日、单点、空数据、VoiceOver 读法与触觉反馈。

### M3-1 / M3-2 剩余

- Trust 条迁移到恢复程度、身体电量、疲劳/训练负荷/状态、步数、晨间感受、Apple 训练、骑行详情；
- 摘要各模块也显示统一的来源/样本/更新时间/置信度结构；
- 每个主数字配“是什么 / 为什么 / 有多确定 / 然后呢”的短解释卡；
- 去掉重复解释和不准确的绝对化说法。

### M3-4 / M3-5 / M3-6

- 本地规则洞察 v1（每天最多 1 条、每周最多 3 条、可展开依据）；
- 授权覆盖与隐私数据地图；
- 一屏一问与视觉审计（为 M4 列清单）；
- 逐页测试用例与截图；M3 验收文档。

## 关键文件

- `Inra/ChartInteraction.swift`：`InraTrustStrip`、`ChartScrubReadout`、最近数据点定位、触觉辅助
- `Inra/RecoveryViews.swift`：`TrendRange`、`TrendLineChart`、`TrendSleepChart`
- `Inra/ModuleDetailViews.swift`：HRV / 静息心率 / 睡眠详情页与 Trust 条
- `Inra.xcodeproj/project.pbxproj`：新文件注册
