# Inra UI 方向预览（2026-12）

五套可点击的视觉方向，用于先选大方向，再进入 SwiftUI 实现。  
同一组示例数据、同一套核心模块；每个方案都可切换「摘要 / HRV 详情」。

## 本地预览

在当前仓库根目录：

```powershell
python -m http.server 4173 --bind 127.0.0.1 --directory design/ui-variants-2026-12
```

然后打开 `http://127.0.0.1:4173/`。本次会话中预览服务已运行在 4173 端口。

## 五个方案

| 文件 | 方向 | 一句话 |
| --- | --- | --- |
| `v1.html` | A · 静默仪表 Quiet Instrument | 深墨底、无卡片墙、榜单式排列、薄荷单一信号色 |
| `v2.html` | B · 瑞士格纸 Swiss Ledger | 米白纸面、硬网格、黑块 hero、橙红差值 |
| `v3.html` | C · 极光模块 Aurora Bento | 深林绿柔和 bento，保留当前 Inra 的模块个性并收干净 |
| `v4.html` | D · 清晨留白 Clinic Air | 白、空气、淡薄荷，iOS 分组列表 + 软卡片 |
| `v5.html` | E · 夜间表盘 Night Gauge | 纯黑 + 暖象牙金环形 gauge，最少卡片的仪表感 |

## 说明

- 这些是设计方向原型，不是生产代码，也不是 App 的最终文案/数据。
- 页面使用系统字体，不依赖外部 CDN；可以离线打开静态文件（但 `?bare=1` 截图需通过 HTTP 服务）。
- `index.html` 的缩略图来自 `assets/shot-{a..e}.png`，由本目录的页面通过 Edge 无头截图生成。
- 所有数字仅用于设计比较（恢复 90、HRV 62.6 ms、电量 88 等来自近期真机截图的近似示例）。
- 本次不改 `Inra/` 产品代码。

