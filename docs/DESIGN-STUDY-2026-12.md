# UI Skill 调研与 Inra 设计方向

> 2026-12-20 · 用途：为 Inra「数据易读 + 高级简约」的界面定调，并作为下一轮设计审计的依据  
> 本文件只做学习与建议，不改产品代码。

## 0. 一句话结论

**高级简约不是“少放东西”，而是每个像素都在帮助用户更快做决定。**  
Inra 最值得走的路线不是更华丽的玻璃，也不是照搬 Apple 健康，而是：

> **Quiet Instrument（安静的仪表）**：内容第一、层级克制、数据有力、只有一处强调色、所有解释按需展开。

---

## 1. GitHub 上值得学的 UI Skills

我实际拉取并阅读了以下 SKILL.md，比较的是“它对 Inra 是否有用”，不是单看 star 数。

### 1.1 最推荐的四个

| Skill / 仓库 | 它解决什么 | 对 Inra 最有用的内容 | 要注意 |
| --- | --- | --- | --- |
| [al1h3n/apple-skills](https://github.com/al1h3n/apple-skills)（`apple-ui`、`ios`、`liquid-glass`） | 原生 Apple 界面、iOS 27、HIG、Dynamic Type、Liquid Glass | 层级、字体阶梯、8pt rhythm、一个 accent、progressive disclosure、44pt 触控、状态设计、iOS 27 材质规则 | 小仓库（约 5 star），但内容标注来自 Apple Figma/HIG/WWDC；用官方 HIG 复核。当前最贴合 Inra 平台 |
| [anthropics/skills · frontend-design](https://github.com/anthropics/skills/tree/main/skills/frontend-design) | 官方前端设计 Skill：防止模板化、建立明确美学方向 | **先定设计计划再写代码**；一个记忆点；克制；避免 AI 套路；文字也是 UI；自我审视截图 | Web/Tailwind 倾向明显；它的“大胆独特”不等于堆装饰。我们只取其“方向、层级、克制、写作”，不盲从它的冒险风格 |
| [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill)（`design-taste-frontend`） | Web/作品集/产品页/dashboard 的品味与反模板 | Dashboard 原则：“从任务开始；答案配证据；改动配效果；标签连同数值和单位成组”；少用无意义装饰 | 主要为 Web，带 Node/Chrome 流程；Inra 只取设计判断，不直接套它的脚本/样式 |
| [UI UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | 大型可搜索设计数据库/设计系统生成器 | 80 种风格、194 色板、25 种图表类型、141 条 UX 指南、194 条推理规则、SwiftUI 支持；适合**查表**（图表选择、状态、移动端、无障碍） | 体量很大，推荐结果不是质量保证；Web/Tailwind 权重高。不要让它自动生成整套 Inra 风格，避免变成“数据库拼盘” |

### 1.2 一个非常值得单独学的子 Skill：`taste-data-picture`

Taste Skill 里有一个很小但质量很高的子 Skill：[data-picture/SKILL.md](https://github.com/Leonxlnx/taste-skill/blob/main/skills/taste-skill/subskills/data-picture/SKILL.md)。它专门讨论“如何把数据关系画出来”，非常适合 Inra：

- 先补全一句话：**“一眼我应该看到的变化、差异、跨度或限制是什么？”** 再选图形。
- **图形从主张来**：时间序列用折线；同一量纲比较用从零开始的柱；范围用带参照的比例尺；用量用“已用 ÷ 容量”的 meter。
- **在开始画前**记下单位、间隔、参考值、起点；不丢原值。
- **直接标注**：每条线的名字和值放在线的末端，不用图例；只强调一条 2.5–3px 的主线，其他线 2px 以下灰色。
- **结论做标题/主数字**；在 1–2 个最关键的点加注释/引线。
- 图占画面宽度至少 70%；安静的网格线；一个 accent 只留给要说明的差异。
- **静态图先完整**；交互（悬停、切换）是增强，不靠 drag-only 或 hover-only 才能读到值；要有键盘/可访问替代。
- 拒绝：无解释的曲线、截断柱子起点、把颜色只做装饰的图例、装饰性重复图表。

这不是“把图做小清新”，而是让每一张图承担一个可复述的结论。

### 1.3 其他可参考、但不作为主线的 Skill

- [Payoss/UIUX-high-taste-skill](https://github.com/payoss/uiux-high-taste-skill)：一个 **Skill 索引合集**，收录 taste-skill、UI UX Pro Max、Anthropic 官方等；适合找方向，不适合全装——里面不同 Skill 的审美互相冲突（例如奢华衬线、极简、新粗野主义）。
- [review-ui-design-skill](https://github.com/ColourCloudSky/review-ui-design-skill)、[frontend-design-review](https://github.com/ulises-jeremias/agent-toolkit)：偏“设计评审/找问题”，可用于后续截图检查；但它们不是设计方向来源。
- [apple-charts](https://github.com/inttegro/labor/blob/main/skills/apple-charts/SKILL.md)：Swift Charts 的技巧可以读，但 Inra 已因 iOS 27 上的 Charts 运行时崩溃而使用自绘 Canvas 图表，不能为了这个 Skill 换回 Swift Charts。

### 1.4 我的推荐组合

不要把这些 Skill 全装成一个“自动生成 UI”的黑盒；把它们当作三位不同角色的评审：

1. **Apple Design Skills = 原生 iOS 审核官**：平台规范、Dynamic Type、触控、HIG、Liquid Glass。
2. **Anthropic frontend-design = 艺术指导**：先定美学方向，不做模板；克制；文案也是层级。
3. **Taste Skill + data-picture = 数据表达官**：一图一问、直接标注、结论先行、图形服务于主张。
4. **UI UX Pro Max = 参考手册**：需要查色板、图表类型、状态/UX 指南时用；不让它替你选风格。

---

## 2. 好的 UI 到底长什么样

以下把 Skill 和设计经典放在一起，收敛成适合 Inra 的标准。

### 2.1 先定“目的”，再谈好看

Apple WWDC26 的《Principles of great design》把 **Purpose、Agency、Responsibility、Familiarity、Flexibility、Simplicity、Craft、Delight** 放在一起讲；Simplicity 不是“元素少”，而是通过 **顺序、间距、对比和清晰度** 让用户一眼知道看什么、能做什么。HIG 的旧三词也很好用：**Clarity / Deference / Depth**。

对应到 Inra：

- 每个屏幕一句话说清：“这个屏幕让［谁］［做什么］？”
- 每个模块必须有一个明确的“第一眼”：今天恢复 90、HRV 62.6、还是最近 7 天负荷上升？
- UI（边框、玻璃、分割线、图标、渐变）要退到内容后面。

来源：[WWDC26 Principles of great design](https://developer.apple.com/videos/play/wwdc2026/250/)、[Apple HIG Design principles](https://developer.apple.com/design/human-interface-guidelines/design-principles)。

### 2.2 层级大于装饰

**好 UI 的第一眼顺序：** 主内容 → 主操作 → 上下文 → 次要操作 → 折叠的解释。

- 用 size / weight / spacing / contrast 四件事建立层级，不要靠更多颜色。
- 眯眼测试（squint test）：模糊截图后，主内容和主操作仍然最明显。
- 强调一个元素时，其他元素应当主动安静下来；不是把所有模块都做成 hero。
- **不要把每张卡都做成同样的圆角 + 描边 + 阴影 + 大数字**：这是生成式 AI 最容易落进的 “SaaS-card kit”。同一种外观会让主次消失。

来源：Anthropic frontend-design（特别是“spend your boldness in one place”与对 generic defaults 的警告）；[Refactoring UI](https://refactoringui.com/) 的 Hierarchy/Layout/Color 章节；Apple UI skill 的 focus-and-hierarchy。

### 2.3 少即是多：Less, but better

Dieter Rams 的十原则里，**“Less, but better”** 是核心：集中本质，不要多余的装饰和负担。好的设计是 **as little design as possible**，不是把留白当高级，也不是用渐变/玻璃堆贵气。

对 Inra 的翻译：

- 一个屏幕只有一个真正的强调色和最多一个主要行动；
- 去掉没有信息作用的框、线、标签、分隔符和背景；
- 使用空间分组，而不是给每组再套一个卡片；
- 文案短、动词清楚；解释与方法放到详情页；
- 保留下来的东西必须服务于“看懂”或“做决定”。

来源：[Dieter Rams · Ten principles for good design (Vitsœ)](https://www.vitsoe.com/us/about/good-design)、[Refactoring UI](https://refactoringui.com/)。

### 2.4 数据易读：图不是用来“有图表”，是用来得出一个结论

**Tufte 的基本原则**：提高 data-ink ratio；去掉 chartjunk（装饰性网格、3D、渐变背景、无意义图例）。一张图应该让读者直接读出模式、差异和异常，而不是先读图例、再猜坐标、再看注释。

Inra 可直接采用的 8 条：

1. **一图一问**：先写“一眼应该看到的变化/差异/跨度是什么”，再选折线、柱、条或范围图。
2. **结论在主数字或图标题里**：例如“HRV 近 30 天高于 60 天基线”，而不是只写“HRV 趋势”。
3. **基线固定可见**：虚线或参考带，并在图上直接写“60 天基线 51.3 ms”。
4. **直接标注**：线尾标名字/值；不用图例；只强调一条主序列，其他线细而灰。
5. **缺测不补点、不连线**；异常值保留并可标注。
6. **交互是增强**：静态时也要能读出当前值、基线、变化；拖动游标再显示具体日期与差值。
7. **坐标真实**：柱状图从 0 开始；y 轴截断要显式标注；避免默认双 y 轴。
8. **颜色不单独承载含义**：线型、文字、位置、形状至少有一个第二编码。

来源：[Tufte · data-ink / chartjunk](https://ieeexplore.ieee.org/document/6139229)、[FT Visual Vocabulary](https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary)、[Datawrapper Academy: color for data visualization](https://www.datawrapper.de/academy/what-to-consider-when-choosing-colors-for-data-visualization)、Taste data-picture。

### 2.5 字体与数字

- 用 **SF Pro / 系统字体**；不要为了“高级”换衬线或杂牌字体。
- 使用有定义的 ramp，常见权重最多 2–3 个：Body 17/22、Caption 12/16、Caption 2 11/13、Title 17–34；不要出现 9pt/10pt 的“微缩注释”。
- 变化的数值用 **tabular numerals**；不要用等宽字体做装饰。
- 次要信息用较小一级字号 + 次级色，但不要“又小又淡”。
- 必须支持 **Dynamic Type**：固定宽高的文本容器和固定字号会在放大后溢出/截断。
- 大数字不要满屏都是：一个屏幕保留 1 个 hero 数字，其余是 medium number + delta。

来源：apple-ui/typography；[Apple HIG Typography](https://developer.apple.com/design/human-interface-guidelines/typography)；Refactoring UI。

### 2.6 颜色与材质

- 中性 chrome，**一个 accent**；颜色是信号，不是装饰。
- 状态色只给需要区分的状态；不要“红色 = 坏、绿色 = 好”把健康感变成焦虑。
- 正文与背景对比度 ≥ 4.5:1；大文本/图标至少 3:1；不靠颜色 alone。
- Light / Dark 都要设计；不能拿深色模式当默认、浅色模式随便套。
- **Liquid Glass 只用于浮在内容上的导航/控制层**；内容卡片和文字用实色/标准材质, 不能 glass on glass。scroll-linked 标题、渐隐磨砂本身是功能层，可以保留，但要轻、要退到内容之后。
- Inra 当前的“近黑底 + 紫色 ambient + 玫瑰强调色”有氛围，但容易偏“游戏化/健身 App 渐变”；若目标是高级简约，下一轮可试验更中性的墨黑/暖白底，让唯一强调色承担更多意义。**建议先做 A/B 截图评审，不要直接大改用户喜欢的主题。**

来源：apple-ui `color-and-materials`；[Apple HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)；Datawrapper。

### 2.7 布局、空间与触控

- 4/8/12/16/24/32 的 spacing rhythm；统一左右边距（iOS 常用 16–20pt）。
- **Proximity**：相关的东西靠近；不相关靠 spacing 分组。不要给每一行再套一个 card。
- 触控目标至少 44×44pt；主要动作靠拇指（底部或模块内）。
- 圆角同心；不同层级不要全部 24pt。卡片半径、内边距、图标半径是一组系统。
- 每个屏幕要有层级缩进，而不是均匀的 12pt 间隔：组内 8，组间 16–24。
- 状态是设计的一部分：loading 不只全屏 spinner、空状态给下一步、错误给原因+怎么修、离线/无权限可恢复。

来源：apple-ui `layout-and-spacing` / `focus-and-hierarchy`；Apple HIG Layout；[NNG progressive disclosure](https://www.nngroup.com/articles/progressive-disclosure/)。

### 2.8 动效与交互

- Motion explains change：只用于状态变化、来源与去向；不用于装饰。
- 滚动联动标题是合理的：用户滚动 → 标题变小居中，说明“内容状态变化”。它不应变成全页面到处飞舞。
- 减少动态效果（Reduce Motion）要有静态替代；不要无限循环的呼吸灯/动画。
- 所有手势要有可见替代；hover/tooltip 在触屏上必须可点击/长按/拖动获得，不能只有 hover。

来源：apple-ui motion、ios gestures、Apple HIG Motion。

### 2.9 文案也是设计

- 标题 ≤4 个词，按钮用“动词 + 结果”（如“记录晨间感受”），错误说清楚“发生了什么、怎么办”。
- 一个元素只说一件事。首页模块文案只留“结论+变化”，方法/免责声明放详情页。
- 不要用无意义 meta 串装饰：`A · B · C`、全大写小 eyebrow、细小的 “Updated at …” 并不自动高级；只有当它帮助判断新鲜度/来源时才出现。
- 不用“AI 风格”的空话：“Elevate your…”、“解锁潜能”等。

来源：Anthropic frontend-design 的 writing 部分、apple-ui copywriting/ review checklist。

### 2.10 经典阅读清单（用于持续校准）

- Dieter Rams, [Ten principles for good design](https://www.vitsoe.com/us/about/good-design)
- Edward Tufte, *The Visual Display of Quantitative Information*（data-ink、chartjunk、small multiples、sparklines）
- [Refactoring UI](https://refactoringui.com/)（hierarchy, spacing, color, depth）
- [Financial Times Visual Vocabulary](https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary)（先决定“数据关系”，再选图表）
- [Datawrapper Academy](https://www.datawrapper.de/academy/what-to-consider-when-choosing-colors-for-data-visualization)（颜色、可读性、色盲）
- Apple HIG + WWDC26 [Principles of great design](https://developer.apple.com/videos/play/wwdc2026/250/)

---

## 3. 用这些标准看 Inra 当前界面

以下来自最近真机截图 + 源码静态统计，不是严格可用性实验。

### 3.1 已经做对、应该保留

- **内容优先的深色画布**：背景退后，数据在前；删除右上角按钮后，一级页更安静。
- **模块化摘要**：可长按整理、调整大小，符合个性化与 agency；Apple 健康做不到这一点。
- **每个模块有自己的详情页**，主页面保持“概览答案”，符合 progressive disclosure。
- **所有趋势图自绘 Canvas**：避开 iOS 27 Swift Charts 崩溃；样式统一、缺测断点、基线虚线已经存在。
- **滚动联动标题**：有明确功能含义，不是装饰性动效；无缝渐变也比浮动玻璃胶囊克制。
- **数据状态文案**（数据不足、实验性估算、基线建立中）已存在，这是信任基础。
- 恢复程度已改成标准卡片，统一背景后，下一步要靠**层级和间距**而不是彩色 hero 区分主次。

### 3.2 离「高级简约」还有距离的地方

1. **小字太多。** 源码中 `.system(size:)` 固定字号出现 313 次，其中 ≤10.5pt 有 90 次（9pt 15 次、10pt 62 次、10.5pt 13 次）。HIG 的 Caption 2 是 11pt；大量 9–10pt 微缩标签在大屏/低视力上会读得很吃力，也说明层级过度依赖字号差。
2. **卡片配方过于统一。** 几乎每个模块都是同一种圆角、描边、阴影和大数字，视觉上“每个都重要” = “没有重点”。Anthropic Skill 把这种称为 SaaS-card kit / generic dashboard default。
3. **首页微文案过多。** 比如恢复卡的“恢复看起来较充足，可以按原计划推进；仍然以你今天的实际感受为准。”、多行“实验性估算/不是 Garmin…”在卡片层级是噪音。它们应留在详情页的“如何计算/边界”里。
4. **大数字通胀。** 多个卡片都用 34–56pt 数字；如果每个都喊，用户不知道先看哪一个。建议每屏只有 1 个 hero，其余用中等数字 + 变化量/方向。
5. **日期/元数据装饰。** “12月20日 · 星期日 · 更新于 9:57”以及多个 `InraEyebrow`、大写 `APPLE 健康` 的叠加有“AI 模板感”；保留一种元数据，其他移到详情或省略。
6. **图表还停在“能看”，没到“会说话”。** 有主数字、基线和缺测；缺：线尾直接标注数值、最重要的点注释、强调一条主线；交互主要是滚动/切换，还没有十字游标/对照。可参考 data-picture。
7. **材质层级可再干净。** 顶部磨砂+环境渐变+卡片+大数字+圆角标签同时存在；若目标是高级简约，颜色/材质数量要再减。Liquid Glass 只能服务于导航/控制层，不应成为内容层装饰。
8. **动态字体风险。** 大量 `.system(size:)` 固定字号绕开了 Dynamic Type；下一步必须把字体 ramp 与可缩放 metric 做成设计 token。

### 3.3 需要警惕的“美学”陷阱

- 不是加更多渐变色/光晕才叫高级；那通常更像游戏化。
- 不是把文字全部变灰变小；那会牺牲可读性。
- 不是每张图都做成彩虹；数据图的重点应是“一个结论”，不是配色展示。
- 不是把 iOS 的 Liquid Glass 铺满每个表面；Apple 自己的规则是**content 永远不用玻璃**。
- 不是把每个模块都改成不同颜色；颜色要承担语义，否则只是装饰。

---

## 4. 建议的 Inra 设计方向：Quiet Instrument

### 4.1 气质描述

像一块高质量的测量仪表：**精准、安静、可信、克制。**  
不是“Apple 健康复刻”，不是“游戏化健身”，也不是“炫技玻璃”。

### 4.2 具体方向（待用真实数据试做）

| 维度 | 建议 |
| --- | --- |
| 层级 | 一屏 1 个 hero；其余模块 medium number + delta；标题/主结论要能在眯眼测试中胜出 |
| 版式 | 优先靠空间分组，不是靠描边框卡；最多 2 层圆角；同一屏 margin 一致 |
| 字 | SF 系统字体；ramp 化；数字 tabular；正文 17/22；最小 caption 11pt，不出现 9–10pt；Dynamic Type 优先 |
| 颜色 | 中性底 + 一个 accent；语义色只用于真实状态；浅色/深色都单独设计；环境渐变收敛或变成低对比中性 |
| 图表 | 一图一问；结论在主数字/标题；基线直接标注；只强调一条主线；value labels 在线尾；游标/范围切换是可访问增强 |
| 文案 | 首页模块只说“结论 + 趋势 + 动作”；方法/免责声明折叠到详情；短句，不用 `A · B · C` 装饰 |
| 动效 | 只解释变化；滚动的标题过渡保留；其他少动；尊重 Reduce Motion |
| 信任 | 来源/更新时间/样本/缺失/置信度不塞满卡片，但在详情页清楚且可追溯 |
| 状态 | 空、加载、错误、无权限、离线、数据不足与正常态同等对待 |

### 4.3 两个可以马上试的「小试点」

1. **摘要页重排 A/B**：保留现有模块与功能，只试一个更安静的版本：去掉部分描边/阴影、减少 2–3 处小字/微文案、把非 hero 数字降到 medium、统一左右节奏。用同一批真实数据，在同一 iPhone 尺寸、浅深色各截一张图，做“3 秒测试”（第一眼看到什么？）和“眯眼测试”。
2. **HRV 详情图表重做 A/B**：当前图只做视觉改进——加一个 headline 结论、线尾直标 62.6/基线 51.3、只给一个最值得说的注释点、去掉不必要的网格/文字；再加可拖动的游标。用 data-picture 标准逐条验收。

这两个试点不改数据和业务逻辑，最适合先验证“哦，这就是我们要的高级简约”。

---

## 5. 交付前检查清单

### 通用 UI

- [ ] 这个屏幕一句话的 Job 是什么？3 秒能看出来吗？
- [ ] 眯眼测试：hero 内容与主操作是否最先跳出来？
- [ ] 只有一个 accent / 一个主要动作吗？
- [ ] 有没有只起装饰作用的框、线、标签、渐变、玻璃？
- [ ] 字号是否都在 ramp 上？有没有 <11pt？Dynamic Type 最大档是否破版？
- [ ] 触控目标 ≥44pt；主要动作拇指可达；所有 gesture 有可见替代？
- [ ] 空/加载/错误/离线/无权限状态都有吗？
- [ ] 文案是否短、具体、动词开头？有没有免责声明混在主卡片里？
- [ ] Light/Dark 是否各自验证？对比度 ≥4.5:1？
- [ ] Reduce Motion 是否有静态版？

### 数据图

- [ ] 一句话说清这张图的 claim（变化/差异/跨度/限制）？
- [ ] 主结论是在标题/主数字，还是要用户自己猜？
- [ ] 单位、时间范围、基线、原点都标了吗？
- [ ] 线尾直接标签？主序列只有一个强调色？其他线细/灰且弱化？
- [ ] 网格/坐标轴比数据更安静吗？
- [ ] 缺测不补点；异常不隐藏；不误导的 y 轴？
- [ ] 静态状态也能读出关键值；拖动/切换是增强？
- [ ] VoiceOver 能读出当前值、范围和结论吗？
- [ ] 颜色之外还有标签/线型/位置等第二编码吗？

### 设计评审

- 先拍真机截图（Light/Dark + 大字体），不要只看 Xcode Preview。
- 对最重要的陌生用户做 3 个问题：这是什么？先看哪里？下一步做什么？
- 每个批评指出违反的是哪一条原则，避免“我觉得不好看”；每个修改保留一个可对比的 before/after。

---

## 6. 用网址看五套方向

按本文件原则做成了 5 个可点击的静态原型（本机 4173 端口）：`design/ui-variants-2026-12/index.html`。

方案 A 静默仪表 / B 瑞士格纸 / C 极光模块 / D 清晨留白 / E 夜间表盘；每套都可切换摘要与 HRV 详情。用它们选大方向，再进入实际 SwiftUI 设计审计。

## 7. 参考链接

- [al1h3n/apple-skills](https://github.com/al1h3n/apple-skills) — Apple UI / iOS / Liquid Glass Skills
- [anthropics/skills · frontend-design](https://github.com/anthropics/skills/tree/main/skills/frontend-design)
- [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill) · [data-picture](https://github.com/Leonxlnx/taste-skill/blob/main/skills/taste-skill/subskills/data-picture/SKILL.md)
- [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill)
- [Payoss/UIUX-high-taste-skill](https://github.com/payoss/uiux-high-taste-skill)
- [Apple HIG Design principles](https://developer.apple.com/design/human-interface-guidelines/design-principles) · [WWDC26 · Principles of great design](https://developer.apple.com/videos/play/wwdc2026/250/)
- [Dieter Rams · Ten principles for good design](https://www.vitsoe.com/us/about/good-design)
- [Refactoring UI](https://refactoringui.com/)
- [FT Visual Vocabulary](https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary)
- [Datawrapper Academy: color in data visualization](https://www.datawrapper.de/academy/what-to-consider-when-choosing-colors-for-data-visualization)
- [Nielsen Norman Group · Progressive Disclosure](https://www.nngroup.com/articles/progressive-disclosure/)
