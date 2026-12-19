# M0 · 路线 C 可行性验证记录

> 开始：2026-12-19  
> 目标：不用 Mac，验证“云端编译 → Windows 免费签名 → 真机 HealthKit 读取”。

## 已经准备好的（已提交到本地 git，commit `778ffd5`）

- `Inra/HealthProbeView.swift`：临时首页，作为 M0 探针；请求 HealthKit 读取授权并读取最近 90 天核心样本，包括骑行功率、踏频、速度。
- `Inra/Inra.entitlements`：只声明 `com.apple.developer.healthkit = true`，不包含后台投递或临床健康记录等额外能力。
- `.github/workflows/m0-unsigned-ipa.yml`：在 GitHub Actions 的 `macos-latest` 上编译未签名 IPA。
- `scripts/ci/build-ios-unsigned.sh`：`xcodebuild` 构建后，用 ad-hoc 签名把 HealthKit entitlement 放进占位签名，再打包 IPA。这样 Sideloadly 这类重签名工具才有机会读取并保留申请的能力。
- 工程设置：已加入 HealthKit 读取/写入用途说明，并指向 entitlements 文件。

## 本地静态验证结果

- `project.pbxproj` 可被 pbxproj 解析库读取，Inra 目标为 iOS 应用。
- 所有 Swift 源文件（包括探针）通过 tree-sitter Swift 语法树解析。
- workflow YAML 可解析；构建脚本已人工核对，同时已确认提交到 git 的脚本是 LF 行尾。
- **还没有在真实 macOS / Xcode 上编译过，也没有在 iPhone 上安装或运行过。**

## 当前阻塞项（按顺序）

1. **GitHub 登录**：`gh auth status` 显示未登录，Git Credential Manager 也没有 GitHub 账号。需要你执行一次 `gh auth login`，授权后才能创建私有仓库并触发 Actions 构建。不要把密码、验证码或 token 发到对话里。
2. **iPhone 连接**：目前没有检测到已连接的 iPhone（仅有 Apple HID 输入设备）。需要把 iPhone 17 用 USB 数据线接到这台 Windows、解锁并点“信任”，开发者模式已开启。
3. **Sideloadly 尚未安装**：需要你确认后，从官方站 `https://sideloadly.io/` 下载安装 Windows 版。当前机器有旧版 iTunes 12.10.11.2 / Apple Mobile Device Support 14.5，能否识别 iPhone 17（iOS 27.4 Beta）还要实测；可能要升级 Web 版 iTunes/iCloud 或装 Apple Devices。
4. **iPhone 上的 Apple ID 登录**：只能由你在 Sideloadly 界面里输入，不要发到对话里。

## 接下来按顺序做什么

1. 你先执行 `gh auth login` 并登录；助手随后创建 **私有** GitHub 仓库并推送当前 commit。
2. Actions 运行 `M0 - Build unsigned IPA`；若 C1 构建失败，修构建脚本或 runner/Xcode 版本，直到产出 IPA。
3. 安装并打开 Sideloadly；连接 iPhone 并信任电脑；把 IPA 拖入 Sideloadly；用免费 Apple ID 签名安装。
4. 在 iPhone 上信任开发者，打开 Inra M0 Probe：
   - 点“请求 HealthKit 读取授权”；
   - 若弹出 HealthKit 权限页并允许后能读取到真实样本，则 C3 通过；
   - 若不弹授权页、安装报 entitlement 错误或读取为空，则记录现象，C3 未通过。
5. 再签一次同一 bundle ID 的包，确认 App 容器里的数据是否保留（可先加一个本地测试标记或直接记录读取结果）。

## 结果记录

（待实测后填写：C1 云端编译、C2 签名安装/重签、C3 HealthKit 授权读取、C4 数据链盘点。）
