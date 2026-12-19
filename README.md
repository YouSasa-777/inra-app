# Inra

一个只用于自用的 iOS 健康、训练与饮食应用。目前 **M0 全部通过，进入 M1**；App 首页暂时仍是 HealthKit 探针（`HealthProbeView`），下一步替换为正式的数据底座和第一条竖切片。

## 项目计划与验证记录

- [产品与开发路线图 v0.6](docs/ROADMAP.md)
- [M0 路线 C 验证记录](docs/M0-C-RUNBOOK.md)

## 当前已验证的事实

- 设备：iPhone 17（iOS 27.4 Beta）、Apple Watch Ultra 2。
- 构建：没有 Mac；GitHub Actions 的 macOS runner 负责编译未签名 IPA。
- 签名：**Impactor CLI（`plumesign`）** + 免费 Apple ID，每约 7 天重签。Sideloadly 免费重签会丢失 HealthKit entitlement，Inra 不使用它。
- 真机：HealthKit 读取成功；心率、活动能量、骑行距离、骑行功率、骑行踏频、骑行速度、骑行 workout 七类写入探针全部成功；Impactor 重签后本地启动次数 1→2，数据保留。
- iGPSPORT 国内站：私有接口自动登录、活动列表、活动详情和原始 FIT 下载已验证；最新 FIT 解析出 7,227 个逐段记录（功率、心率、踏频、速度、距离、海拔、温度）。
- Bundle ID：`com.yousasa777.inra`。
- 私有仓库：`YouSasa-777/inra-app`（不公开源码或健康数据）。

## 当前内容

- `Inra/InraApp.swift`：SwiftUI App 生命周期入口。
- `Inra/HealthProbeView.swift`：M0 临时首页；请求 HealthKit 读写授权、读取最近 90 天样本、运行 7 类写入探针，并显示本地启动次数。
- `Inra/Inra.entitlements`：HealthKit entitlement 声明。
- `Inra/ContentView.swift`、`Inra/DeepSeekService.swift`：最早的 SwiftUI + DeepSeek 基础骨架，暂未接到正式首页，保留给后续 AI 教练模块。
- `.github/workflows/m0-unsigned-ipa.yml`、`scripts/ci/build-ios-unsigned.sh`：云端编译和占位 ad-hoc 签名，输出未签名 IPA。
- `Inra/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`：已选定的 App 图标「04 Radiance」——黑色底、白色大写 I、红紫色内光。
- [图标设计与候选稿](design/icon-concepts/)：包含最终选用的 [Inra-I-04-Radiance.png](design/icon-concepts/Inra-I-04-Radiance.png) 及对照预览。

## 下一步

1. 进入 M1：iGPSPORT 自动同步 + FIT 解析、HealthKit 读取/完整写回、本地原始/规范库。
2. 第一条竖切片：初版今日页、训练列表、原始数据浏览器与导出。
3. 详细范围、周期和待确认问题见 [路线图 v0.6](docs/ROADMAP.md)。

> 安全提醒：构建机登录凭据、Apple ID 数据和下载的临时工具都只放在已被 `.gitignore` 忽略的本地目录（`.gh-config/`、`.downloads/`），不要提交到仓库。Apple ID 密码和双重验证码只在本机终端输入，不发给任何人。
