# M5 / 教练与数据桥 · 第一阶段进度

> 日期：2026-12-24  
> 分支：`main`（阶段合并 `420ed37` 入教练/AI/桥；`291376b` 入自动化测试与恢复周时长修正）  
> 状态：**三项前置功能已交付，官方 phase2 构建通过，验收结论见 [M5-RESULT.md](M5-RESULT.md)（通过，带非阻塞遗留）**；下面保留进度明细与后续增强清单

## 这一阶段已经落地的能力

### 1. 设置 → 接入 AI

- `AIConnection.swift`：DeepSeek / OpenAI / OpenAI 兼容预设；Base URL、模型、隐私范围内的健康摘要开关；通用 `/chat/completions` 客户端。
- `AISettingsView.swift`：服务商、服务地址、模型、API Key；保存并启用、测试连接、清除配置。
- API Key 存 Keychain（`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`），不写 UserDefaults。
- 教练聊天只发送最近 12 条消息；默认发训练摘要、FTP、CTL/ATL/TSB、最近骑行和近期课表。健康摘要只有用户打开开关才发送。
- **未完成**：没有用真实用户 API Key 验证成功响应；目前只验证了设置页渲染、空 Key 的校验分支与编译。

### 2. 可开关的教练页（首发骑行）

- 底部导航新增 `教练`，已有安装通过迁移默认加入；仍可在设置里关闭或调整顺序。
- `CoachModels.swift`：CoachProfile、长期周计划、课表、强度类型、阶段、训练周、状态存档。
- `CoachPlanEngine`：本地确定性排课，不依赖 LLM。按训练日、每周总分钟数、目标日期、可选 CTL 起点生成基础 / 强化 / 巅峰 / 减量 / 恢复周和训练日；最后一个训练日安排长距离；支持从目标比赛日期倒推。FTP 参数目前只作为档案/展示和区间基准，尚未计算具体瓦数处方。
- `CoachViews.swift`：教练首页从真实数据读 FTP、CTL、ATL、TSB、恢复分；今日训练、月历、选中日课表、完成骑行、周计划卡、AI 对话入口、教练档案/课表编辑、计划替换确认。
- 真机已验证：完整 Coach 页渲染；生成 4 周有氧计划；日历未来课表圆点；教练档案推入编辑页。空白的根因是多个 SwiftUI presentation 修饰组合；最终改为 `NavigationLink` 推入、页内二次确认。
- **未完成**：没有自动根据执行反馈重排课表；档案改动后需要手动更新计划；没有逐瓦特课表步骤。
- **自动化测试发现的修正**：`test-m5-network-clients.swift` 检查恢复周训练时长确实下降时发现原引擎只把强度改为恢复骑、仍保留基础周总分钟数；现已对 recovery 周应用 0.75 的时长系数，避免“恢复周看起来仍一样长”。

### 3. 设置 → 关联应用（连接 / 数据流分离）

- `BridgeModels.swift`：`BridgeEndpoint`（Inra 本机 + 9 个平台）、`BridgeDataKind`（骑行活动、教练课表、健康摘要）、`BridgeFlow`（来源 / 去向 / 数据类型 / 启用 / 最近运行）；UserDefaults 持久化。
- `BridgeDeliveryStore`：按记录键幂等；成功后才写已发送。失败不标记，重复运行不会重复上传。
- `AppConnectionsView.swift`：连接中心说明“连接是账号，数据流才是桥”；数据流列表可开关、运行、左滑删除；可新建任意来源/去向/类型组合。连接列表区分 Apple/iGPSPORT 的现有导入、Intervals.icu、训练平台、来源与社区去向。
- Intervals.icu 连接页：API Key（Keychain）+ Athlete ID（留空用 0 自动探测）；“测试并保存连接”；断开。测试通过后才保存有效 identity。
- `IntervalsICU.swift` 直接连接 `https://intervals.icu/api/v1`，使用官方 `API_KEY` Basic 认证；包含活动 FIT multipart 上传、计划课表 POST events、读取未来 WORKOUT events 的客户端实现。
- `BridgeRunner.swift`：
  - **已实现** Inra → Intervals.icu 活动：从本机原始 FIT 读取并上传，每批至多 20 条，外部键 `inra-ride-<id>`；
  - **已实现** Inra → Intervals.icu 课表：将 CoachWorkout 转为 ICU 的 workout builder description（热身 + 主段 + 整理），`external_id` 固定为 `inra-workout-<uuid>`；
  - **已实现** Intervals.icu → Inra 课表：拉取过去 7 天到未来 56 天的 WORKOUT 事件，按 `source == Intervals.icu · eventID` 去重更新，导入 CoachStore.calendar；
  - **未实现** 其它来源/去向：运行时明确提示“还没有接入”，不会假装成功。
- **文件路径 fallback（v0.2）**：
  - `InraAppModel.importExternalFit(from:sourceLabel:)`：接收系统文件选择器的 FIT，按 SHA-256 去重，保存原始字节和完整解析结果，source 记为 `file-<来源>`；不覆盖 iGPSPORT 现有数据。
  - 关联应用 →「导入 Garmin / COROS / 迈金 FIT 文件」：来源 Picker、系统 FIT 文件选择器、导入结果。真机已验证系统文件选择器能打开并列出 FIT 文件；为避免往用户骑行库写入测试数据，没有实际选择文件。
  - 关联应用 →「分享 FIT 文件到 Strava / Outbase」：列出最近 50 条骑行，每条都是原始 FIT 的 `ShareLink`。真机已验证系统分享面板收到文件 `igpsport-60713066`（FIT File · 150 KB），面板中可见 Outbase；没有点选发送到第三方，也没有伪造“已上传”。
  - 这些是官方导出/分享路径，不是 OAuth 直传；连接目录里 Strava / Outbase 直连仍标待接入。
- 真机验证：连接中心、空数据流、新建活动数据流并保存、无 API Key 时点击运行提示“请先在关联应用里连接 Intervals.icu”；打开 Intervals.icu 连接页并验证空 Key 错误提示。
- **未完成**：没有真实 Intervals.icu API Key，所以还没有用真实账号验证 `/profile`、FIT 上传、events 创建或读取；以上逻辑只通过编译、UI 与错误分支验证。Strava、Outbase、Garmin、COROS、迈金、TrainingPeaks 均未接入真实传输。

## 验证记录

### 自动化测试

- 永久 CI 步骤：`M5 network clients and coach plan tests`（`.github/workflows/m0-unsigned-ipa.yml`）。
- `scripts/ci/test-m5-network-clients.swift` 使用 `URLProtocol` mock 验证：
  - AI：DeepSeek / OpenAI 兼容 endpoint 归一化；Bearer 头；`stream=false`；system+user 消息顺序；响应 trim；401 error envelope；空回复错误；
  - Intervals.icu：Athlete ID 0 探测 `/profile`；`API_KEY` Basic 认证；multipart FIT 上传路径、query external_id/name、文件字节保留；
  - 课表上传：`WORKOUT`/`Ride`、无时区本地日期、`upsert=true`、external_id、热身/主段/整理描述；
  - 课表导入：过滤 NOTE / 非骑行事件、按描述估计时长/强度、来源 event ID；
  - 教练计划：4 周有氧计划周数/训练日约束、300 分钟分配、最后训练日耐力、恢复周只排恢复骑且总时长下降；赛事计划 7 周、峰值与减量阶段。
- macos-26 临时 smoke `51552510564`（commit `8601afe`）通过；临时 workflow 随后删除。
- 测试与恢复周修正已合并 main（merge commit `291376b`）；**官方完整 main run `51553816923` 通过**：xcode-27 构建 + M2 + M3 + M4 + **M5 network clients and coach plan tests** 全过（commit `a5d81af`，代码相对 `291376b` 只多文档更新）。

- xcode-27 CI `51541313460`：Coach 完整页修复后构建 + M2/M3/M4 测试通过（commit `4135021`；当前实现已继续前进）。
- macos-26 smoke `51541639977`：第一次 Coach 导航推入编译验证通过。
- xcode-27 CI `51545700098`：bridge 实现构建 + M2/M3/M4 测试通过（commit `93b52fa`）。
- macos-26 smoke `51545680033`：同一 bridge commit 构建通过。
- 已安装测试包：`.downloads/impactor/Inra-bridge-v1-signed.ipa`（来自 run `51545700098`）。
- xcode-27 CI `51548039345`：文件 bridge fallback 构建 + M2/M3/M4 测试通过（commit `17d2246`）。
- 已安装测试包：`.downloads/impactor/Inra-bridge-v2-signed.ipa`（来自 run `51548039345`）。
- **阶段合并 main**：merge commit `420ed37`（`--no-ff`，父提交 `986028d` 与 `e4f7afd`）。
- **官方主分支 CI `51549758429`**：构建 + M2/M3/M4 全过；已把该 run 的 unsigned artifact 签名、安装并启动确认，包名 `.downloads/impactor/Inra-m5-phase1-official-signed.ipa`。这是阶段里程碑构建，不代表 M5 全部完成。
- **官方主分支 CI `51553816923`**：构建 + M2/M3/M4/M5 全过；已把该 run 的 unsigned artifact 签名、安装并启动确认，包名 `.downloads/impactor/Inra-m5-phase2-official-signed.ipa`（`m5-phase2-official-launch.png`）。该包包含恢复周时长修正与永久 M5 自动化测试。
- 临时 macos-26 workflow 已从分支删除；最终分支提交 `da99260` 仅比被验证的 `93b52fa` 多删该 workflow 文件。
- 真机截图（`.downloads/ui-shots/`）：
  - `bridge-v1-hub.png`：连接 / 数据流 hub
  - `bridge-v1-flow-editor.png`、`bridge-v1-flow-saved.png`：新建并保存 Inra → Intervals.icu 活动数据流
  - `bridge-v1-run-no-connection.png`：未连接时运行被正确拒绝并显示原因
  - `bridge-v1-intervals-connection.png`、`bridge-v1-intervals-empty-key.png`：Intervals.icu 连接页和空 Key 校验
  - `bridge-v2-hub.png`：加入文件路径入口后的 hub
  - `bridge-v2-fit-import.png`、`bridge-v2-fit-picker.png`：FIT 文件导入页和系统文件选择器
  - `bridge-v2-fit-export.png`、`bridge-v2-fit-share-sheet.png`：原始 FIT 分享列表和系统分享面板（显示 Outbase）
  - `m5-ai-settings-device.png`：设置→接入 AI 真机页面（DeepSeek 默认服务地址/模型、Keychain 说明、健康摘要开关）
  - `m5-ai-settings-no-key.png`：未填 API Key 点击测试连接后的红色校验提示

## 后续增强（不属于本次验收阻塞）

1. 用真实 API Key 验证 Intervals.icu 连接、活动上传、课表上传与导入；根据真实响应修正字段/错误。
2. 完善 Intervals.icu 课表的双向冲突处理、重复事件 upsert 与手动同步入口；评估是否提供完整 workout steps 而非单主段近似。
3. 现有文件路径：Garmin / COROS / 迈金 FIT 导入、Strava / Outbase 系统分享导出；仍要做真实选择文件导入测试和 Strava OAuth / Outbase 官方直连评估，TrainingPeaks 文件路径待补。
4. AI 客户端请求体/鉴权/401/空回复已由 mock 自动化测试覆盖；仍需用户的真实 API Key 做一次真实成功/失败/超时验证。
5. 本阶段已跑官方 CI `51553816923`、签名安装 `Inra-m5-phase2-official-signed.ipa`、更新 VERSIONS/ROADMAP。剩余平台/真实凭据路径完成后再做整个 M5 的最终验收。
