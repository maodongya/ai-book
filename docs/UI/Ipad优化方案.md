# AIBook iPad 界面优化方案

> **文档路径**：`docs/UI/Ipad优化方案.md`（同步副本：仓库根目录 [`Ipad优化方案.md`](../Ipad优化方案.md)）  
> **关联**：[`iOS界面设计.md`](./iOS界面设计.md) · [`IOS升级优化.md`](./IOS升级优化.md) · [`aibook风格.md`](./aibook风格.md)  
> **优化方向（用户语言）**：界面 **优美大方、美观**；操作 **方便、简单**；文字 **大小适中、圆润美丽**，**行距适中、合理美观**。  
> **边界**：不改 macOS 窗口；iPad 通过 `IOSLayout` / `idiom` 做增量，不 fork 独立 App。

**审阅基准日期**：2026-11-29（第四版：按「美观 / 简便 / 排版」三条优化方向设总纲）

---

## 优化方向总纲

> 以下三条即产品优化方向；全文 §2–§8 为细化，§7 为实施顺序，§8 为验收。

### 一、界面优美大方，美观

| 维度 | 现状（代码与体验） | 目标态 | 关键措施 |
|------|-------------------|--------|----------|
| 整体气质 | 纸墨令牌 + 实色顶底栏，无 Mac 书桌 | **温润纸书**：纸色柔、墨色正、控件哑 | `IOSPaper`、`IOSColorContrast` |
| 对齐与留白 | iPad `bodyHorizontalPadding` **20pt**；多页仍有 16/24/32 混用 | 竖线对齐：标题 = 正文 = 状态行；竖屏留白 **28pt** 目标 | `IOSLayout` Token 化（§1.3、§3.2） |
| 宽屏布局 | 横屏 ≥1000pt 左右 50/50 并排，1pt 分隔 | 左右同纸色、分隔线 **26–28%** 透明度 | `IOSRootView`、`IOSSplitAssistantPane` |
| 阅读视觉 | 已单页全屏；曾现窄栏/不换行 | 满宽换行、无畸变栏 | `layoutWidth`、`contentWidth`（已修，需回归） |
| 组件一致 | 快捷条、顶栏、阅读关闭钮样式略异 | 墨色 **bordered** 胶囊体系统一 | §3.3、阶段 B |

### 二、操作方便，简单

| 维度 | 现状 | 目标态 | 关键措施 |
|------|------|--------|----------|
| 信息架构 | 底栏四页 + 右上 ⋯ / 麦克风 | **四钮定域**：主路径 **≤2 步** | §4.1 |
| 学习 vs 阅读 | 并排时可切讲解/翻译；阅读隐藏底栏 | 进入阅读 **整屏**；关闭回到来前页 | `IOSShellModel`（已有，强化转场） |
| 触控 | Tab 高约 6+4+图标，接近但不足 iPad 最佳实践 | 热区 **≥48pt** 高 | `IOSBottomTabBar` 阶段 B |
| 阅读手势 | 左/右 20% 翻页，中 60% 显隐 chrome，滑动手跟 | 保持不变，横屏中区可略扩 | §4.2 |
| 外接设备 | ⌘⇧R 进阅读 | 阅读 ←/→ 翻页、Esc 退出（C3） | 阶段 C ✅ |

### 三、文字排版：大小适中、圆润美丽；行距适中、合理美观

| 维度 | 现状 | 目标态 | 关键措施 |
|------|------|--------|----------|
| 字号 | 用户设置 14–22；预设随主题 | iPad 推荐 **18–19**；不小于 16 | 设置提示 `typographyHint`（§5.5） |
| 字体气质 | 宋/楷/黑/苹方/系统可选 | iPad 默认推荐 **苹方或楷体**（笔画匀称 = 「圆润」） | `BookStyleCatalog` 引导，非圆角字体 |
| 行距 | `readingLineSpacing` 6–9 + `paragraphSpacing` **14** | iPad 行距 **+1~2pt**；段距 **16–18** | `IOSBookPaginator` + idiom 分支 |
| 模式一致 | **原文、阅读** 已 `IOSBodyText` | **讲解、翻译、对照** 同一 `readingAttributes` | 阶段 **A4**（P0） |
| 行宽 | 阅读：`contentWidth = 屏宽 − 2×padding` | 单行约 **32–42 字**（竖屏全宽） | `IOSReadingPage`、`IOSBodyText` |
| 分页 | 按 `chromeVisible` 扣高排页 | 显隐顶栏不闪空白半屏；debounce 300ms | 阶段 **A5** |

---

## 执行摘要

| 优化方向 | 要解决的问题 | 第一优先级动作 |
|----------|----------------|----------------|
| **界面优美大方** | 边距混用导致不齐、阅读曾出现窄栏/溢行 | Token 化 `IOSLayout`；分隔线柔化 |
| **操作方便简单** | 大屏上底栏偏小、学习/阅读态易混淆 | 底栏 iPad 加高；阅读全屏转场强化 |
| **文字圆润、行距适中** | 原文/阅读已统一，讲解/翻译仍用裸 `Text` | 全站接入 `IOSBodyText`；iPad 推荐 18pt + 苹方/楷体 |

**当前代码实测（`IOSLayout.swift`，未改方案目标值前）**

| 参数 | iPad | iPhone |
|------|------|--------|
| `bodyHorizontalPadding` | **竖屏 28** / 横屏 24 / 并排列 20 | 24pt |
| `bodyTextTopPadding` | 16pt | 12pt |
| `chromeHorizontalPadding` | 20pt | 12pt |
| `paragraphSpacing`（`IOSBookPaginator`） | 14pt | 14pt |
| 并排阈值 `sideBySideMinWidth` | 1000pt | — |
| 阅读沉浸 | 单页全屏 | 同 |

---

## 0. 导读：三大支柱如何落地

| 用户诉求 | 设计含义（可验收） | 主要抓手（代码/文档） |
|----------|-------------------|------------------------|
| **优美大方、美观** | 纸墨清晰、面板克制、对齐整齐、无「窄栏/溢行」畸变 | `IOSPaper`、`iosPanelChrome`、统一 `bodyHorizontalPadding` |
| **操作方便、简单** | 主操作 ≤2 步；触控区 ≥44pt；学习/阅读两态边界清晰 | `IOSBottomTabBar`、`IOSQuickActionBar`、阅读三区点按 |
| **字适中、圆润、行距合理** | 原文=阅读同排版；iPad 略大字号与行距；满宽自动换行 | `IOSBodyText`、`IOSBookPaginator`、`BookStyleManager` |

```mermaid
flowchart TB
  subgraph learn [学习态 iPad 宽屏]
    L[左栏 原文 UITextView]
    G[1pt 分隔]
    R[右栏 讲解或翻译]
    L --- G --- R
  end
  subgraph read [阅读态 全屏]
    P[单页分页正文]
    T[轻触顶栏 关闭 麦克风 页码]
  end
  Tab[底栏 原文 讲解 翻译 阅读] --> learn
  Tab -->|进入阅读| read
  read -->|关闭| Tab
```

---

## 1. 现状盘点（以源码为准）

### 1.1 架构与已交付能力

| 领域 | 实现要点 |
|------|----------|
| **布局** | `IOSRootView`：`usesSideBySide(width:≥1000)` 时左 `IOSSourcePage` + 右 `IOSSplitAssistantPane`（讲解/翻译切换）。 |
| **阅读** | **单页沉浸**（`IOSReadingPreferences.showsDualSpread` 恒 `false`）；`IOSBookPaginator` + `IOSReadingPagedText` + `layoutWidth`。 |
| **正文统一（部分）** | `IOSBodyText` + `readingAttributes` 已用于 **原文编辑**、**阅读绘制**、**分页**。 |
| **主题** | `BookStyleCatalog` 八预设；字号 14–22；字体族宋/楷/黑/苹方/系统；`readingLineSpacing` 随预设 6–9。 |
| **导航** | 底栏四页；非阅读态 `IOSTopCommandBar`（⋯ + 麦克风）；阅读态仅 `IOSReadingPage` 内顶栏。 |
| **对比度** | `IOSColorContrast` 加深墨、压纸、实色面板。 |

### 1.2 用户反馈 ↔ 技术根因（已发生）

| 现象 | 根因 | 已做 | 仍须验证 |
|------|------|------|----------|
| 阅读不换行 / 横条溢出 | `UITextView` intrinsic 宽度未锁屏宽 | `layoutWidth`、`IOSBodyText.updateContainerWidth` | 分屏、Stage Manager、旋转 |
| 阅读中间「窄栏」 | 同上 + 分页宽与视图宽不一致 | `contentWidth = geo.width − 2×padding` | 与截图回归 |
| 原文 vs 阅读排版不一 | 原文曾无段距/行距 | `IOSSourceEditor` → `IOSBodyText` | 讲解/翻译仍为 SwiftUI `Text` |
| 半屏空白 | 分页高度与顶栏占位不同步 | `IOSReadingMetrics(..., chromeVisible:)` | 顶栏动画 debounce 300ms（A5） |

### 1.3 代码债：边距与字体 **尚未 Token 化**（P0 美观问题）

当前工程仍存在 **16 / 20 / 24 / 32** 混用，iPad 上易表现为 **标题与正文不齐、左右栏首字不对齐**：

| 区域 | 现状（pt） | 应收敛至 |
|------|------------|----------|
| 原文标题 / 正文 | `bodyHorizontalPadding` 20（pad） | 统一 Token |
| 原文状态行 | 硬编码 **24** | `bodyHorizontalPadding` |
| 讲解状态 / 正文 `Text` | **20、24** 混用 | `bodyHorizontalPadding` |
| 翻译页多处 | **20、32** | `bodyHorizontalPadding` / 空状态专用 `emptyStatePadding` |
| 对照表 `IOSCompareList` | 单元 **14** | `compareCellHorizontalPadding`（iPad 可 16） |
| 顶栏 / 快捷条 | **12–16** | `chromeHorizontalPadding` |
| 阅读顶栏 | **16** | 与 `chromeHorizontalPadding` 对齐 |

**原则**：仅允许 `IOSLayout` 暴露命名刻度；页面内禁止魔法数（迁移可分期）。

### 1.4 与《iOS 界面设计》差异

| 设计稿章节 | 设计稿表述 | 当前实现 | 文档动作 |
|------------|------------|----------|----------|
| §6 阅读 | iPhone/iPad 可双页 | **iPad 单页全屏** | 修订 `iOS界面设计.md` |
| §7 iPad | 默认双页 | 已取消双页开关 | 同上 |

---

## 2. 总目标与美学基调

### 2.1 气质关键词

**温润纸书 · 墨色端正 · 留白透气 · 控件哑敛**

- **温润**：纸色取自 `BookStyleTokens.pageLeft`，iOS 略压亮（`IOSColorContrast.page`），避免刺白。  
- **端正**：正文以 **Regular** 字重为主；标题 `semibold`；禁用大面积高饱和系统蓝。  
- **透气**：iPad 竖屏左右留白 **不小于 28pt**（目标值，现 20pt 偏紧）；段间距 **≥ 行距的 1.2 倍**。  
- **哑敛**：顶/底栏实色 + 1pt 线；按钮 `.bordered` 墨色描边，与 `IOSQuickActionButton` 同系。

### 2.2 操作哲学

| 规则 | 说明 |
|------|------|
| **四钮定乾坤** | 底栏即四种心智：读原文、问讲解、译、沉浸读。 |
| **页内只干一件事** | 原文底栏仅保存类；讲解/翻译主按钮在页内空状态。 |
| **阅读零助手** | 阅读态无底栏、无全局麦克风；退出即回到进入前页。 |
| **大屏对照、小屏专注** | iPad 横屏并排；阅读永远单栏满屏。 |

### 2.3 设计原则（工程约束）

1. **Token 单源**：色 `IOSPaper` / 令牌；距 `IOSLayout`；字 `BookStyleTypography` + `IOSBodyText`。  
2. **TextKit 单源**：分页、绘制、编辑共用 `readingAttributes`。  
3. **iPad 增量**：`UIDevice.userInterfaceIdiom == .pad` 或 `geo.size` 分支，禁止复制 View 文件。  
4. **不堆装饰**：无 Mac 皮革/书脊；分隔线 1pt；圆角只用于胶囊与小面板。

---

## 3. 界面优美大方（视觉与空间）

### 3.1 色彩与层次

| 层级 | 用途 | 建议 |
|------|------|------|
| L0 纸面 | 全文背景 | `IOSPaper.page` 全屏 `ignoresSafeArea` |
| L1 面板 | 顶栏、底栏、快捷条 | `IOSPaper.panel` + `panelBorder` 1pt |
| L2 正文墨 | 标题、正文、选中 tab | `IOSPaper.ink` |
| L3 辅助墨 | 页码、状态、分段未选 | `IOSPaper.inkMuted` |

**P1**：并排分隔线透明度由 35% 调至 **26–28%**（`IOSRootView` HStack 中线）。  
**P2**：深色预设下对 `ink` 再做 +0.04 亮度（仅 `idiom == .pad`）— `IOSColorContrast.ink` + `IOSLayout.padDarkInkExtraBrightness` ✅

### 3.2 间距节律（建议 Token，实施写入 `IOSLayout`）

| Token | iPhone | iPad 竖屏 | iPad 横屏并排 | 说明 |
|-------|--------|-----------|---------------|------|
| `bodyHorizontalPadding` | 24 | **28** | **24**（单栏）/ 列内 **20** | 横屏并排时单列略紧，换总宽 |
| `bodyTextTopPadding` | 12 | **16** | **16** | 标题下正文 |
| `chromeHorizontalPadding` | 12 | **20** | **20** | 顶栏、阅读 chrome |
| `bottomTabVerticalPadding` | 6+4 | **8+6** | 同左 | 底栏加高 |
| `splitGutterWidth` | — | **1** | **1** | 不变 |

**对齐验收**：任意页截图，拉竖线应通过 **标题左缘 = 正文左缘 = 状态行左缘**。

### 3.3 组件外观统一

| 组件 | 现状 | 目标 |
|------|------|------|
| 底栏 Tab | `caption2` + 图标，选中墨色 | iPad **加高 48pt**；选中 **2pt 顶条** 或字重 medium |
| 快捷胶囊 | `IOSQuickActionButton` bordered | 阅读顶栏「关闭」同样式 |
| 空状态主按钮 | `borderedProminent` | 最小高 **48pt**，水平内边距 **32**（Token 化） |
| 页码胶囊 | footnote + panel | iPad 水平 padding **24** |

### 3.4 大屏空白利用（克制）

- **不做**：复杂侧栏书库（阶段 C）。  
- **可做（P2）**：设置页主题 **双列 Grid**；横屏底栏 **仅图标** 省垂直空间。

---

## 4. 操作方便简单（导航与手势）

### 4.1 主路径（应 ≤2 步）

| 意图 | 路径 |
|------|------|
| 打开书 | 原文 → 打开文本 / 种子书（首次自动） |
| 全文讲解 | 底栏讲解 → 全文讲解 |
| 沉浸阅读 | 底栏阅读 →（4s 藏 chrome）点左右翻页 |
| 对照 | 讲解/翻译 → 页顶「对照」 |
| 设置 | 右上角 ⋯ → 设置 |

### 4.2 阅读手势（iPad 保持，微调）

| 区域 | 宽占比 | 行为 |
|------|--------|------|
| 左 | 20% | 上一页 |
| 中 | 60% | 显隐顶栏 + 页码 |
| 右 | 20% | 下一页 |
| 左右滑 | 全宽 | 跟手，`IOSReadingTurn` 阈值 1/3 屏宽 |

### 4.3 并排模式

- 左栏始终原文可编；右栏 **分段** 讲解 | 翻译，不切走左栏。  
- **P1**：分段高度 ≥36pt，触控热区加大。  
- **P1**：点「阅读」时 **整屏转场**，避免右栏残影。

### 4.4 无障碍与键盘（P2）

- 阅读：`←` `→` 翻页，`Esc` 退出。  
- 外接指针：系统 tooltip 即可。

---

## 5. 文字排版（大小适中、圆润、行距合理）

### 5.1 「圆润美丽」的产品定义（非圆角字形）

在 AIBook 语境下指：

1. **笔画匀称**：iPad 优先推荐 **苹方（PingFang SC）** 或 **楷体**；古典预设仍可选宋体链。  
2. **行间舒展**：行距 = 预设 `readingLineSpacing` + **iPad 补偿 1–2pt**。  
3. **段间呼吸**：`IOSBookPaginator.paragraphSpacing` 在 pad 上 **16–18**（现固定 14）。  
4. **字重温和**：正文 Regular；避免 Bold 长文。

### 5.2 字号与行宽（建议值）

| 指标 | 建议 |
|------|------|
| iPad 默认阅读字号 | **18 或 19**（设置档 14–22 内） |
| 单行字数（竖屏全宽） | 约 **32–42 汉字**（随字号浮动） |
| 最小正文字号 | 不小于 **16**（无障碍） |
| 行距/字号比 | 约 **0.45–0.55**（如 18pt 字 + 8–10pt 行距增量） |

### 5.3 排版管线（必须单源）

```
BookStyleManager.tokens.typography
        ↓
IOSBookPaginator.readingAttributes
        ├─→ IOSBookPaginator.paginate (分页高度/宽度)
        ├─→ IOSBodyText.applyTypography (原文/阅读)
        └─→ [待接] 讲解/翻译 ScrollView 正文、对照只读格
```

**P0 缺口**（影响「两种模式不统一」）：

- `IOSExplanationPage`：`Text(document.explanation).padding(24)` — **无** `readingFont` / 行距。  
- `IOSTranslationPage`：同类 SwiftUI `Text` / `TextEditor`。  
- `IOSCompareList`：`IOSPaper.readingFont` 有，但与 `paragraphSpacing` 未绑死。

**P1 目标**：长文只读区改为 `IOSReadingPagedText` 的只读封装，或 `AttributedString` + 相同 attributes。

### 5.4 换行与分页（阅读专用）

| 规则 | 实现位置 |
|------|----------|
| 排字宽 = 屏宽 − 2×`bodyHorizontalPadding` | `IOSReadingPage` `contentWidth` |
| `UITextView` 禁横向 intrinsic 窄宽 | `IOSReadingTextView.layoutWidth` |
| 分页高随顶栏显隐 | `IOSReadingMetrics.paginationContentSize(..., chromeVisible:)` |
| 旋转保持锚点 | `readingCharacterAnchor`（已有） |
| 顶栏动画防抖重分页 | `paginationChromeVisible` + 300ms debounce（A5） |

### 5.5 iPad 首次启动排版提示（可选）

- 键：`aiBook.ios.pad.typographyHintShown`  
- 文案：建议字号 18、字体苹方/楷体；可在 `IOSStyleSettingsView` 顶部 **一次性** 提示条。

---

## 6. 分页面优化清单

### 6.1 原文（`IOSSourcePage`）

- [ ] 状态行 padding 24 → `bodyHorizontalPadding`  
- [ ] 标题与正文左缘 Token 对齐  
- [ ] iPad 空状态按钮间距 24  

### 6.2 讲解 / 翻译

- [ ] 长文 `Text` → `IOSBodyText` 体系  
- [ ] 所有 `.padding(.horizontal, 20/24/32)` 迁 `IOSLayout`  
- [ ] 空状态按钮高 48pt  

### 6.3 对照（`IOSCompareList`）

- [ ] 与左栏行距一致；iPad 格内 padding 14→16  
- [ ] 可编辑格 `IOSCompareGrowingTextView` 的 `typingAttributes` 与 `readingAttributes` 一致  

### 6.4 阅读（`IOSReadingPage`）

- [ ] 顶栏/页码 padding 收拢 `chromeHorizontalPadding`  
- [x] 顶栏按钮样式与 `IOSQuickActionButton` 统一  
- [x] debounce `chromeVisible` 触发的重分页  

### 6.5 设置

- [x] iPad 双列主题；字号旁 **实时预览**（`IOSBodyText`）  

### 6.6 全局 Chrome

- [ ] `IOSTopCommandBar` / `IOSQuickActionBar` 使用 `chromeHorizontalPadding`  
- [x] `IOSBottomTabBar` iPad 加高与选中态  

---

## 7. 实施路线图

### 阶段 A · 排版一致与阅读稳定（**最高优先级**）

| ID | 任务 | 文件 |
|----|------|------|
| A1 | ~~修订 `iOS界面设计.md` 阅读/iPad 章节~~ | `docs/UI/iOS界面设计.md` ✅ |
| A2 | ~~`IOSLayout` 实现 iPad 竖屏 28pt 边距等 Token~~ | `IOSLayout.swift` ✅ |
| A3 | ~~全局替换魔法 padding（见 §1.3 表）~~ | 各 `IOS*Page.swift` ✅ |
| A4 | ~~讲解/翻译长文接入 `IOSBodyText`~~ | `IOSBodyScrollText.swift` 等 ✅ |
| A5 | ~~阅读顶栏显隐 **debounce** 重分页~~ | `IOSReadingPage.swift` ✅ |
| A6 | ~~UI 测试：分屏/旋转阅读~~ | `AIBookIOSUITests` ✅ |

### 阶段 B · 美观与触控

| ID | 任务 |
|----|------|
| B1 | ~~底栏 iPad 加高 + 选中指示~~ ✅ |
| B2 | ~~分隔线/面板透明度微调~~ ✅ |
| B3 | ~~阅读顶栏按钮样式统一~~ ✅ |
| B4 | ~~设置双列 + 排版预览~~ ✅ |

### 阶段 C · 大屏增强（可选）

| ID | 任务 |
|----|------|
| C1 | ~~并排分隔条可拖 45–55%~~ ✅ |
| C2 | ~~`NavigationSplitView` 书库/最近文件~~ ✅ |
| C3 | ~~阅读键盘翻页~~ ✅ |

---

## 8. 验收标准

### 8.1 设备与场景

iPad Pro **11" / 13"**；竖屏、横屏、分屏 50%、Stage Manager 窄窗。

### 8.2 必过项（对应三大诉求）

**美观**

- [ ] 无窄栏、无横条溢字；标题与正文左对齐。  
- [ ] 并排左右纸色一致，分隔线不抢眼。  

**简便**

- [ ] 底栏与主按钮触控区 ≥44pt（iPad 目标 48pt）。  
- [ ] 阅读 ↔ 学习切换无迷路（底栏/关闭行为符合 §4.1）。  

**排版**

- [ ] 同一段落在 **原文** 与 **阅读** 中：字体、字号、行距、段距一致（目视 + 截图叠字）。  
- [ ] 改设置字号后，四页正文同步变化。  

### 8.3 自动化

- 单元：`IOSReadingMetrics`、`testPaginationContentSizeRespectsChrome`、`testReadingPreferencesSinglePage`  
- UI：`ios.tab.reading`、`-SnapshotTranslationCompare`

---

## 9. 与 iPhone 边界

| 维度 | iPhone | iPad |
|------|--------|------|
| 并排 | 否 | 宽 ≥1000pt |
| 阅读 | 单页沉浸 | 同，**边距与行距略大** |
| 默认字号倾向 | 17–18 | 18–19 |
| 底栏 | 图标+文字 | 可加高；横屏可仅图标 |

---

## 10. 关键文件索引

| 模块 | 路径 |
|------|------|
| 布局 | `Sources/AIBookIOS/IOSLayout.swift`, `IOSRootView.swift` |
| 阅读 | `IOSReadingPage.swift`, `IOSReadingPagedText.swift`, `IOSReadingMetrics.swift`, `IOSBookPaginator.swift` |
| 正文 | `IOSBodyText.swift`, `IOSSourceEditor.swift` |
| 讲解/翻译 | `IOSExplanationPage.swift`, `IOSTranslationPage.swift`, `IOSCompareList.swift` |
| Chrome | `IOSBottomTabBar.swift`, `IOSTopCommandBar.swift`, `IOSQuickActionBar.swift`, `IOSPanelChrome.swift` |
| 主题 | `Sources/AIBook/UI/Style/BookStyleCatalog.swift`, `BookStyleManager.swift` |

---

## 11. 小结

iPad 优化 **不是** 照搬 Mac 书桌，而是在现有 **并排学习 + 沉浸阅读** 架构上，完成三件事：

1. **美观**：Token 化间距与面板，消灭窄栏与溢行，左右栏对齐。  
2. **简便**：底栏定域、阅读零干扰、触控区加大。  
3. **排版**：`IOSBodyText` 覆盖 **原文、阅读、讲解、翻译、对照**，iPad 略大字距与段距，苹方/楷体为默认推荐。

当前代码已完成 **原文+阅读** 排版合流与阅读换行修复；**最影响「两模式不统一」的剩余工作** 是 §1.3 边距债与 §5.3 讲解/翻译 `Text` 未接入管线——应作为 **阶段 A** 首先落地。

---

## 附录 A · 优先级矩阵（影响 × 成本）

| 任务 | 用户影响 | 实现成本 | 阶段 |
|------|----------|----------|------|
| 讲解/翻译接入 `IOSBodyText` | 高 | 中 | A |
| padding Token 化 | 高 | 中 | A |
| iPad 28pt 边距 | 中 | 低 | A |
| 阅读 debounce 重分页 | 中 | 低 | A |
| 底栏加高/选中态 | 中 | 低 | B |
| 设置预览/双列 | 低 | 中 | B |
| 可拖分隔条 / 侧栏书库 | 低 | 高 | C |