# Inra

一个只用于自用的 iOS 健康、训练与饮食应用。目前处于 **M0 真机验证收尾**，App 首页暂时是 HealthKit 探针（`HealthProbeView`）。

## 项目计划与验证记录

- [产品与开发路线图 v0.4](docs/ROADMAP.md)
- [M0 路线 C 验证记录](docs/M0-C-RUNBOOK.md)

## 当前已验证的事实

- 设备：iPhone 17（iOS 27.4 Beta）、Apple Watch Ultra 2。
- 构建：没有 Mac；GitHub Actions 的 macOS runner 负责编译未签名 IPA。
- 签名：**Impactor CLI（`plumesign`）** + 免费 Apple ID，每约 7 天重签。Sideloadly 免费重签会丢失 HealthKit entitlement，Inra 不使用它。
- 真机：已成功读到步数、心率、静息心率、HRV、活动能量、体重、三大营养素、睡眠、体能训练等 HealthKit 样本。
- Bundle ID：`com.yousasa777.inra`。
- 私有仓库：`YouSasa-777/inra-app`（不公开源码或健康数据）。

## 当前内容

- `Inra/InraApp.swift`：SwiftUI App 生命周期入口。
- `Inra/HealthProbeView.swift`：M0 临时首页；请求 HealthKit 读取授权并读取最近 90 天样本。
- `Inra/Inra.entitlements`：HealthKit entitlement 声明。
- `Inra/ContentView.swift`、`Inra/DeepSeekService.swift`：最早的 SwiftUI + DeepSeek 基础骨架，暂未接到正式首页，保留给后续 AI 教练模块。
- `.github/workflows/m0-unsigned-ipa.yml`、`scripts/ci/build-ios-unsigned.sh`：云端编译和占位 ad-hoc 签名，输出未签名 IPA。
- `Assets.xcassets`：占位的 App 图标与强调色资源目录。

## 下一步

1. 完成 M0 收尾：验证 Impactor 重签后本地数据保留；确定 iGPSPORT → Inra 的导入方式；验证 HealthKit 写回字段。
2. 进入 M1：数据底座（iGPSPORT FIT 导入、HealthKit 读写、去重、原始/规范存储）与第一条竖切片。
3. 详细范围、周期和待确认问题见 [路线图 v0.4](docs/ROADMAP.md)。

> 安全提醒：构建机登录凭据、Apple ID 数据和下载的临时工具都只放在已被 `.gitignore` 忽略的本地目录（`.gh-config/`、`.downloads/`），不要提交到仓库。Apple ID 密码和双重验证码只在本机终端输入，不发给任何人。
