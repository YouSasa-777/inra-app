# Intervals.icu 绑定失败修复

> 日期：2026-12-25  
> 现象：点「测试并保存连接」后提示 **“没有返回 Athlete ID”**  
> 结论：**不是 API Key、网络或 ID 位数的问题；是 Inra 解析错 `/profile` 的真实响应结构。已修复并产出官方签名包。**

## 根因

当前 Intervals.icu OpenAPI（`GET https://intervals.icu/api/v1/docs`）中：

```json
{
  "athlete": {
    "id": "i123456",
    "name": "…"
  },
  "sharedFolders": [],
  "customItems": []
}
```

`GET /api/v1/athlete/{id}/profile` 的响应 schema 是 `AthleteProfile`，真正的 athlete 在 `athlete` 字段里面。

旧实现只从 JSON 顶层找 `id`：

```swift
let id = (json["id"] as? String) ?? (json["id"] as? NSNumber)?.stringValue ?? ""
```

所以即使 API Key 正确、认证成功（HTTP 200），也会得到空 ID，然后抛出 `missingAthleteID`，界面就显示「没有返回 Athlete ID」。服务端没有返回错；是我们读错了层级。

另外：

- Athlete ID 的位数不固定，`i12345` 只是占位示例；`i123456` 或其它实际 ID 都可以。
- 旧代码在请求里已经使用用户填写的 ID（例如 `athlete/i123456/profile`），所以带六位数字本身并没有问题；问题在解析响应。

## 修复

`Inra/IntervalsICU.swift`:

- 优先从 `json["athlete"]` 读取 `id/name`。
- 保留旧的顶层形状作为兼容 fallback。
- 如果服务端没有返回 `id` 但用户明确填写了 Athlete ID，则保留该 ID，不再误报。
- 留空 Athlete ID 时仍使用 `0` 自动解析该 API Key 对应运动员。

`Inra/AppConnectionsView.swift`:

- 提示文案改为 `Athlete ID（例如 i123456，以实际为准，可留空自动获取）`，避免把示例当成固定位数。

`scripts/ci/test-m5-network-clients.swift`:

- `/profile` mock 改为真实嵌套结构 `{ "athlete": { "id": "i123456", "name": "Rider" }, ... }`。
- 新增显式六位 Athlete ID 的回归断言，确认请求路径为 `/athlete/i123456/profile` 且身份 ID 保持 `i123456`。

## 验证

- 修复代码 commit：`0d9ec61`（main）
- 官方 xcode-27 main CI：`51707680011` 通过
  - Build unsigned iOS app and IPA
  - M2 snapshot / M3 insights / M4 body battery
  - M5 network clients and coach plan tests（含新的嵌套 profile 与六位 ID 断言）
- 官方签名包：`.downloads/impactor/Inra-icu-bind-fix-official-signed.ipa`
  - 由 run `51707680011` 的 unsigned artifact 签名并安装到真机
  - 已启动确认
- 之前用真实设备已确认：旧的 `/profile` 路径认证成功后会进入 ID 解析分支；错误文案确实为 `missingAthleteID` 对应的提示。真实 API 的 schema 通过官方 OpenAPI 文档核实。

## 需要你做的

安装已经更新的正式包后，重新打开：

1. 我的 → 右上角设置 → 关联应用 → Intervals.icu
2. API Key 重新粘贴（失败的尝试不会保存 Key）
3. Athlete ID 可以填你实际的 `i123456` 形式，也可以直接留空
4. 点「测试并保存连接」

预期这次会直接显示「连接成功：名称（i…）」并保存到 Keychain；随后返回数据流列表运行上传。

**说明**：真实用户的 API Key 未由 Inra 保存在开发环境，也没有在本次调试中读取或写入日志；修复先用真实 OpenAPI schema + mock 回归 + 官方构建验证。**2026-12-25 用户在新正式包上重新输入后反馈「成功了」**，真实账号绑定链路的用户侧确认已完成。
