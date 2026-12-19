# Inra

一个只用于自用的 iOS 健康、训练与饮食应用。目前 **M1 已全部通过，下一步进入 M2（恢复 / HRV 基线 / 身体电量）**。

## 项目计划与验证记录

- [产品与开发路线图 v0.7](docs/ROADMAP.md)
- [M0 路线 C 验证记录](docs/M0-C-RUNBOOK.md)
- [M1 验收记录](docs/M1-RESULT.md)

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
- 私有仓库：`YouSasa-777/inra-app`（不公开源码或健康数据）。

## 当前内容

- `Inra/RootView.swift`：五标签根视图（今日 / 身体 / 运动 / 体能 / 我的），标签显示项可自定义并持久化。
- `Inra/TodayView.swift`、`BodyView.swift`、`TrainingView.swift`、`CapacityView.swift`、`SettingsView.swift`：正式界面与导航栏修改。
- `Inra/IGPSPORTClient.swift`、`FITParser.swift`、`Models.swift`、`InraAppModel.swift`：iGPSPORT 同步、Keychain、FIT 解析、训练区间配置和状态管理。
- `Inra/RideDatabase.swift`、`RideExporter.swift`、`RawRideView.swift`：SQLite 骑行/健康样本、原始浏览器、CSV/JSON 导出。
- `Inra/HealthSummaryService.swift`、`HealthKitSyncService.swift`、`HealthKitWriter.swift`：HealthKit 读取/锚定历史、完整写回。
- `Inra/HealthProbeView.swift`：M0 诊断探针（保留，不再作为首页）；`Inra/Inra.entitlements`：HealthKit entitlement。
- `.github/workflows/m0-unsigned-ipa.yml`、`scripts/ci/build-ios-unsigned.sh`：GitHub Actions `xcode-27` 云端编译未签名 IPA；Impactor 本地签名安装。
- `Inra/Assets.xcassets/AppIcon.appiconset/`：App 图标「04 Radiance」；设计源稿与对照见 [图标设计](design/icon-concepts/)。

## 下一步

1. 进入 M2：近期 HRV 水平（7 天有效样本 vs 60 天基线）、恢复程度、身体电量 v0。
2. 每日主观打卡（精力/疲劳/酸痛/压力）、7/30/90 天趋势、Light/Dark 验收。
3. 详细范围和验收见 [路线图 v0.7](docs/ROADMAP.md)。

> 安全提醒：构建机登录凭据、Apple ID 数据和下载的临时工具都只放在已被 `.gitignore` 忽略的本地目录（`.gh-config/`、`.downloads/`），不要提交到仓库。Apple ID 密码和双重验证码只在本机终端输入，不发给任何人。
