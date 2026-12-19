# M0 · 路线 C 可行性验证记录

> 开始：2026-12-19  
> 目标：不用 Mac，验证“云端编译 → Windows 免费签名 → 真机 HealthKit 读取”。

## 已准备好的

- `Inra/HealthProbeView.swift`：临时首页，作为 M0 探针；请求 HealthKit 读取授权并读取最近 90 天核心样本，包括骑行功率、踏频、速度。
- `Inra/Inra.entitlements`：只声明 `com.apple.developer.healthkit = true`，不包含后台投递或临床健康记录等额外能力。
- `.github/workflows/m0-unsigned-ipa.yml`：在 GitHub Actions 的 `macos-latest` 上编译未签名 IPA。
- `scripts/ci/build-ios-unsigned.sh`：`xcodebuild` 构建后，用 ad-hoc 签名把 HealthKit entitlement 放进占位签名，再打包 IPA。Sideloadly 这类重签名工具会读取已有签名里的申请能力。
- 工程设置：已加入 HealthKit 读取/写入用途说明，并指向 entitlements 文件。

## 2026-12-19 实测进度

- **C1 云端编译：通过。** 私有仓库 `YouSasa-777/inra-app` 的 `M0 - Build unsigned IPA` 运行成功（run 50452819288，约 22 秒），产物 `Inra-M0-unsigned.ipa` 已下载到 `.downloads/m0-ipa/`。IPA 内 `Info.plist` 含 HealthKit 读写用途说明，可执行文件中可见 `com.apple.developer.healthkit` entitlement。
- **C2 Windows 安装：Sideloadly 报告 100%。** 安装前把 iTunes 从 12.10.11.2 更新为 Apple 官网 Web 版 12.13.12.3 后，Sideloadly v0.80 识别到 iPhone 17（27.4）@USB。Sideloadly 记录：应用名 Inra，bundle ID `com.example.inra.5HL9PS2GHZ`，Team ID `5HL9PS2GHZ`，有效期记录为 7 天。自定义 entitlements 是 Sideloadly 的 Patreon 功能，未使用；实际安装后缺少 HealthKit entitlement（见 C3）。
- **C3 HealthKit 真机验证：失败（Sideloadly 免费签名路线）。** 在 iPhone 17 上打开 Inra M0 Probe（Bundle ID `com.example.inra.5HL9PS2GHZ`）后，点授权请求返回：`Missing com.apple.developer.healthkit entitlement.`，HealthKit 可用为“是”，但所有样本读取同样失败。Sideloadly 默认重签没有把占位签名里的 HealthKit entitlement 带入最终签名；它的自定义 entitlements 是 Patreon 功能，未使用。
- **改用 Impactor：成功。** 使用开源 Impactor（`bitxeno/PlumeImpactor` v2.7.1-patch.19，CLI `plumesign`）重新登录并签名；Impactor 从二进制读取 HealthKit entitlement，向 Apple 申请对应能力并安装。新的 bundle ID 为 `com.yousasa777.inra`，签名包内可见 `com.apple.developer.healthkit` 与 `com.apple.developer.healthkit.background-delivery`，并嵌入 `embedded.mobileprovision`。
- **C3 通过（Impactor 路线）。** iPhone 17（iOS 27.4 Beta）打开新安装的 Inra M0 Probe：HealthKit 权限页出现，授权后近 90 天读取成功。实际读数包括：步数 130、心率 95 次/分、静息心率 63 次/分、HRV（SDNN）45.9 ms、活动能量 7.8 kcal、体重 86.8 kg、蛋白质 92.1 g、碳水 105.3 g、脂肪 13.1 g、睡眠最近阶段为 REM、最近一次体能训练 39 分钟/约 210 kcal。骑行样本中可见踏频 134 rpm、速度 11.8 m/s，但距离 0 m、功率 0 W（数据本身如此，正式数据链需重做）。
- **iGPSPORT 国内站自动同步：本机验证通过。** 用国内站账号在隐藏输入窗口中登录（凭据只在被 gitignore 的 `.downloads/igpsport/session.json` 与本机内存中；输出不显示 token），私有接口成功完成登录 → 活动列表（5 条近期室内骑行）→ 活动详情 → 下载原始 FIT。最新活动 `rideId=60598929`（2026-12-18 15:50 本地时间结束），FIT 为 254287 字节、7,227 个 record；文件头为 FIT，manufacturer=igpsport。解析出的逐段字段：timestamp、distance、enhanced_speed/speed、enhanced_altitude/altitude、power、heart_rate、cadence、temperature；session 汇总显示骑行距离 57.73 km、计时 7227 s、平均功率 132 W、最大 576 W、标准化功率 131 W、平均心率 154、最高 177、平均踏频 86、热量 1134 kcal、TSS 78.6。该条为室内骑行（无 GPS 点）。已把工程实现方案更新为 iGPSPORT 私有接口自动同步 + 手动 FIT 后备；后备输入只接受 Intervals.icu（不用 Strava）。
- **HealthKit 写入探针：7/7 成功。** 新增「请求写入授权并保存测试骑行」：写入 60 秒室内骑行 workout 与心率/活动能量/距离/功率/踏频/速度测试样本，逐类型显示成功或系统错误；并显示本地启动次数以验证重签保留。云端构建 run 50456629858 通过，Impactor 已用同一 bundle ID `com.yousasa777.inra` 签名并覆盖安装。真机结果：心率、活动能量、骑行距离、骑行功率、骑行踏频、骑行速度、骑行 workout 全部写入成功。
- **重签数据保留：通过。** 重签前本地启动次数为 1；用 Impactor 对同一份 IPA、同一 bundle ID 重签并覆盖安装后再次打开，显示 2，说明 App 容器中的本地数据保留。
- 登录：GitHub CLI 的配置放在工作区 `.gh-config/`（已 gitignore），使用 `GH_CONFIG_DIR=D:\43 - Inra\.gh-config`。
- 本地 git 已关联私有仓库 `origin`：`https://github.com/YouSasa-777/inra-app`。

## 本地静态验证结果

- `project.pbxproj` 可被 pbxproj 解析库读取，Inra 目标为 iOS 应用。
- 所有 Swift 源文件（包括探针）通过 tree-sitter Swift 语法树解析。
- workflow YAML 可解析；构建脚本已人工核对，同时已确认提交到 git 的脚本是 LF 行尾。
- C1 已在真实 macOS runner / Xcode 上成功编译；C3 已在真机通过。

## 下一步（M1）

1. M0 已完成，C1–C4 与重签保留全部通过。
2. 进入 M1：iGPSPORT 自动同步与 FIT 解析、HealthKit 读取、用 `HKWorkoutBuilder` 将全部可写样本关联到同一个 workout（并验证路线写回）、本地原始/规范库、初版今日页/训练列表/原始数据浏览器与导出。
3. 固定签名路线：GitHub Actions 云端编译 → Impactor（`plumesign`）本地签名安装；Sideloadly 不再用于 Inra。

## 结果记录

- C1：通过（run 50452819288）。
- C2：Sideloadly 安装后缺 HealthKit entitlement（失败）；Impactor 签名并安装成功（通过）；重签覆盖后本地启动次数 1→2（保留通过）。
- C3：通过（Impactor，bundle ID `com.yousasa777.inra`）。
- C4：iGPSPORT 国内站自动登录/列表/详情/FIT 下载通过；HealthKit 写入探针 7/7 成功（心率、活动能量、骑行距离、功率、踏频、速度、workout）；重签保留通过。M0 完成。
