# Inra M2 验收记录

> 状态：**已完成，通过（带非阻塞遗留）** · 2026-12-22  
> 范围：M2 收口（快照、自动同步、真实数据、可访问性/性能关键路径）  
> 已安装构建：`11e8f63` · `Inra-m2-final-signed.ipa`  
> 设备：iPhone 17（iOS 27.4 Beta）· Bundle `com.yousasa777.inra`

## 1. 结论

M2 的核心验收项已通过，M2 收口完成，下一步进入 **M3 可信、可读与全量交互**。

通过的重点：

- 今日 Health 快照会先显示上次数据，不出现冷启动空屏；
- 冷启动和回前台都会自动同步（无需先下拉）；
- 下拉手动刷新仍然有效；
- 快照的步数与睡眠按日历日保护，不会把昨天的数据冒充今天；
- 真实设备数据库覆盖连续 14 天的 HRV / 静息心率 / 睡眠，未发现非有限值或重复 UUID；
- Light / Dark 主路径真机检查通过，并修好了“浅色设置 + 自定义深色背景文字看不清”的问题；
- 之前自定义背景图导致的滚动掉帧已修复（缓存、缩小、暂停流动光晕）。

## 2. 验收对照

| M2 验收项 | 结果 | 依据 |
| --- | --- | --- |
| 今日快照持久化、空读不白屏 | **通过** | `HealthSnapshotCacheStore` 持久化 `snapshot + updatedAt`；init 先恢复缓存；截图显示“更新于 …” |
| 快照按天清理、旧数据不冒充今日 | **通过（自动化测试）** | `clearingDayScopedValues()`、`fillingMissing(from:cachedAt:now:)`；CI 步骤 `M2 snapshot day-boundary tests` 全绿（见 §4） |
| 冷启动自动同步 | **通过** | 杀进程后启动；`updatedAt` 11:17:59 → 11:18:59，未下拉 |
| 回前台自动同步（带节流） | **通过** | 回桌面 >15 秒后再回 App；`updatedAt` 11:18:59 → 11:20:10 |
| 手动下拉刷新仍可用 | **通过** | 较长的下拉手势后 `updatedAt` 11:26:35 → 11:27:26 |
| 14 天真实数据、无断链/NaN/静默归零 | **通过** | 真机数据库 2026-12-09 至 12-22：HRV 14/14 天、静息心率 14/14 天、睡眠 14/14 天；非有限值 0、重复 UUID 0 |
| 同步失败保留旧数据 | **代码路径已审阅** | 异常分支保留 `health` 并设置 `healthIsShowingCachedSnapshot`；本轮未拉断网重演 |
| 缺数据 / 无权限 / 空状态 | **实现存在，真机未逐项重演** | 有对应文案与状态；因当前真实数据完整，未通过清空真实样本或撤销 HealthKit 授权制造故障 |
| Light / Dark | **通过** | Light 默认背景与 HRV、Dark 摘要真机截图；新增按背景亮度解析外观 |
| Dynamic Type 大字体 | **部分 / 遗留** | 关键页面不会白屏或崩溃；但大量数字和标题仍用固定字号（约 250 处 `.font(.system(size:))`），不会随系统字号放大 |
| VoiceOver | **部分 / 遗留** | 趋势图有 accessibility label，关键按钮有标签；未做逐控件 VoiceOver 真机走查 |
| 减少动态效果 | **部分 / 遗留** | 自定义顶部光晕与背景图在 Reduce Motion 下停止流动；未覆盖全部转场 |
| 主路径滚动性能 | **改善并通过关键路径** | 自定义背景图改为内存缓存 + 最长边缩到 1800px；有图时暂停 15fps→10fps 的流动动画（无图时 10fps） |
| M2 验收文档 | **通过** | 本文件；同时建立 `docs/VERSIONS.md` |

## 3. 真机验收记录

### 3.1 快照与自动同步

在构建 `11e8f63`（安装包 `Inra-m2-final-signed.ipa`）上：

1. **冷启动**
   - 杀进程后记录：`inra.health_snapshot_cache.v1.updatedAt = 11:17:59`
   - 直接 `dvt launch`，不下拉刷新
   - 1 秒后：`updatedAt = 11:18:59`，steps = 759，sleep ≈ 10.22 小时
2. **回前台**
   - 等超过 15 秒节流窗口，按 Home，再 `launch` 回 App
   - 回前台前：`updatedAt = 11:18:59`（后台期间不变）
   - 回前台后：`updatedAt = 11:20:10`
3. **手动刷新**
   - 摘要页向下长拖
   - 刷新前：`updatedAt = 11:26:35`
   - 成功后：`updatedAt = 11:27:26`

截图：`.downloads/ui-shots/m2-cold-launch-6s.png`

### 3.2 14 天真实数据

从真机拉取当前 SQLite（`.downloads/m2-acceptance/inra.sqlite3`，2026-12-22，15.4 MiB），按 Asia/Hong_Kong 的日历日统计 2026-12-09 → 2026-12-22：

| 指标 | 14 天内覆盖 | 14 天内样本数 | 非有限值 | 重复 UUID |
| --- | ---: | ---: | ---: | ---: |
| HRV SDNN | **14 / 14 天** | 14 天共 149 条（每天 6–12 条） | 0 | 0 |
| 静息心率 | **14 / 14 天** | 14 天共 14 条（每天 1 条） | 0 | 0 |
| 睡眠阶段 | **14 / 14 天** | 14 天共 399 段 | 0 | 0 |

同一数据库：

- 健康样本总量 3591 条；HRV 1063、静息心率 94、睡眠阶段 2434；
- 近 14 天骑行 7 条，每条 `duration_sec / distance_m / avg_power / tss` 都是有限值；
- 没有发现 NaN、Inf 或重复 UUID。

### 3.3 Light / Dark

- **Dark**：摘要与 HRV 详情正常（截图 `.downloads/ui-shots/ios-hrv-detail-final.png`）。
- **Light + 默认浅色背景**：摘要与 HRV 详情正常，文字为深色（`.downloads/ui-shots/m2-light-default-summary.png`、`m2-light-default-hrv.png`）。
- **Light 设置 + 自定义深色主色 #050506**：最初出现标题黑字压在深色渐变上、接近不可读。
  - 修复：`RootView` 现在根据自定义主色亮度和是否存在自定义图片，决定实际使用的颜色方案；
  - 验证：同样设置下摘要标题、日期、状态栏变为浅色文字（`.downloads/ui-shots/m2-light-with-dark-backdrop.png`）。
- 测试后恢复原始设置：`appearance = dark`，`main_color = #050506`，`image_token = ""`，并保留用户原有两个已开启运动（力量训练、骑行）。

### 3.4 性能

自定义图片之前的掉帧修复已在 M2 期间完成：

- 图片上传时一次性缩到最长边 1800px，JPEG 质量 0.84；
- 旧图片首次加载时也缩并写回；
- 解码图保存在内存，不再每次 body 刷新读盘；
- 有自定义图片时顶部光晕停止流动（保留静态），无图片时从 15fps 降到 10fps。

## 4. 自动化测试

新增 `scripts/ci/test-m2-snapshot.swift`，并在 GitHub Actions 中增加步骤 **M2 snapshot day-boundary tests**：

- 跨天后：昨天的 `stepsToday`、`sleepSeconds` 不得混入；
- 同一天：缺失的睡眠、静息心率、最近训练可从缓存补齐；
- 缓存加载：保留原始 `updatedAt`，过滤掉跨天的 steps/sleep；
- 只有 day-scoped 值的旧缓存：整个拒绝加载（不显示昨天步数当今天）；
- 新鲜值优先：当天新步数不会被旧缓存覆盖。

运行 `50962881056`（提交 `11e8f63`）：**构建通过 + M2 snapshot day-boundary tests 通过**。

## 5. 本轮新修复

1. **快照按天安全**
   - `HealthSnapshot.clearingDayScopedValues()`；
   - `fillingMissing(from:cachedAt:now:)` 只在缓存为同一天时沿用 `stepsToday`、`sleepSeconds`；
   - `HealthSnapshotCacheStore.load(now:)` 在跨天时丢弃 day-scoped 字段，且保留原始 `updatedAt`；
   - 不再把昨天的步数/睡眠显示成今天的。
2. **浅色模式 + 深色自定义背景的对比度**
   - `RootView` 解析实际颜色方案：有自定义图片或主色为深色时使用 dark chrome；自定义浅色时使用 light chrome；没有自定义背景时按原外观设置。
3. **CI 回归测试**
   - 上面的 snapshot day-boundary tests。

## 6. 已知遗留（不阻塞进入 M3）

- **Dynamic Type 全量适配未完成**：当前大量固定字号。优先迁移摘要与所有二级详情页，再处理设置页；归入 M4-6 / M10-2。
- **VoiceOver 未逐控件走查**：已有图表摘要 label 和主要按钮标签；需要真机 VoiceOver 逐页验收。
- **Reduce Motion 只覆盖连续光晕和背景**：其余转场需在视觉系统阶段统一审计。
- **故障状态未重新制造**：本轮没有撤销 HealthKit 权限、清空 14 天真实数据或断网；缺数据/无权限/同步失败分支仅为代码审阅通过。
- **自定义主题色对比度保护未收口**：例如深红主题色用于小字可能对比不足；当前已把关系句改回主文字色，后续在 M4 设计 token 阶段做自动对比度护栏。
- **M2 期间的功能变更需要写进路线图**：身体页已移除、当前底部为四个标签，运动页已重构；文档同步见 `ROADMAP.md` / `README.md` 更新。

## 7. 关键文件

- `Inra/Models.swift`：HealthSnapshot、HealthSnapshotCacheStore、跨天清理与合并
- `Inra/InraAppModel.swift`：init 缓存恢复、bootstrap、refreshOnAppActivation、refreshHealth、快照保存
- `Inra/RootView.swift`：背景亮度解析外观
- `Inra/InraAppearance.swift`、`Inra/DesignSystem.swift`：背景图缓存、主题材质、Reduce Motion
- `scripts/ci/test-m2-snapshot.swift`、`.github/workflows/m0-unsigned-ipa.yml`
- `docs/M2-RESULT.md`、`docs/VERSIONS.md`

## 8. 进入 M3 前确认

- M2 核心结果已记录；可开始 M3-1 Trust 条与来源、M3-3 全量交互图表。
- M3 不建议重新打开 M2 功能范围；上述无障碍遗留按设计系统阶段集中处理。
