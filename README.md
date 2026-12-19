# Inra

一个只用于自用的最小 iOS SwiftUI 应用骨架。

## 项目计划

完整的产品范围、构建环境约束、分阶段进度和待确认问题见 [路线图 v0.3](docs/ROADMAP.md)（其中骑行数据流正在按你的更正修订为 iGPSPORT → Inra → Apple 健康）。

路线 C 的可行性验证准备与当前阻塞项见 [M0 验证记录](docs/M0-C-RUNBOOK.md)。

## 当前内容

- `InraApp.swift`：SwiftUI App 生命周期入口。
- `ContentView.swift`：主界面，包含输入框、发送按钮、回复区和加载/错误提示。
- `DeepSeekService.swift`：基础网络层，用 `URLSession` 请求 DeepSeek 的 `chat/completions` 接口。
- `Assets.xcassets`：占位的 App 图标与强调色资源目录。

目前发送按钮已接到基础网络层，可以完成一次「输入文本 → 显示回复」的请求；没有多轮历史、流式输出、持久化或设置页。

## 运行

要求：Xcode 15 或更高版本、iOS 17 或更高版本，以及一个 DeepSeek API Key。

1. 用 Xcode 打开 `Inra.xcodeproj`。
2. 在 **Signing & Capabilities** 中为 `Inra` target 选择你的开发团队；如需装到真机，把 `com.example.inra` 换成自己的 Bundle Identifier。
3. 打开 **Product → Scheme → Edit Scheme… → Run → Arguments → Environment Variables**，添加名为 `DEEPSEEK_API_KEY` 的变量，值填你的 DeepSeek API Key，并勾选该变量。
4. 选择模拟器后运行（⌘R）。

API Key 从运行环境读取，Swift 源码中没有硬编码。注意：Xcode 会把 Run 环境变量保存进 Scheme；直接修改共享的 `Inra` Scheme 时，Key 可能被写进工程内的 `.xcscheme`。建议先在 **Manage Schemes** 里取消勾选 **Shared**（或复制一个本地 Scheme），再填写 Key，这样它只会写入已被 `.gitignore` 忽略的 `xcuserdata/`。不要把含真实 Key 的 Scheme 提交或分享。这种方式适合在 Xcode 中调试；如果之后要让真机独立运行，建议下一步再加设置页并把 Key 存进 Keychain。

## 网络层用法

默认请求 `https://api.deepseek.com/chat/completions`，模型为 [`deepseek-flash`](https://api-docs.deepseek.com/api/create-chat-completion)，关闭思考模式、非流式，一次只发一条用户消息。也可以显式传入 Key：

```swift
let service = DeepSeekService(apiKey: "你的 DeepSeek API Key")
let reply = try await service.send(prompt: "你好，Inra")
```

当前尚未在 macOS / Xcode 中实际编译运行，也还没有自动化测试。
