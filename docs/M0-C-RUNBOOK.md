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
- **C 路线后续：** 已下载并核对开源 Impactor（`bitxeno/PlumeImpactor` v2.7.1-patch.19 的 Windows 可执行文件，SHA-256 与 GitHub 资产摘要一致）作为下一个签名工具候选；它宣称会从二进制收集并向 Apple 申请 entitlements。是否运行和登录由用户确认。如果它也拿不到 HealthKit，则停止在 C 路线，转 A/B 备选。
- 登录：GitHub CLI 的配置放在工作区 `.gh-config/`（已 gitignore），使用 `GH_CONFIG_DIR=D:\43 - Inra\.gh-config`。
- 本地 git 已关联私有仓库 `origin`：`https://github.com/YouSasa-777/inra-app`。

## 本地静态验证结果

- `project.pbxproj` 可被 pbxproj 解析库读取，Inra 目标为 iOS 应用。
- 所有 Swift 源文件（包括探针）通过 tree-sitter Swift 语法树解析。
- workflow YAML 可解析；构建脚本已人工核对，同时已确认提交到 git 的脚本是 LF 行尾。
- C1 已在真实 macOS runner / Xcode 上成功编译；实际 HealthKit 行为仍待 C3 真机确认。

## 下一步（C3 后续）

1. 在用户确认后，运行已下载的 Impactor，用它登录免费 Apple ID 并签名安装同一个 `Inra-M0-unsigned.ipa`。Impactor 需要从二进制读取 HealthKit entitlement 并向 Apple 申请。不要把 Apple ID 密码或验证码发到对话里。
2. 安装后在新 App 里再次请求 HealthKit 授权并读取样本；若弹出授权页且能读到数值，则 C3 通过，再验证重签数据保留；若仍是缺少 entitlement 或无法注册，则 C 路线失败，转 A/B 备选。

## 结果记录

- C1：通过（run 50452819288）。
- C2：已通过 Sideloadly 安装（见上）；但签名未包含 HealthKit entitlement。
- C3：失败——`Missing com.apple.developer.healthkit entitlement.`（免费 Apple ID + Sideloadly v0.80 默认重签）。待尝试 Impactor。
- C4：按更正后的数据流改为“iGPSPORT → Inra → Apple 健康”，待 C3 后重新设计并验证。
