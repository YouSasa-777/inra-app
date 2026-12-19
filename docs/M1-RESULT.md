# Inra M1 验收记录

> 状态：**通过** · 2026-12-19  
> 范围：数据底座 + 第一条竖切片（第 3–6 周）

## 验收结果

| M1 验收项 | 结果 | 真机／实测依据 |
| --- | --- | --- |
| iGPSPORT 国内站自动同步 | 通过 | 账号登录 → 活动列表 → 详情 → 下载原始 FIT；按 rideId 去重，每次同步最新 10 条新骑行 |
| 自写 FIT 解析 | 通过 | 解析 session / lap / record；7,227 条的老样本与 1,802 条的当日样本均成功 |
| 本地原始／规范存储 | 通过 | 原始 FIT 落盘 + SQLite `rides` 表保存汇总、逐段记录 JSON、计圈 JSON、文件 SHA-256 |
| HealthKit 读取与 90 天回补 | 通过 | 真机缓存 **HRV 1037 条、静息心率 91 条、睡眠阶段 2356 段** |
| 锚定增量与删除跟踪 | 通过 | 每类型独立 `HKQueryAnchor`；`HKAnchoredObjectQuery` 返回的新增与删除分别 upsert / delete；UUID 唯一键去重 |
| HealthKit 完整写回 | 通过 | `HKWorkoutBuilder` 写入 workout 并关联心率、功率、踏频、速度、逐段距离、活动能量、爬升/下降元数据 |
| 训练时间正确 | 通过 | FIT `start / stop / stop_all` 计时事件 → HealthKit pause/resume workout events；Apple Fitness 显示体能训练时间 **30:02**、经过时间 **32:20** |
| 卡路里正确 | 通过 | 按实际踩踏时间切分活动能量样本；Apple Fitness 显示动态／总卡路里 **227 kcal**，与 iGPSPORT 一致 |
| 心率／功率区间 | 通过 | 从 iGPSPORT `UserIntervalInfo` 读取当前心率模式与区间表，写入 HealthKit 27 `HKWorkoutZoneConfiguration`：5 个心率区、7 个功率区 |
| 防重复写回 | 通过 | 本地保存 workout UUID；重写时先删除 Inra 之前写入的 workout 及关联样本，再写入新记录；Apple Watch／其他 App 样本不动 |
| 原始浏览器与导出 | 通过 | 逐段浏览（每次加载 300 条）、CSV、JSON 导出到系统分享面板 |
| 界面与导航 | 通过 | 五标签：今日／身体／运动／体能／我的；今日深色「内在天气」主卡；我的 → 设置 → 导航栏修改，可开关并持久化（「我的」固定显示，至少保留一个内容标签） |

## 真机发现与修复记录

1. **体能训练时间被算成经过时间**：最初只写 start/end，HealthKit 将暂停时间算入训练时长。改为解析 FIT 计时器事件，写 pause/resume events 后，30:02 与 32:20 正确区分。
2. **卡路里被按有效时间折减**：整段活动能量样本覆盖了暂停区间，HealthKit 把 227 kcal 折算成约 210 kcal。改为按实际活跃区间拆分能量样本，总和恢复 227 kcal。
3. **心率／功率区间缺失**：iGPSPORT FIT 只存 time-in-zone，不含边界。改为登录时读取 `UserIntervalInfo`，按账号的 `heartRateComputeMode` 选心率区间表并缓存；写入 Apple HealthKit 27 workout zones。
4. **App 图标（Apple Fitness 内）**：移除 `HKMetadataKeyWorkoutBrandName`、补齐全部 AppIcon 尺寸后仍为空。确认是 Fitness 对侧载／开发签名版本的显示限制，主屏幕和健康 App 图标正常；没有公开 API 可设置 workout 缩略图。
5. **室内骑行地图背景**：Fitness 对第三方室内骑行不渲染地图。尝试过单点 `HKWorkoutRoute`（保存成功但 Fitness 不显示）以及用户同意的“户外骑行”分类实验（Fitness 仍显示室内单车）；均无效，已全部撤销，恢复真实室内类型且不再请求定位。Apple 的 HealthKit 团队也说明没有公开 API 可写／读室内训练位置。
6. **真实户外路线**：多 GPS 点路线写回代码已在位（挂到 workout builder 的 route builder 自动完成，不再手动 finish），但没有户外样本做真机验证。

## 已知延后项（不阻塞 M1）

- 手动 FIT 文件导入后备（当前主链为 iGPSPORT 自动同步；私有接口失效时按用户选择只走 Intervals.icu 输入桥）
- 后台定时同步（当前为打开／刷新时同步）
- Apple Watch 同时段骑行的汇总去重（当前骑行汇总只来自 iGPSPORT；做 CTL/ATL/TSB 汇总前落实）
- 真实户外航线的 GPS 写回真机验证

## 主要实现文件

- `Inra/IGPSPORTClient.swift`、`FITParser.swift`、`InraAppModel.swift`
- `Inra/RideDatabase.swift`、`RideExporter.swift`、`RawRideView.swift`
- `Inra/HealthSummaryService.swift`、`HealthKitSyncService.swift`、`HealthKitWriter.swift`
- `Inra/RootView.swift`、`TodayView.swift`、`BodyView.swift`、`TrainingView.swift`、`CapacityView.swift`、`SettingsView.swift`
- `.github/workflows/m0-unsigned-ipa.yml`（runner 改为 `xcode-27`，以使用 HealthKit 27 workout zones）
