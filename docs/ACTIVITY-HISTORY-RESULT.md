# 完整训练历史与按月归档

> 日期：2026-12-25  
> 主线提交：待最终真机验收后填写

## 用户要的结果

- 「运动 → 运动类型」里的「力量训练」「骑行」标题改成可点卡片；点开后能看到这一类**全部历史训练**，并像 iGPSPORT 一样按月份整理。
- 力量训练预览里的平均心率去掉「次/分」单位，只保留数值。
- 用户确认要**真正完整**的历史：骑行补齐 iGPSPORT 云端全部记录；力量训练读取 Apple 健康的全部历史，而不是只显示 Inra 已缓存的最近 42 天。

## 查到的根因

1. 运动类型标题只是不可点的 `HStack`，预览只取 `activitySportPreviewCount` 条，没有整类历史的导航页。
2. 力量训练预览的 `.heartRate` 固定拼接 ` 次/分`。
3. iGPSPORT 同步只读 `pageNo: 1`、`pageSize: 100`，且每次只导入前 10 条；第一页全部导入后直接返回「已是最新」，所以第二页以后永远不会被扫描。截图中的 Inra 本地只有 22 条骑行，而 iGPSPORT 总计 500+ 条。
4. 真机首版还暴露了服务端分页的真实行为：`pageSize=100` 时一次仍只返回约 20 行，而页偏移按 20 行前进；用 `totalRows/100` 算页数只会读完前 120 条。真机底部显示「共 510 条活动 · 本地 120 条」，与这个解释完全吻合。修复是把请求的 `pageSize` 改为真实上限 20，510 条需 1…26 共 26 页。
5. 修完分页后 Inra 能读到 510 条，但 iGPSPORT App「骑行」页仍显示 502 条；差 8 条、176.46 km、约 9.2 小时、5094 kcal。**先验证、后下结论**：公开客户端把 `exerciseType` 解释为运动类型（0/6 是骑行），但真机诊断显示本账号实际只有 `exerciseType` 0（455 条户外）和 1（55 条室内）；官方 App 的 12 月室内骑行和总计都包含 1，照搬 0/6 白名单会错删 55 条，已撤回这个假设。随后抓取 26 页原生列表原始行（510 个唯一 `rideId`）核对：`dataStatus=1` 500 条、`dataStatus=0` 2 条、`dataStatus=4` 8 条。**官方 App 总计 502 条 = 500 + 2；被排除的 8 条恰好全是 dataStatus 4，距离176.46 km、总秒数33227 又与差量完全吻合。** Inra 旧实现没读 `dataStatus`，把这 8 条未计入记录也导入了。没有查到 iGPSPORT 对 dataStatus 4 的公开文字定义，所以只按已核实的「不进入官方骑行合计/历史」口径排除，不擅自叫它删除或无效。
6. Apple 健康 `recentWorkouts()` 只查询最近 42 天、上限 120 条，平均心率只补前 24 条；没有全历史查询/缓存，旧训练的详情查找也只在 `recentWorkouts` 中搜索。

## 实现

- `ActivityHistoryMonthGrouping` / `ActivityHistoryTotals`：按本地日历年月分组、每月内按开始时间从新到旧、计算次数/时长/距离/热量；无距离时保留空值而不是伪造 0。
- 新增 `ActivitySportHistoryView`：顶部全部历史总览，下面每个月一张「月份 + 年月 + 月里程/时长」摘要，再列该月每条骑行或 Apple 健康训练卡；原训练卡仍可点进详情。
- 主运动页两类标题改成 `InraCard` + `NavigationLink`，显示该类全部本地记录数量；点开时自动加载缺失的历史。
- 力量训练平均心率改为纯数字（仅 `isStrengthTraining == true`）；其他 Apple 健康训练保留「次/分」，骑行卡不变。
- iGPSPORT 全历史：按 `totalRows` 和真实 20 行页上限计算页数并读取所有页；读取 `dataStatus`，只把与官方 App 骑行历史/合计一致的记录写入并显示（本账号排除了 dataStatus 4 的 8 条），同时清理旧导入器误存的行；与已保存 `sourceRideId` 去重后，逐条下载详情与 FIT 导入。每条成功写入 SQLite 就是断点，退出/取消后再次进入会跳过已保存记录继续。每 5 条刷新一次的进度，最终显示已保存的 iGPSPORT 条数；旧骑行不会自动写回 Apple 健康（仍只写最近 48 小时）。
- Apple 健康全历史：新的 `readAllActivityHistoryWorkouts()` 不限起始时间、无数量上限地读取全部非骑行、非 Inra 自己写入的 workout，并补平均心率。结果单独存入 `HealthWorkoutHistoryCacheStore`（UserDefaults v1），不改 `health.recentWorkouts`，避免旧记录污染最近负荷/恢复计算。旧训练详情查找改为从合并后的完整历史里取。
- 纯逻辑回归测试：`scripts/ci/test-activity-history.swift`，覆盖跨年月边界、月内排序、月度与总计时长/距离/热量、无可选指标不下结论为 0，以及 510 条需读 26 页、跨页去重、排除已导入 ID、按 dataStatus 保留 0/1 并排除 4 且找出待清理的行。

## 验收

待官方 xcode-27 CI 与真机验证结果填入。
