# AIBook iPhone 界面优化方案

> **文档路径**：`docs/UI/iphone优化方案.md`（同步副本：仓库根目录 [`iphone优化方案.md`](../iphone优化方案.md)）  
> **关联**：[`iOS界面设计.md`](./iOS界面设计.md) · [`Ipad优化方案.md`](./Ipad优化方案.md) · [`IOS升级优化.md`](./IOS升级优化.md) · [`aibook风格.md`](./aibook风格.md)  
> **优化方向（用户语言）**：界面 **美观、大方**；布局 **合理**；操作 **方便**；按钮 **风格统一**；文字 **大小适中**，字体与 **行间距合理**。  
> **边界**：不改 macOS；iPhone 与 iPad **共用一套 App**，通过 `IOSLayout` / `idiom` 分支做增量，不 fork 独立工程。

**审阅基准日期**：2026-11-29（首版：与 iPad 方案「美观 / 简便 / 排版」三条总纲对齐，突出窄屏与单页形态）

---

## 优化方向总纲

> 以下三条为产品优化方向；§2–§8 为细化，§7 为实施顺序，§8 为验收。

### 一、界面美观、大方

| 维度 | 现状（代码与体验） | 目标态 | 关键措施 |
|------|-------------------|--------|----------|
| 整体气质 | 纸墨令牌 + 实色顶底栏，无 Mac 书桌 | **温润纸书**：纸色柔、墨色正、面板哑敛 | `IOSPaper`、`IOSColorContrast` |
| 对齐与留白 | 正文左右 **24pt**（`bodyHorizontalPadding`） | 标题 = 正文 = 状态行 **同一竖线**；无魔法 padding | `IOSLayout` Token（§3.2） |
| 单栏布局 | 无并排；全宽单列 | 满宽换行、无窄栏/溢行畸变 | `IOSSourceEditor`、`IOSBodyText` |
| 组件一致 | 快捷条、阅读顶栏已统一墨色 bordered | **全站主按钮同系**（bordered / borderedProminent 克制使用） | `IOSQuickActionButton`（§3.3） |
| 面板描边 | iPhone 描边 alpha **0.72 / 0.55** | 与纸面分离清晰、不抢眼 | `IOSPaper.panelBorder` |

### 二、布局合理、操作方便

| 维度 | 现状 | 目标态 | 关键措施 |
|------|------|--------|----------|
| 信息架构 | 底栏四页 + 右上 ⋯ / 麦克风 | **四钮定域**：主路径 **≤2 步** | §4.1、`IOSBottomTabBar` |
| 学习 vs 阅读 | 进入阅读隐藏底栏与根顶栏 | 关闭回到来前页，**不迷路** | `IOSShellModel` |
| 触控热区 | 底栏 Tab **minHeight 44pt** | 主要可点区域 **≥44pt**（HIG） | `IOSLayout.bottomTabMinHeight` |
| 长文原文 | 曾现无法纵向滚动 | `UITextView` 在**限定高度内滚动** | `IOSSourceEditor`（已修） |
| 书库 | Sheet 列表：最近 + 本文稿 | 点书即打开并 **关闭 Sheet** | `IOSLibraryBookList`、`librarySheet` |
| 横屏 | 仍单页，底栏+顶栏占高 | 键盘弹起时底栏/追问条 **让位** | 讲解/翻译页 inset（待回归） |

### 三、文字：大小适中、行距合理

| 维度 | 现状 | 目标态 | 关键措施 |
|------|------|--------|----------|
| 字号 | 用户设置 14–22 | iPhone 推荐 **17–18**；不小于 **16** | 设置预览 + 一次性提示（§5.5） |
| 字体 | 宋/楷/黑/苹方/系统 | 窄屏推荐 **苹方**（清晰）或 **楷体**（温润） | `BookStyleCatalog` 引导 |
| 行距 | 预设 `readingLineSpacing` 6–9；段距 **14** | 段距可略增至 **15–16**（可选 idiom） | `IOSBookPaginator` |
| 模式一致 | 原文/阅读/讲解/翻译已走 `IOSBodyText` | 对照格与分页 **同一 `readingAttributes`** | 已交付，需回归 |
| 行宽 | 屏宽 − 2×24pt | 竖屏约 **18–24 汉字/行**（随字号） | `bodyHorizontalPadding` |
| 阅读分页 | 顶栏 debounce 300ms | 显隐 chrome 不闪半屏 | `IOSReadingPage`（已交付） |

---

## 执行摘要

| 优化方向 | 要解决的问题 | 第一优先级动作 |
|----------|----------------|----------------|
| **美观大方** | 偶发 padding 不齐、空状态按钮风格不一 | 扫尾 Token；空状态 **bordered** 与快捷条对齐 |
| **布局合理** | 横屏+键盘时可视区变挤；对照表在小屏略密 | 键盘避让回归；对照格 padding 审阅 |
| **按钮统一** | 空状态仍混用 `borderedProminent` | 收敛为 **一套胶囊 + 墨色 tint** |
| **字号行距** | 用户不知手机推荐档 | **iPhone 排版提示** + 设置预览（已有，加 phone 文案） |

**当前代码实测（`IOSLayout.swift`，iPhone）**

| 参数 | iPhone |
|------|--------|
| `bodyHorizontalPadding` | **24pt** |
| `bodyTextTopPadding` | **12pt** |
| `chromeHorizontalPadding` | **12pt** |
| `chromeVerticalPadding` | **12pt** |
| `bottomTabMinHeight` | **44pt** |
| `bottomTabTopPadding` / `bottom` | **6** / **4** |
| 并排 / 侧栏书库 | **否**（Sheet + 系统文件选择器） |
| 阅读 | **单页沉浸**（与 iPad 同逻辑） |

**已与 iPad 共用、iPhone 直接受益**

| 能力 | 说明 |
|------|------|
| `IOSBodyText` 管线 | 原文、阅读、讲解、翻译、分页一致 |
| 阅读顶栏 debounce | A5 |
| `IOSQuickActionButton` | 底栏快捷条 + 阅读关闭/麦克风 bordered |
| 原文长文滚动 | `IOSSourceEditor` 去掉全高 `sizeThatFits` |
| 书库最近打开 | `IOSRecentLibrary` + `IOSLibraryBookList` |

---

## 0. 导读：三大支柱如何落地

| 用户诉求 | 设计含义（可验收） | 主要抓手 |
|----------|-------------------|----------|
| **美观、大方** | 纸墨清晰、对齐整齐、无溢行窄栏 | `IOSPaper`、`IOSPanelChrome`、统一 padding |
| **布局合理、方便** | 一屏一事；底栏定域；热区够用 | `IOSBottomTabBar`、阅读手势、Sheet 书库 |
| **字适中、行距合理** | 阅读=原文同排版；推荐 17–18pt | `IOSBodyText`、`IOSStyleSettingsView` 预览 |

```mermaid
flowchart TB
  subgraph learn [学习态 iPhone 单页]
    S[原文 / 讲解 / 翻译 选一]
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

| 领域 | iPhone 实现要点 |
|------|----------------|
| **布局** | `IOSRootView` 单栏；`usesSideBySide` 恒为 false（宽 < 1000pt）。 |
| **书库** | `document.libraryPresented` → Sheet + `IOSLibraryBookList`（最近 + 本文稿）。 |
| **阅读** | 单页沉浸；`IOSReadingPagedText` + `layoutWidth`。 |
| **正文** | `IOSSourceEditor` / `IOSBodyScrollReader` 共用 `IOSBodyText`。 |
| **导航** | 底栏四页；`IOSTopCommandBar`（⋯ + 麦克风）。 |
| **主题** | 与 Mac 共用 `BookStyleManager`。 |

### 1.2 用户反馈 ↔ 技术根因

| 现象 | 根因 | 状态 |
|------|------|------|
| 长原文滚不动 | `sizeThatFits` 撑满全文高度 | **已修**：内部滚动 + `GeometryReader` |
| 阅读窄栏/不换行 | `layoutWidth` 未锁 | **已修**，需旋转/刘海机回归 |
| 讲解/翻译与阅读排版不一 | 曾用裸 `Text` | **已接** `IOSBodyScrollText` |
| 书库点选无反应 | 侧栏为 iPad；phone 为 Sheet | Sheet 路径：点书关 Sheet **待测** |
| 空状态按钮过大/过艳 | `borderedProminent` | `IOSQuickActionButton`（I-B1 ✅） |

### 1.3 与《iOS 界面设计》差异

| 设计稿 | 设计表述 | 实现 | 文档 |
|--------|----------|------|------|
| 阅读 | 单页全屏 | 一致 | — |
| 左侧换页菜单 | 横屏圆圈菜单 | 底栏；横屏 **仅图标**（I-C1） | — |
| 书库 | 打开目录/文本 | Sheet + 系统选择器 | 本方案 §4.3 |

---

## 2. 总目标与美学基调

### 2.1 气质关键词

**温润纸书 · 墨色端正 · 留白透气 · 控件哑敛**

- **温润**：纸色 `IOSPaper.page`，避免刺白。  
- **端正**：正文 Regular；标题 `semibold`；禁用大面积系统蓝。  
- **透气**：左右 **24pt**；段间距 ≥ 行距的约 1.2 倍。  
- **哑敛**：顶/底栏实色 + 1pt 线；按钮 `.bordered` + `IOSPaper.ink` tint。

### 2.2 操作哲学（iPhone）

| 规则 | 说明 |
|------|------|
| **四钮定乾坤** | 底栏 = 原文、讲解、翻译、阅读。 |
| **一页一事** | 不对照时整屏只看一种心智。 |
| **阅读零助手** | 阅读态无底栏、无全局顶栏命令。 |
| **拇指可达** | 主按钮在底栏或页内下半；顶栏仅 ⋯ 与麦克风。 |

### 2.3 工程约束

1. **Token 单源**：`IOSLayout`、`IOSPaper`、`IOSBodyText`。  
2. **idiom 分支**：`UIDevice.userInterfaceIdiom == .phone` 或 `!isPad`，禁止复制整页 View。  
3. **不堆装饰**：无书脊、皮革；圆角仅胶囊与卡片。  
4. **与 iPad 共享**：先写共用逻辑，再补 `isPad ? … : …` 微调。

---

## 3. 界面美观大方（视觉与空间）

### 3.1 色彩与层次

| 层级 | 用途 | iPhone |
|------|------|--------|
| L0 纸面 | 全文背景 | `IOSPaper.page` |
| L1 面板 | 顶栏、底栏、快捷条 | `IOSPaper.panel` + `panelBorder` |
| L2 正文墨 | 标题、正文 | `IOSPaper.ink` |
| L3 辅助墨 | 页码、状态 | `IOSPaper.inkMuted` |

深色主题：沿用 `IOSColorContrast`；**不**使用 iPad 专属 `padDarkInkExtraBrightness`。

### 3.2 间距节律（`IOSLayout`）

| Token | iPhone | 说明 |
|-------|--------|------|
| `bodyHorizontalPadding` | **24** | 标题、正文、阅读、分页 |
| `bodyTextTopPadding` | **12** | 标题下正文 |
| `chromeHorizontalPadding` | **12** | 顶栏、阅读 chrome |
| `chromeVerticalPadding` | **12** | 顶栏、快捷条竖向 |
| `emptyStateHorizontalPadding` | **24** | 空状态按钮区 |
| `bottomTabMinHeight` | **44** | 底栏触控 |

**对齐验收**：截图拉竖线：**标题左缘 = 正文左缘 = 状态行左缘**。

### 3.3 按钮风格统一

| 场景 | 规范 |
|------|------|
| 页内高频操作 | `IOSQuickActionButton`：`.bordered` + `tint(IOSPaper.ink)` |
| 阅读顶栏 | 关闭、麦克风 **同系** bordered |
| 空状态主按钮 | **目标**：与快捷条一致或 `borderedProminent` 仅用一颗主 CTA，次要用 bordered |
| 底栏 Tab | 图标 + `caption2`；选中 **墨色** + 字重 medium（iPhone 无顶条，与 iPad 区分） |
| 禁止 | 系统蓝链接色大面积铺正文区 |

---

## 4. 布局合理、操作方便

### 4.1 主路径（≤2 步）

| 意图 | 路径 |
|------|------|
| 打开书 | 原文 → 打开文本 / Sheet 书库 |
| 全文讲解 | 底栏讲解 → 全文讲解 |
| 沉浸阅读 | 底栏阅读 → 点按/滑动翻页 |
| 对照 | 讲解/翻译 → 页顶「对照」 |
| 设置 | ⋯ → 设置 |

### 4.2 阅读手势（保持不变）

| 区域 | 占比 | 行为 |
|------|------|------|
| 左 | 20% | 上一页 |
| 中 | 60% | 显隐顶栏 + 页码 |
| 右 | 20% | 下一页 |
| 滑动 | 全宽 | 跟手，阈值约 1/3 屏宽 |

外接键盘：`←` `→` 翻页，`Esc` 退出（与 iPad 共用 C3）。

### 4.3 书库与打开文件

- **Sheet**：`IOSLibraryBookList`（最近 + 本文稿 + 文件夹 `NavigationLink`）。  
- 选中书 → `openBookFromLibrary`（phone：关 Sheet；iPad 另收起侧栏）。  
- **打开文件** → 系统文档选择器（`IOSFilePicker`）。

### 4.4 安全区与机型

| 场景 | 要求 |
|------|------|
| 刘海 / 灵动岛 | 顶栏 `safeAreaInset`，正文不入侵 |
| Home 指示条 | 底栏之上留白，Tab 可点 |
| iPhone SE 窄宽 | 对照表横向滚动或缩小格内 padding **待测** |
| 横屏 | 单列不变；底栏 **仅图标**（I-C1 ✅） |

---

## 5. 文字排版

### 5.1 「大小适中、行距合理」定义

1. **字号**：推荐 **17 或 18**（设置档 14–22 内）。  
2. **字体**：优先 **苹方**；古典内容可选楷体/宋体链。  
3. **行距**：跟预设 `readingLineSpacing`；正文不叠 Bold 长段。  
4. **段距**：全局 `paragraphSpacing` 14；iPhone 目标 **15–16**（可选，与 iPad 16–18 可分级）。

### 5.2 行宽与字数

| 指标 | iPhone 竖屏（约） |
|------|------------------|
| 可用宽 | 屏宽 − 48pt |
| 17pt 字 | 约 **18–24 字/行** |
| 最小字号 | ≥ **16pt** |

### 5.3 排版管线（单源）

```
BookStyleManager.tokens.typography
        ↓
IOSBookPaginator.readingAttributes
        ├─→ 分页 / 阅读绘制 / 原文编辑 / 讲解翻译滚动
        └─→ 设置预览 IOSTypographyPreviewPanel
```

### 5.4 iPhone 首次排版提示（可选）

- 键：`aiBook.ios.phone.typographyHintShown`  
- 文案：建议字号 **17–18**、字体苹方；在 `IOSStyleSettingsView` 顶部 **一次性** 提示（与 iPad 分 key）。

---

## 6. 分页面优化清单

### 6.1 原文（`IOSSourcePage`）

- [x] 长文 `UITextView` 限定高度内滚动  
- [x] 空状态两按钮风格与快捷条统一（I-B1）  
- [x] 状态行/标题严格 `bodyHorizontalPadding`（I-B3）  

### 6.2 讲解 / 翻译

- [x] 长文 `IOSBodyScrollReader`  
- [x] 键盘弹起时讲解追问条避让（I-A3）  
- [x] 空状态主按钮高 **44pt**、样式统一（I-B1 / I-B）  

### 6.3 对照（`IOSCompareList`）

- [ ] iPhone 格内 padding 14 保持；极小屏可略减字号预览  
- [ ] `typingAttributes` 与 `readingAttributes` 绑死（回归）  

### 6.4 阅读（`IOSReadingPage`）

- [x] 顶栏 debounce 重分页  
- [x] 顶栏按钮与 `IOSQuickActionButton` 同系  
- [ ] 页码胶囊在窄屏不遮挡正文（边距审查）  

### 6.5 设置

- [x] 排版预览（`IOSTypographyPreviewPanel`）  
- [ ] iPhone 主题网格保持 **2 列**（或竖屏 1 列可选）  
- [x] iPhone 专属排版提示条（I-A1）  

### 6.6 全局 Chrome

- [x] `IOSQuickActionBar` / 阅读顶栏 `chromeHorizontalPadding`  
- [x] 底栏 **44pt** 热区  
- [x] 顶栏 ⋯ / 麦克风 **44×44** 点按区显式 `contentShape`（I-B2）  

---

## 7. 实施路线图

### 阶段 I-A · 排版提示与键盘避让（高优先级）✅

| ID | 任务 | 文件 |
|----|------|------|
| I-A1 | ~~iPhone 排版一次性提示（17–18pt / 苹方）~~ | `IOSStyleSettingsView.swift` ✅ |
| I-A2 | ~~`paragraphSpacing` iPhone 15pt~~ | `IOSBookPaginator.swift` ✅ |
| I-A3 | ~~讲解追问条键盘避让~~ | `IOSExplanationPage` ✅ |
| I-A4 | ~~Sheet 点书关闭 + 打开失败提示~~ | `IOSRootView` ✅ |

### 阶段 I-B · 美观与按钮统一 ✅

| ID | 任务 |
|----|------|
| I-B1 | ~~原文/讲解/翻译空状态 → `IOSQuickActionButton`~~ ✅ |
| I-B2 | ~~顶栏 ⋯、麦克风 44pt 热区~~ ✅ |
| I-B3 | ~~顶栏竖向/设置预览 padding → `IOSLayout` Token~~ ✅ |
| I-B4 | ~~正文 16pt 下限 + 特大 Dynamic Type 提示~~ ✅ |

### 阶段 I-C · 体验增强 ✅

| ID | 任务 |
|----|------|
| I-C1 | ~~横屏底栏仅图标~~ ✅ |
| I-C2 | ~~选区条 `selectionBarVerticalPadding` + 叠放间距~~ ✅ |
| I-C3 | ~~翻页 `IOSReadingHaptics`~~ ✅ |

---

## 8. 验收标准

### 8.1 设备与场景

iPhone **15 / 15 Pro / SE (3rd)**；竖屏、横屏；浅色/深色主题各一；系统字号「默认 / 特大」。

### 8.2 必过项

**美观、大方**

- [ ] 标题与正文左对齐；无横条溢字。  
- [ ] 主按钮均为墨色 bordered 系，无杂乱系统蓝。  

**布局合理、方便**

- [ ] 底栏与主按钮触控 **≥44pt**。  
- [ ] 阅读 ↔ 学习切换符合 §4.1。  
- [ ] 长原文可顺畅滚到底。  

**字号、行距**

- [ ] 同一段在原文与阅读中排版一致。  
- [ ] 改设置字号后四页正文同步变。  

### 8.3 自动化

- 单元：`IOSLayout` phone 分支、`testBottomTabTouchTargetsMeetIPadSpec`（phone 44pt）  
- UI：`ios.tab.reading`、书库 Sheet 打开样例书  

---

## 9. 与 iPad 边界

| 维度 | iPhone | iPad |
|------|--------|------|
| 并排学习 | **否** | 宽 ≥1000pt |
| 书库 | **Sheet** | `NavigationSplitView` 侧栏 |
| 正文左右留白 | **24pt** | 竖屏 **28pt** |
| 底栏选中态 | 字重/墨色 | + **2pt 顶条**、48pt |
| 推荐字号 | **17–18** | **18–19** |
| 阅读 | 单页沉浸 | 同，边距略大 |

详细 iPad 路线见 [`Ipad优化方案.md`](./Ipad优化方案.md)。

---

## 10. 关键文件索引

| 模块 | 路径 |
|------|------|
| 布局 | `IOSLayout.swift`, `IOSRootView.swift` |
| 阅读 | `IOSReadingPage.swift`, `IOSReadingPagedText.swift`, `IOSBookPaginator.swift` |
| 正文 | `IOSBodyText.swift`, `IOSSourceEditor.swift`, `IOSBodyScrollText.swift` |
| 书库 | `IOSLibraryBookList.swift`, `IOSRecentLibrary.swift` |
| Chrome | `IOSBottomTabBar.swift`, `IOSTopCommandBar.swift`, `IOSQuickActionBar.swift` |
| 设置 | `IOSStyleSettingsView.swift`, `IOSTypographyPreview.swift` |
| 主题 | `BookStyleCatalog.swift`, `BookStyleManager.swift` |

---

## 11. 小结

iPhone 优化的核心是：**在单列、窄屏、拇指操作** 前提下，做到三件事：

1. **美观大方**：Token 化间距，纸墨一致，按钮 **bordered 墨色** 统一。  
2. **布局合理、方便**：底栏定域、阅读沉浸、长文可滚、书库 Sheet 路径短。  
3. **字适中、行距合理**：`IOSBodyText` 全站合流，推荐 **17–18pt** 与苹方/楷体。

共用底座（排版管线、阅读 debounce、快捷按钮、原文滚动）已随 iPad 阶段 A–C 大部分落地；本方案 **I-A / I-B** 聚焦 iPhone 仍缺的 **提示、键盘避让、空状态按钮统一与热区扫尾**。

---

## 附录 A · 优先级矩阵

| 任务 | 用户影响 | 实现成本 | 阶段 |
|------|----------|----------|------|
| 空状态按钮统一 | 高 | 低 | I-B |
| 长文滚动稳定 | 高 | 低 | **已交付** |
| iPhone 排版提示 | 中 | 低 | I-A |
| 键盘避让回归 | 中 | 中 | I-A |
| 横屏底栏仅图标 | 低 | 低 | I-C |
| 翻页触觉 | 低 | 低 | I-C |