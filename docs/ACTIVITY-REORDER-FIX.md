# 运动类型排序修复

> 日期：2026-12-25  
> 最终代码：`3509f45`（核心修复 `2d67de4`，`3509f45` 同步修正操作提示）

## 问题和根因

用户报告运动类型页长按拖动排序不好用。

真机复现当前构建：

1. 在「已开启 · 2」里长按「力量训练」约 1 秒，系统确实抬起该行，显示浮动预览。
2. 把手指移到「骑行」行内松手，目标没有完成换位，顺序仍是力量训练 → 骑行。
3. 反向从「骑行」拖到「力量训练」也不换位。

旧的实现给 `List` 里的 `Toggle` 行手写 `.draggable(sport.id)` + `.dropDestination(for: String.self)`，自己的 `moveActivitySport(id:before:)` 逻辑本身能算顺序，但当前系统只走完了抬起预览，没有触发本地放置；排序存储没有收到新顺序。  
此前版本记录只写了“保留拖动提示”，没有验证长按后是否真的落位，这是验收遗漏。上轮完整历史改动没有改这个文件；这次把交互本身修好。

## 修复

- 已开启列表恢复 SwiftUI 原生 `List.onMove`，由系统负责行间移动和落位；保存仍写原有 `activitySportsKey`，运动页直接读取同一顺序。
- 该列表始终启用原生排序行，**不恢复右上角「排序」按钮，不加可见上下箭头**，不新增排序模式或跳转按钮。
- 移除失效的 `.draggable` / `.dropDestination`、抬起高亮状态和手绘三横线；使用系统在每行右侧显示的三横线把手。
- 原生 `onMove` 的实际手势是**直接按住右侧三横线拖动**，不支持长按文字区域任意处。界面标题和说明已从“长按拖动排序”改为“拖动右侧横线排序 / 按住右侧三横线拖动排序”，不再承诺未生效的操作。
- VoiceOver「上移」「下移」动作继续调用同一个排序状态，保留为无拖动辅助操作。

## 验收

- 官方 xcode-27 main CI `51736676204`，commit `3509f45`：构建、M2–M5、Activity history 测试及 artifact 上传全部成功。
- 最终安装包：`.downloads/impactor/Inra-activity-reorder-official-signed.ipa`
  - unsigned SHA-256：`C60CD1FAE15C4CFC7C42FE3B3874FDEE81DE598D3E2D9C522D4173F4985F0959`
  - signed SHA-256：`9086B4DB46217A764796A936550BE891807EFCA3CDF1DDD8BDD90B17B3DA6910`
- 最终官方包签名安装后真机实测：
  - 初始顺序：力量训练 → 骑行。
  - 拖动力量训练右侧三横线到骑行行内：两行立即换位为 骑行 → 力量训练。
  - 杀掉 App 重新启动再进入：新顺序仍是 骑行 → 力量训练；主运动页也按骑行在前、力量训练在后显示对应分区和预览。
  - 再把力量训练从下方拖回上方：恢复 力量训练 → 骑行。
  - 再次完全重启：恢复后的顺序仍然保存，手机留在用户原来的顺序。
- 最终截图见 `.downloads/ui-shots/reorder-20-official-final-before.png`、`reorder-21-official-final-after-down.png`、`reorder-22-official-final-persisted.png`、`reorder-30-main-stable-reversed.png`、`reorder-32-official-final-restored-persisted.png`。
- 真机验证覆盖两个方向、即时显示和跨重启保存；没有做 VoiceOver 手势实测。开关、数量按钮和未开启运动列表的界面仍正常显示。

## 影响范围

只改运动类型排序交互、排序调用和对应提示文案；未改骑行/健康数据、完整历史页或详情页。
