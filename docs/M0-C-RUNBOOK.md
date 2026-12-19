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
- **C2 Windows 安装：Sideloadly 报告 100%。** 安装前把 iTunes 从 12.10.11.2 更新为 Apple 官网 Web 版 12.13.12.3 后，Sideloadly v0.80 识别到 iPhone 17（27.4）@USB。Sideloadly 记录：应用名 Inra，bundle ID `com.example.inra.5HL9PS2GHZ`，Team ID `5HL9PS2GHZ`，有效期记录为 7 天，无错误。自定义 entitlements 是 Sideloadly 的 Patreon 功能，未使用；依赖 IPA 内 ad-hoc 占位签名的 HealthKit entitlement。
- **C3 HealthKit 真机验证：待用户在 iPhone 上打开 Inra 并确认授权弹窗/读取结果。**
- 登录：GitHub CLI 的配置放在工作区 `.gh-config/`（已 gitignore），使用 `GH_CONFIG_DIR=D:\43 - Inra\.gh-config`。
- 本地 git 已关联私有仓库 `origin`：`https://github.com/YouSasa-777/inra-app`。

## 本地静态验证结果

- `project.pbxproj` 可被 pbxproj 解析库读取，Inra 目标为 iOS 应用。
- 所有 Swift 源文件（包括探针）通过 tree-sitter Swift 语法树解析。
- workflow YAML 可解析；构建脚本已人工核对，同时已确认提交到 git 的脚本是 LF 行尾。
- C1 已在真实 macOS runner / Xcode 上成功编译；实际 HealthKit 行为仍待 C3 真机确认。

## 下一步（C3）

1. 在 iPhone 上找到 Inra；若提示“未受信任的开发者”，到“设置 → 通用 → VPN 与设备管理”信任对应证书。
2. 打开 Inra M0 Probe，点“请求 HealthKit 读取授权”。
3. 若系统弹出 HealthKit 权限页，全部允许，再点“读取最近 90 天样本”检查实际读数；若不弹权限页或读取全部为空，则 C3 未通过，记录现象后切换 A/B 备选。
4. C3 通过后，再签一次同一 bundle ID 的包，确认 App 容器里的数据是否保留。

## 结果记录

- C1：通过（run 50452819288）。
- C2：已通过 Sideloadly 安装（见上）；重签/数据保留待验证。
- C3：待真机确认。
- C4：按更正后的数据流改为“iGPSPORT → Inra → Apple 健康”，待 C3 后重新设计并验证。
