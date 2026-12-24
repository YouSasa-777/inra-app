# M5 前置功能验收记录

> 日期：2026-12-24  
> 验收范围：三项前置功能（AI 设置、可开关骑行教练页、关联应用/数据流与 Intervals.icu 课表双向）  
> 结论：**通过（带非阻塞遗留）**

## 1. 验收结果

| 目标 | 结果 | 已交付能力 | 非阻塞遗留 |
| --- | --- | --- | --- |
| 设置 → 接入 AI | 通过 | DeepSeek / OpenAI / 自定义 OpenAI 兼容服务；Base URL、模型、API Key 存 Keychain；测试连接、保存并启用、清除配置；健康摘要显式开关；教练聊天使用同一配置并把失败显示给用户 | 没有用户的真实 API Key，因此没有做真实服务成功/失败/超时实测；已用 URLProtocol mock 自动化测试覆盖正常响应、Bearer、请求体、401 与空回复 |
| 可开关的骑行教练页 | 通过 | 底部导航新增教练并保留可开关迁移；教练档案；本地确定性周期计划；今日训练；月历；课表增删改；周计划卡；AI 对话入口；FTP/CTL/ATL/TSB/恢复数据反馈；计划更新二次确认 | 不做 LLM 数学或自动医疗判断；目前恢复周已降时长，但尚未按执行后的训练完成度自动重写后续计划；训练结构是区间/目的说明而非逐瓦特完整 step |
| 设置 → 关联应用 | 通过（以文件路径覆盖可用范围） | 连接与数据流分离；数据流持久化、开关、运行与运行结果；幂等交付记录；Intervals.icu API Key 连接、FIT 活动上传、教练课表上传、ICU 课表读取并去重导入；Garmin/COROS/迈金 FIT 文件导入；Strava/Outbase 原始 FIT 系统分享导出 | 真实 Intervals.icu 账号的 profile/上传/导入未用真实 Key 实测（请求/解析/鉴权路径已 mock 测试）；Intervals.icu 课表导出是热身/主段/整理的 builder 近似，不是逐 step 编辑；Strava/Outbase 为原始 FIT 分享而非 OAuth 直传；Garmin/COROS/迈金为文件导入非官方云 API；TrainingPeaks 文件路径未补 |

“通过”指本目标要求的功能入口、数据路径、错误路径、本地持久化和真机可用性已完成并验证；上表右列是后续增强或需要真实用户凭据才能补齐的遗留，不阻塞本阶段验收。

## 2. 构建与安装证据

- 官方 main CI：`51553816923`
  - xcode-27 构建通过
  - M2 snapshot / M3 insights / M4 body battery / 新增 M5 network clients and coach plan tests 全通过
  - 代码对应 `a5d81af`（后续 docs-only commit 不改变二进制）
- 签名官方包：`.downloads/impactor/Inra-m5-phase2-official-signed.ipa`
- 真机安装并启动确认：摘要页正常显示（`m5-phase2-official-launch.png`）
- 先前阶段官方包：`.downloads/impactor/Inra-m5-phase1-official-signed.ipa`（`420ed37`）

## 3. 自动化验证

- 永久测试文件：`scripts/ci/test-m5-network-clients.swift`
- 永久 workflow 步骤：`.github/workflows/m0-unsigned-ipa.yml` → `M5 network clients and coach plan tests`
- 独立 macos-26 验证：`51552510564` 通过
- 正式 main 验证：`51553816923` 中该步骤通过

覆盖：

- AI endpoint 归一化、Bearer 头、system + user 消息、`stream=false`、正常响应 trim、401 错误 envelope、空回复；
- Intervals.icu `/athlete/0/profile`、`API_KEY` Basic 认证、FIT multipart 上传参数与字节保留；
- ICU event 上传字段、无时区本地日期、upsert、external_id、workout builder 描述；
- ICU 课表读取、NOTE/非骑行过滤、按描述估计时长/强度与 event ID 来源；
- 本地计划周数、训练日、300 分钟预算、最后训练日耐力、恢复周全恢复骑且体积下降、赛事峰值/减量阶段。

测试发现并修复：恢复周原先只改强度不降时长；计划引擎现对 recovery 周应用 ×0.75 时长系数。修复已包含在官方包中。

## 4. 真机验证证据

- Coach 完整页渲染、生成计划、日历课表、档案编辑：`coach-v1-full-fixed.png`、`coach-v1-plan-generated.png`、`coach-v1-profile-editor.png`
- 关联应用连接中心、新建并保存数据流、无连接时运行提示：`bridge-v1-hub.png`、`bridge-v1-flow-editor.png`、`bridge-v1-flow-saved.png`、`bridge-v1-run-no-connection.png`
- Intervals.icu 连接页、空 Key 校验：`bridge-v1-intervals-connection.png`、`bridge-v1-intervals-empty-key.png`
- Garmin/COROS/迈金 FIT 文件选择器与 Strava/Outbase 原始 FIT 系统分享面板：`bridge-v2-hub.png`、`bridge-v2-fit-import.png`、`bridge-v2-fit-picker.png`、`bridge-v2-fit-export.png`、`bridge-v2-fit-share-sheet.png`
- 设置 → 接入 AI 真机页、空 Key 校验：`m5-ai-settings-device.png`、`m5-ai-settings-no-key.png`
- 最新官方包启动：`m5-phase2-official-launch.png`

截图位于 `.downloads/ui-shots/`。

## 5. 后续增强（不属于本次验收阻塞）

1. 用户提供真实 AI / Intervals.icu API Key 后做 live 成功路径测试，并按真实响应修正。
2. Intervals.icu 详情：完整 workout steps、活动双向导入、增量/冲突与限流策略。
3. Strava OAuth 直传、Outbase 官方接口评估、Garmin/COROS/迈金官方云导入、TrainingPeaks 文件路径。
4. 教练页执行后自适应重排、完成度/主观反馈、详细功率处方、长期 AI 对话上下文策略。
