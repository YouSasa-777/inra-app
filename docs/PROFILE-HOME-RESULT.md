# 「我的」页改版 · 健康与运动优先

> 日期：2026-12-24  
> 范围：把 Web 概念稿 02 移植到原生 SwiftUI，并作为正式 main 构建安装验证  
> 结论：**已上线到 main 正式构建（`Inra-profile-home-official-signed.ipa`）**

## 改了什么

### 从“骑行展示页”改为“人的主页”

原来的「我的」是 iGPSPORT 账号卡 + 设置入口。新版按以下顺序呈现：

1. **我是谁**：圆形渐变头像、昵称、签名、身份胶囊「保持运动」和本周活动次数。
2. **健康与活动**：本周活动次数、活跃时长、昨夜睡眠。三项是跨运动通用指标，不使用骑行次数、累计骑行里程或 FTP 作为默认首页数据。
3. **运动档案**：运动偏好、当前目标、每周活动、运动经验。运动偏好默认根据近期记录推断，也可以手动选跑步、骑行、力量与体能、步行与徒步、游泳、综合运动。
4. **设置**：外观、导航栏、关联应用、接入 AI、Apple 健康与隐私仍是原有真实入口；iGPSPORT 的立即同步/退出账号等操作保留在右上角「全部设置」里，继续可用。

### 个人资料真的可编辑、可保存

- 新增 `UserProfile`（UserDefaults key `inra.user.profile.v1`），包含：
  - `displayName` 昵称
  - `bio` 签名
  - `avatarTheme` 头像渐变：湖水蓝 / 霞光粉 / 暮光紫
  - `primarySport` 主要运动（默认自动）
  - `personalGoal` 自定义当前目标（可选）
  - `weeklyActivityGoal` 自定义每周活动目标（可选）
  - `experience` 运动经验：刚刚起步 / 规律运动 / 长期保持
- 点头像小笔或「编辑资料」进入原生编辑页；保存后首页立刻反映，重新启动后仍保留。
- 头像使用渐变底 + 名字首字，不上传、不读相册；编辑页明确说明这一点。
- 默认昵称是 `昊阳`，默认头像为湖水蓝渐变（可在编辑页修改）。

### 页面数据从哪来

- **本周活动次数**：本周内本机骑行记录 + Apple 健康里非骑行、非 Inra 写回的近期锻炼，合并计数，避免重复算骑行。真机截图时为 4 次。
- **活跃时长**：同一批记录的移动/锻炼秒数求和，以分钟显示。真机截图时为 210 分钟。
- **昨夜睡眠**：优先 `model.recovery.lastNightSleepSeconds`，其次 `model.health.sleepSeconds`，显示 h 一位小数；真机截图时为 4.3 h（真实设备当时读取到的值）。
- **运动偏好（自动）**：近 42 天本机骑行次数 vs Apple 健康其他锻炼的类型分布，归一成跑步/骑行/力量与体能/游泳/步行与徒步；没有记录显示「综合运动」。当手动选择非自动时以用户选择为准，对应的 SF Symbol 也随偏好变化。
- **当前目标**：优先个人资料的自定义目标；否则若已生成教练计划沿用教练目标；没有计划时显示「保持规律运动」。
- **每周活动**：优先自定义；否则已生成教练计划时显示训练日数与分钟数；没有计划时显示「按自己的节奏」。
- **运动经验**：用户个人资料选择，默认「规律运动」。

### 导航与旧入口

- 新页面顶部右侧加入设置快捷入口（放在页面内容 overlay 中，已验证可点击），会打开原有 `AppSettingsView`。
- 原 `AppSettingsView` 新增「账号与同步」区：iGPSPORT 状态、立即同步、退出；未连接时给去摘要连接的入口。此前旧「我的」上的同步/退出能力没有丢失。
- 旧 `SettingsView` 已由 `ProfileHomeView.swift` 中新的 `SettingsView` 替代；旧 account card 实现已移除，`AppSettingsView` 继续保留。
- `SettingsView.swift` 中其它设置页（AppSettingsView / AppSettingsRow / NavigationBarSettingsView）保留。

## 文件

- 新增 `Inra/UserProfile.swift`：用户资料模型、持久化、头像视图。
- 新增 `Inra/ProfileHomeView.swift`：新的「我的」页、健康活动卡、运动档案、设置列表、编辑页。
- 修改 `Inra/SettingsView.swift`：移除旧 account card 版「我的」；在完整设置中加入 iGPSPORT 账号与同步区；阶段标签改为 M5。
- 修改 `Inra.xcodeproj/project.pbxproj`：注册两个新 Swift 文件。

## 构建与设备验证

- 测试 xcode-27 CI：`51561118538`（commit `6631777`，运动图标跟随运动偏好修复）通过；macos-26 smoke `51560205933` 曾通过首版编译。
- 第一阶段合并后官方 main CI：`51562301437`（`0501310`）通过。
- **最终官方 main CI：`51563440153`（`493f746`）**：xcode-27 构建 + M2 + M3 + M4 + M5 tests 全部通过。
- 最终官方签名包：`.downloads/impactor/Inra-profile-home-official-signed.ipa`（由 `51563440153` 的 unsigned artifact 签名并安装）。
- 真机确认：
  - 新版「我的」正常显示：头像「昊」、昵称「昊阳」、签名、健康与活动 4 次 / 210 分钟 / 4.3 h、运动偏好骑行（图标同步为自行车）、当前目标提升有氧、每周活动 4 天·300 分钟、运动经验规律运动。
  - 头像小笔进入「编辑资料」，昵称/签名带明确字段标签；三个头像色；主要运动、经验、目标和周目标字段；点击霞光粉并保存，首页头像即时变粉紫；再次改回湖水蓝，确认可逆并持久化。
  - 右上角设置按钮打开完整「设置」，看到 iGPSPORT 国内站、立即同步、退出 iGPSPORT。
- 截图（`.downloads/ui-shots/`）：
  - `profile-home-final-official.png`：最终版首页
  - `profile-home-official-edit.png`：编辑页（标签已显示）
  - `profile-home-edit-rose-preview.png`、`profile-home-rose-saved.png`：改头像色的即时预览与保存结果
  - `profile-home-final-settings-tap.png`：右上角进入完整设置，含 iGPSPORT 同步/退出
  - `profile-home-v1-scrolled.png`：滚动到设置与 footer（早期版本的外观，仅作布局参考；最终布局与它一致）

## 已知边界 / 后续

- 头像目前不是照片上传，用名字首字 + 可选渐变；相册头像可作为后续增强。
- “运动偏好自动”依赖 Apple 健康读到的其他运动与本机骑行；未授权或没有记录时显示「综合运动」，不会假定骑行。
- 初次默认昵称「昊阳」来自当前自用场景，可在编辑页修改（不是从 iGPSPORT 账号或 HealthKit 自动读取）。
- 这版仍不包含跑步/力量教练计划；它们会通过个人目标/周计划文本或未来专项计划出现，首页不会伪造这些数值。
- 中文/英文 UI 本地化、VoiceOver 全量逐控件走查和大字体逐页回归未在此轮逐项做。
