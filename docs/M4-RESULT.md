# Inra M4 验收记录

> 状态：**已完成，通过验收（带非阻塞遗留）** · 2026-12-24  
> 验收代码：`9058dd5`（main）  
> 已安装正式包：`Inra-m4-final-official-signed.ipa`  
> 最终官方 CI：`51520559462`（构建 + M2 + M3 + M4 测试全过）  
> 设计 token 与组件清单：[M4-DESIGN-TOKENS.md](M4-DESIGN-TOKENS.md)  
> 过程记录：[M4-PROGRESS.md](M4-PROGRESS.md)、[VERSIONS.md](VERSIONS.md)

## 1. 结论

M4「视觉系统 v2 × 身体 / 运动页重构」的主体交付已经完成：统一了页面壳、卡片、颜色、字体入口和图表语言；身体 / 睡眠等二级页面按新标准迁移；运动模块与骑行详情完成 Apple Fitness 风格重构并上线；新增并真机验证了速度 / 心率 / 功率区间图、自定义区间、S 甜区、普通曲线渐变、外观图表样式开关和按时间占比的区间横条。

M4 收口轮又补了无障碍基础：全 App 固定字号接入 Dynamic Type 缩放入口（1.25× 上限）、主要显式动画遵守 Reduce Motion、所有 `ultraThinMaterial` 表面有 Reduce Transparency 不透明降级。剩余问题不阻塞 M5，明确列为非阻塞遗留。

## 2. M4 任务逐项核对

| 路线图任务 | 结果 | 交付 / 依据 |
| --- | --- | --- |
| **M4-1 视觉规范与设计 token** | **通过（清单化）** | `InraThemeColor` / 语义颜色 / `InraModulePalette` / `RideZonePalette`；`InraCard`、`InraHeroCard`、`InraPageScaffold`、`InraFrostedGradientBackground`、`InraSectionTitle`、`InraMetricCell`、`InraGradientButtonStyle`、`ChartScrubReadout`、`RideAppleCard` 等共享组件；本轮把 368 处 `.font(.system(size:…))` 统一为 `Font.inraSystem`，另有 2 处原本已是 `.body` 语义字体。详见 [M4-DESIGN-TOKENS.md](M4-DESIGN-TOKENS.md) |
| **M4-1a 灵动岛 / 实时活动感的视觉参考** | **预研吸收，不实现页面** | 黑色胶囊 / 紧凑实时卡 / 氛围模糊已作为参考吸收到顶部氛围、短胶囊指标、实时状态按钮与 RPE 耗能卡；没有把全 App 改成漂浮胶囊墙，也没有实现系统 Live Activity（按路线图仍属后续评估） |
| **M4-2 身体页重构** | **通过** | 摘要身体电量、HRV、静息心率、睡眠、恢复程度、步数、晨间感受、疲劳、训练负荷等模块迁移；身体电量样板、睡眠详情 Apple 阶段时间轴、移除二级页面分析卡、跨午夜电量曲线修复、摘要 / 详情短胶囊统一。过程见 `M4-PROGRESS.md` 第 1–9、14–17、24 批与 v1.4 收口 |
| **M4-3 运动页重构** | **通过** | 运动模块合并；骑行详情 Apple 风格 hero、核心指标、多指标同坐标曲线、解耦漂移、最佳功率、RPE / 耗能卡、Apple 风格区间胶囊图、分享长图、地图背景与可保存视角、顶部同步状态与幂等再同步。过程见第 10–11、18–24 批与 v1.2–v1.5 |
| **M4-4 其他页面统一** | **通过（主要页面）** | 摘要首页移除「今日一条」、设置 / 体能 / 原始记录 / 训练负荷设置收口、详情页卡片与标题统一、浅色 / 深色主题与自定义背景、Apple 风格色。逐页 before/after 与批次路径见 `M4-PROGRESS.md` |
| **M4-5 「探察」视觉预研** | **预研完成，未实现页面** | 结论：全幅氛围背景 + 黑色胶囊卡 + 小图表可复用现有 Canvas / `InraAnimatedTopGlow` 路线；动态效果必须沿用 Reduce Motion 静态版，玻璃不能降低对比度；原生实时卡 / 系统 Live Activity 需要独立 Widget 扩展与签名评估；正式页面按路线图留 M9 |
| **M4-6 可访问性与性能回归** | **通过（基础；遗留见 §5）** | `Font.inraSystem`（UIFontMetrics .body，上限 1.25×，AX XXXL 启动参数真机抽查摘要 / 运动列表）；主要显式动画接入 `accessibilityReduceMotion`（顶部动态辉光、按钮、窗口切换、评分背景、加载更多、指标展开、摘要恢复默认 / 拖拽卡过渡等）；7 处 `ultraThinMaterial` 表面接入 `accessibilityReduceTransparency` 不透明降级；真机正常包 + AX XXXL 启动参数均启动和截图成功；6 秒设备能量采样与静态预算见 §4 |

## 3. 验收 DoD 对照

| 路线图 DoD | 结论 | 证据 |
| --- | --- | --- |
| 五个主标签页和主要详情页使用同一套组件与视觉 token | **通过** | 摘要 / 运动 / 体能 / 我的 / 设置均走 `InraPageScaffold` 与统一卡片；骑行详情走 `RideAppleCard`、`RideDetailView` 共享色 / 字号；token 清单见 [M4-DESIGN-TOKENS.md](M4-DESIGN-TOKENS.md) |
| 身体页、运动页有「主结论 → 关键数据 → 详情」层级 | **通过** | 身体电量 / HRV / 睡眠 / 恢复等二级页按主状态卡 → 趋势 → 明细重排；运动页拆为本周 / 最近运动 / 运动类型；骑行详情 hero → Apple 指标 → RPE / 多图表 / 区间 / 数据来源 |
| Light / Dark、大字体、VoiceOver、降低透明度下无不可读内容 | **基础通过（非全量）** | Light / Dark 与自定义背景在 M4 多批真机确认；默认字号与 AX XXXL 的摘要 / 运动列表截图通过；Dynamic Type 采用 1.25× 防溢出上限，未做逐页大字体 reflow 的页面仍在遗留；VoiceOver / Reduce Transparency 完成主要控件与共享表面，逐控件全量走查列入 M4-6 遗留 |
| 有 before/after 真机截图、token 清单和性能记录 | **通过（记录型）** | `M4-PROGRESS.md` 各批记录 before/after 截图路径与真机结果；本轮新增 token 清单与设备能量采样 / 静态预算（§4） |

## 4. 性能记录

**静态预算**

- 氛围背景动态辉光仅在 `InraAnimatedTopGlow` 使用 `TimelineView(.animation(minimumInterval: 1/10))`（10 fps 上限），不是每帧 60fps；Reduce Motion 直接切静态 `InraTopGlowBand`。
- 时间序列 / 趋势图使用 Canvas 绘制，不在 TimelineView 内按帧重算；骑行区间图固定 90 个桶，多指标图约 54 个窗口；本轮普通曲线渐变只增加描边 shading，不增加每帧数据扫描。
- 新图表样式选择是 `@AppStorage` 的 14 个独立键，不引入网络或后台刷新；区间横条长度用纯数组占比计算（O(区数)）。
- 当前可用环境为 Windows 主机，无法运行 Xcode Instruments / Core Animation FPS 仪表；真机性能结论仅用设备能量遥测 + 实际页面滚动 / 切换 smoke 作为参考，不冒充 FPS benchmark。

**真机采样**

- 设备：iPhone（UDID `00008150-000678423628401C`）；测试包 `Inra-m4-accessibility-cap125-test-signed.ipa`，正常字号启动后 6 秒 `developer dvt energy`。
- `m4-energy-sample.jsonl`：87 个样本，65 个空闲零样本，22 个非零样本；非零 `energy.cost` 约 6.36–342.38（中位数 152.26），CPU 最大值约 171.57。采样窗口包含启动 / 首次绘制，不是稳态帧率，不能直接对比其他版本。
- 真机正常字号和 AX XXXL 启动参数均启动成功并截图；AX XXXL 摘要页 `m4-accessibility-cap125-axxxl-summary.png`、运动页 `m4-accessibility-cap125-axxxl-activity.png` 见 `.downloads/ui-shots/`。

**待 M10 性能专项**

- 未记录逐帧 FPS、内存峰值、长期能耗、低保真设备大面积模糊的性能预算；按路线图 M10-1 继续专项测试。M4 不引入新的连续动画 / 每帧计算，作为非阻塞遗留接受。

## 5. 非阻塞遗留

1. **Dynamic Type 为防溢出上限 1.25×**：系统字号再大时不会无限放大；逐页大字体 reflow（卡片高度、固定列宽、图表刻度）未全量完成。当前 AX XXXL 摘要 / 运动列表可读，但还不是无上限 Dynamic Type。
2. **VoiceOver 全量逐控件走查**未完成：主要图表 / 区间行 / 同步状态 / 可信条有标签，仍保留「逐页全量控件」为后续可访问性专项（M4-6 / M10 终检）。
3. **Reduce Motion**：顶部动态辉光与主要显式过渡已静态化；摘要布局编辑器的拖拽位移动画仍保留（属于直接操作反馈），未做逐交互全量审计。
4. **性能**：只做了设备能量采样与静态复杂度预算，未完成 Instruments 性能基线。
5. **M4-5** 只做预研结论，不实现探察页面或系统 Live Activity（按路线图留 M9 / 后续）。
6. 用户已确认不需要「下拉手势进入地图」；当前可靠入口是顶部按钮与地图图标，此项目标已按用户决定移除，不算阻塞。

## 6. 真机与自动化证据

- 自动化：官方 CI `51520559462`（构建 + M2 snapshot / M3 insight / M4 body battery 测试）；详细历史见 [VERSIONS.md](VERSIONS.md)。
- 重点真机截图（均在 `.downloads/ui-shots/`）：
  - 身体电量：`gradient-battery-sweetspot-summary.png`（短胶囊）、`m4-accessibility-cap125-axxxl-summary.png`（AX XXXL）
  - 骑行区间：`zone-duration-bars-speed.png`、`zone-duration-bars-heart.png`、`zone-duration-bars-power.png`
  - 曲线样式：`chart-style-toggle-page.png`、`chart-style-toggle-off.png`
  - 渐变曲线：`gradient-zone-chart-view.png`、`gradient-summary-hrv-line-crop.png`
  - 甜区：`sweet-spot-power-list.png`
  - 耗能 / RPE：`m4-effort-card-aligned-final.png`、`m4-mask-state-recheck.png`
- 本轮无障碍冒烟：真机正常字号 `m4-accessibility-default-summary.png`；AX XXXL 通过启动参数 `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL` 启动并截图；1.45× 初版出现摘要标题截断后降到 1.25× 复测，标题完整。

## 7. 结论与下一步

M4 主体目标、真机验证和文档收口完成，可作为「通过（带非阻塞遗留）」里程碑关闭。上述遗留不阻塞进入 **M5 骑行专业分析 1.0**；Dynamic Type 全量 reflow、VoiceOver 逐控件、Instruments 性能预算和 M4-5 页面化留给后续专项 / M9 / M10，不把未做写成已完成。
