# Inra

一个只用于自用的健康、训练与饮食应用（先做 iOS，后续 Android）。**M0 / M1 / M2 / M3 已完成并通过验收（M3 于 2026-12-22 收口，带非阻塞遗留）。** M4 的设计 token、字体入口、部分页面迁移与视觉基础设施已完成；这不等同于全 App 已统一，旧页面债务与后续改版见设计语言 v1.0。

## 项目计划与验证记录

- [Inra 设计语言 v1.0（新界面必读：规范、页面契约、组件目录、交付单）](docs/design/README.md)
- [产品与开发路线图 v0.9（2026-12-21 产品方向与周期重排）](docs/ROADMAP.md)
- [v0.8 路线图（已归档）](docs/archive/ROADMAP-v0.8.md)
- [2026-12 竞品调研：Apple 健康 / 健身 / Garmin Connect / Intervals.icu / Riduck](docs/COMPETITIVE-RESEARCH-2026-12.md)
- [UI Skill 调研与 Inra 设计方向](docs/DESIGN-STUDY-2026-12.md)
- [UI 方向原型：5 个可点击方案（A 静默仪表 / B 瑞士格纸 / C 极光模块 / D 清晨留白 / E 夜间表盘）](design/ui-variants-2026-12/README.md)
- [Inra 网页版预览：1×1 数值 / 2×4 趋势 / 长按编辑](inra-web/README.md)
- [已归档路线图 v0.7](docs/archive/ROADMAP-v0.7.md)
- [M0 路线 C 验证记录](docs/M0-C-RUNBOOK.md)
- [M1 验收记录](docs/M1-RESULT.md)
- [M2 验收记录](docs/M2-RESULT.md)
- [M3 验收记录](docs/M3-RESULT.md)
- [M3 进度记录](docs/M3-PROGRESS.md)
- [M3 解释与措辞规范](docs/M3-WORDING.md)
- [M3 视觉审计](docs/M3-VISUAL-AUDIT.md)
- [M4 进度记录](docs/M4-PROGRESS.md)
- [安装构建 / 版本记录](docs/VERSIONS.md)
- [二级页面设计规范 v0.2](docs/SECONDARY-PAGES-DESIGN.md)

## 当前已验证的事实

- 设备：iPhone 17（iOS 27.4 Beta）、Apple Watch Ultra 2。
- 构建：没有 Mac；GitHub Actions 的 macOS runner 负责编译未签名 IPA。
- 签名：**Impactor CLI（`plumesign`）** + 免费 Apple ID，每约 7 天重签。Sideloadly 免费重签会丢失 HealthKit entitlement，Inra 不使用它。
- 真机：HealthKit 读写授权正常；Impactor 重签后本地启动次数 1→2，数据保留。
- iGPSPORT 国内站：自动登录、活动列表、详情和原始 FIT 下载已验证；FIT 逐段解析（功率、心率、踏频、速度、距离、海拔、温度、GPS）与本地 SQLite/原始文件保存已实现；每次同步最新 10 条新骑行。
- HealthKit 写回：单个骑行 workout + 心率、功率、踏频、速度、逐段距离、活动能量、爬升/下降元数据；按 FIT 计时器写入 pause/resume events，体能训练时间正确（30:02，经过时间 32:20）；卡路里 227 kcal；心率 5 区 / 功率 7 区用 iGPSPORT 配置写入；本地 UUID 映射，替换旧记录不会重复。
- HealthKit 历史读取：首次回补最近 90 天；真机缓存 **HRV 1037 条、静息心率 91 条、睡眠阶段 2356 段**；每类型独立锚点、增量更新、删除跟踪、来源保留。
- 已知 Apple 侧限制：侧载开发版在 Fitness 中不显示 App 图标（主屏幕/健康 App 正常）；第三方室内骑行在 Fitness 中不显示地图背景（室外类型实验已撤销，保持真实室内类型）。真实户外 GPS 路线写入代码在位但尚无户外样本验证。
- Bundle ID：`com.yousasa777.inra`。
- 仓库：`YouSasa-777/inra-app`（Public；源码与文档中的健康示例数值均公开可见）。

## 当前内容

- `Inra/RootView.swift`：四标签根视图（摘要 / 运动 / 体能 / 我的；2026-12-22 已移除身体页），标签显示项可自定义并持久化。
- `Inra/SummaryView.swift`、`SummaryModules.swift`、`SummaryLayoutEditorView.swift`：模块化摘要、长按布局编辑、独立模块详情入口。
- `Inra/RecoveryEngine.swift`、`RecoveryViews.swift`、`ModuleDetailViews.swift`：恢复 / 疲劳 / 身体电量 / HRV / 静息心率 / 睡眠等指标与各自详情页。
- `Inra/TrainingView.swift`、`CapacityView.swift`、`SettingsView.swift`：正式界面与导航栏修改；运动页已改为可编辑的「近期运动 / 运动类型」，身体页不再路由。
- `Inra/IGPSPORTClient.swift`、`FITParser.swift`、`Models.swift`、`InraAppModel.swift`：iGPSPORT 同步、Keychain、FIT 解析、训练区间配置和状态管理。
- `Inra/RideDatabase.swift`、`RideExporter.swift`、`RawRideView.swift`：SQLite 骑行/健康样本、原始浏览器、CSV/JSON 导出。
- `Inra/HealthSummaryService.swift`、`HealthKitSyncService.swift`、`HealthKitWriter.swift`：HealthKit 读取/锚定历史、完整写回。
- `Inra/HealthProbeView.swift`：M0 诊断探针（保留，不再作为首页）；`Inra/Inra.entitlements`：HealthKit entitlement。
- `.github/workflows/m0-unsigned-ipa.yml`、`scripts/ci/build-ios-unsigned.sh`：GitHub Actions `xcode-27` 云端编译未签名 IPA；Impactor 本地签名安装。
- `Inra/Assets.xcassets/`：默认与备选 App 图标、主题色资源；设计源稿与对照见 [图标设计](design/icon-concepts/)。
- `Inra/InraPageScaffold.swift`、`InraAppearance.swift`、`AppearanceSettingsViews.swift`、`AppearancePresets.swift`：滚动联动标题、无缝磨砂顶部、外观与主题设置；5 个官方外观预设，支持把当前显示模式 / 主题色 / 模块色 / 背景（含自定义图片）保存为个人预设并一键应用。

## 下一步

1. **M3 可信、可读与全量交互**：来源/样本/置信度统一组件、解释卡、所有曲线统一交互（拖动读数/范围切换）、规则洞察、HealthKit 授权范围提示。
2. 之后按 v0.9 推进 **M4 视觉系统 v2 → M5 骑行专业分析 → M6 数据联通（Garmin/迈金/华为/小米）→ M7 力量 → M8 饮食 → M9 AI 与「探察」→ M10 个人 1.0 → M11 Android → M12 皮肤与主题系统**。
3. M2 的非阻塞遗留（Dynamic Type 全量适配、VoiceOver 逐控件走查、Reduce Motion 全量转场等）记录在 [M2-RESULT](docs/M2-RESULT.md)，在 M4 / M10 处理。
4. 详细范围和验收见 [路线图 v0.9](docs/ROADMAP.md)；为什么重排见 [竞品调研](docs/COMPETITIVE-RESEARCH-2026-12.md) 与 [v0.8 归档](docs/archive/ROADMAP-v0.8.md)。

> 安全提醒：构建机登录凭据、Apple ID 数据和下载的临时工具都只放在已被 `.gitignore` 忽略的本地目录（`.gh-config/`、`.downloads/`），不要提交到仓库。Apple ID 密码和双重验证码只在本机终端输入，不发给任何人。
