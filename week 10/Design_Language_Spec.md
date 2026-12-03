# 设计语言规范：C+ v2 · Liquid Glass

AI Job Application Assistant（iOS）· 版本 1.0 · 2026-12-03

定稿画板：[C+ v2 Liquid Glass](https://claude.ai/artifact/QSTLujD3WFTki9H1bjQHQg#artboard-DirG)

---

## 1. 设计原则

1. **明亮、轻松，但像一个工具。** 求职已经够累了：白底、薄荷色调、浅色玻璃，不用灰暗的工业风。骨架遵循 iOS 原生习惯，用户不需要学习。
2. **越急越显眼，平时安静。** 只有“需要你动手”的事才用暖色（珊瑚橘）。其余信息都用薄荷绿、天空蓝或白色玻璃，退到背景里。
3. **一个数字 + 一个词。** 能用数字说清楚的，就不写句子。总览区每项只有一个数字和一个标签，点进去再看明细。
4. **第一眼就知道是什么。** 首页顺序固定：状态 → 本周总览 → 要做的事 → 日程。不放问候语，不放装饰插画。

---

## 2. 颜色

### 2.1 色板

| Token | Hex | 用途 |
|---|---|---|
| `ink` | `#0F2E2A` | 正文、标题、圆环中的数字 |
| `inkSecondary` | `#4D6B64` | 次要文字、未选中的导航图标 |
| `background` | `#F4FBF8` | 页面底色 |
| `bgGlowMint` | `#C9F2DE` | 页面左上角的径向光（让玻璃有东西可透） |
| `bgGlowSky` | `#D6ECFF` | 页面右侧的径向光 |
| `mint` | `#3DDC97` | 品牌主色：导航选中底（22% 透明度） |
| `mintDeep` | `#0B7A5C` | 链接、选中文字、状态文字 |
| `mintRing` | `#1DBF7E` | Replies 圆环、在线状态圆点 |
| `mintTint` | `#D4F6E6` | Replies 圆环轨道 |
| `mintStage` | `#BDEBD5` | 阶段条里的 “waiting” 段 |
| `coralCard` | `#FFE1D6` | **L1 紧急卡底色**（必须保留实色） |
| `coralPill` | `#FF8A65` | 倒计时胶囊（“27h left”） |
| `coralRing` | `#FF7A52` | Tasks 圆环 |
| `coralText` | `#A8341A` | 截止时间文字（“Due tomorrow, 6:00 PM”） |
| `coralTextSecondary` | `#5C3B32` | 紧急卡上的公司、职位文字 |
| `coralSoft` | `#FFF4EF` | L2 本周任务卡底色 |
| `coralSoftBorder` | `#FFD8C9` | L2 卡描边 |
| `coralStage` | `#FF9B7A` | 阶段条里的 “tests” 段 |
| `sky` | `#4BA3E3` | Interview 圆环、阶段条 “interview” 段 |
| `skyTint` | `#DCEFFF` | Interview 圆环轨道、日期小方块底 |
| `neutralStage` | `#D5DEDA` | 阶段条里的 “closed” 段 |
| `glassFill` | 白色 72% | 玻璃卡填充 |
| `glassStroke` | 白色 95% | 玻璃卡 1px 描边 |

### 2.2 颜色规则

- **珊瑚橘只表示“要你动手”**：任务、截止日期、倒计时。不用在装饰、按钮或品牌元素上。
- **天空蓝只表示“日程”**：面试、时间。
- **薄荷绿表示“品牌和进展”**：选中状态、回复、在线状态。
- 一屏里最多同时出现这三种色相，再加中性色。
- 拒信、普通确认信不使用任何彩色。

### 2.3 对比度（已计算）

| 文字 / 背景 | 对比度 | 结论 |
|---|---|---|
| `ink` / `background` | 13.8 : 1 | 通过 |
| `inkSecondary` / `background` | 5.6 : 1 | 通过 |
| `mintDeep` / 白 | 5.3 : 1 | 通过 |
| `coralText` / `coralCard` | 5.4 : 1 | 通过 |
| `coralTextSecondary` / `coralCard` | 8.0 : 1 | 通过 |
| `ink` / `coralPill` | 6.3 : 1 | 通过 |
| `coralText` / `coralSoft` | 6.1 : 1 | 通过 |

> 注意：`coralRing`、`mintRing`、`sky` 在白底上只有 2.4–2.7 : 1，**只能用作图形，不能用来写文字**。每个圆环旁边都有数字和标签，所以信息不依赖颜色本身。

---

## 3. 字体

- **英文 / 数字：Sora**（几何无衬线，需要打包进 app）
- **中文：PingFang SC**（系统自带；设计稿中用 Noto Sans SC 代替）
- 不使用衬线体、手写体或等宽字体。

| 角色 | 字号 / 字重 | 示例 |
|---|---|---|
| 页面大标题 | 30 / Bold 700，字距 -2% | Applications |
| 圆环数字 | 26 / Bold 700，字距 -2% | 10 |
| 卡片标题（L1） | 19 / Semibold 600，字距 -1.5% | Finish the take-home design exercise |
| 分区标题 | 17 / Semibold 600 | Progress |
| 日期、行标题 | 15 / Semibold 600 | Wed, Dec 2 |
| 正文、次要信息 | 14 / Regular 400 | Parallel Labs, Product Designer |
| 标签、圆环名称 | 13 / Semibold 600 | Replies |
| 胶囊、微型标签 | 12 / Semibold–Bold | 27h left |

- 首字母大写只用在句首（sentence case），**不使用全大写标签**。
- 大字号收紧字距，小字号保持 0，大标题看起来更紧凑、更有质感。
- 顶部返回、更多按钮是 44×44 的玻璃圆钮（满足最小点击区域）。
- 字号要跟随 Dynamic Type 缩放：用 `Font.custom("Sora", size:, relativeTo:)`。

---

## 4. 布局、圆角、间距

| 项 | 数值 |
|---|---|
| 设计尺寸 | 390 × 844 pt |
| 页面左右边距 | 18 pt（文字行再缩进 4 pt） |
| 模块之间间距 | 14 pt（分区标题上方再多留 10 pt，标题和内容之间 8 pt） |
| 卡片内边距 | 16–18 pt |
| 总览面板圆角 | 30 |
| L1 紧急卡圆角 | 26 |
| 一行卡片圆角（L2、面试卡） | 22 |
| 日期小方块圆角 | 14 |
| 胶囊、导航 | 全圆角 |

**首页固定顺序：**

```
┌────────────────────────────┐
│ Wed, Dec 2   (● Mail ...)  │  状态行
│ ┌────────────────────────┐ │
│ │ Progress               │ │  总览面板（玻璃）
│ │  (10)    (5)    (3)    │ │  三个圆环
│ │ Replies Tasks Interview│ │
│ │ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬  │ │  阶段细条
│ └────────────────────────┘ │
│ ┌────────────────────────┐ │
│ │ Due tomorrow  [27h left]│ │  L1 紧急卡（珊瑚橘实底）
│ └────────────────────────┘ │
│ [ Choose interview time Fri]│  L2 本周卡
│ [ Dec 4  Monarch Bank      ]│  日程卡（玻璃）
│                            │
│  ( Home   ▢   ▢   ▢ )      │  悬浮玻璃导航
└────────────────────────────┘
```

所有内容左对齐，只有圆环和圆环标签居中。

---

## 5. Liquid Glass 材质

| 用在 | 不用在 |
|---|---|
| 底部导航胶囊、Progress 总览面板、邮箱状态胶囊、日程卡 | L1 紧急卡、L2 本周卡（必须是实色，保证可读和醒目） |

设计稿里的玻璃参数（SwiftUI 中直接用系统材质代替）：

- 填充：白色从上到下渐变，82% → 60%（导航 74% → 56%）
- 描边：1px 白色渐变，顶部 100% → 底部 45%，模拟玻璃边缘的高光
- 内高光：顶部 1px 白色 90%
- 阴影：两层，`0 1 2` ink 5% + `0 10 28 -10` ink 8%

**内容卡片不用玻璃，用 Surface：** 列表行、时间线、设置分组、表单说明、经历条目等内容卡片用白色 92% 实底 + 1px ink 6% 细描边 + 很轻的阴影（`0 1 2` ink 4% + `0 6 18 -6` ink 5%）。玻璃只留给导航、控件和总览面板，否则整页发灰发脏。

**L1 紧急卡：** 珊瑚橘实底不变，加一层带颜色的阴影（`0 10 24 -12` coralRing 22%）和顶部 1px 白色内高光，让它比其他卡片高一层。

页面背景必须保留左上角薄荷色、右侧天空蓝和左下角淡薄荷色三处柔和光晕，否则玻璃看起来就是普通白卡。

---

## 6. 组件

### 6.1 邮箱状态胶囊
- 位置：首页右上角，和日期同一行。
- 内容：绿色圆点 + 邮箱名 + 上次检查时间。邮箱名跟着用户连接的邮箱变：
  - Gmail：“Gmail checked 4 min ago”
  - 163 邮箱：“163 Mail checked 4 min ago”
  - 连了多个邮箱：“Mail checked 4 min ago”，点开再看每个邮箱的状态
- 状态：
  - 同步中：圆点换成转圈图标
  - 已暂停：灰色圆点 + “163 Mail paused”
  - 连接失败（比如授权码被撤销）：`coralText` 文字 + “Reconnect 163 Mail”，点一下进入重新连接
- 163 邮箱是每隔几分钟检查一次，不是实时推送，所以时间文字要如实显示上次检查时间。

### 6.1b 连接邮箱（Settings 和首次引导）
- 第一步：选择邮箱类型，两个并列的大选项：**Gmail** 和 **163 Mail**（以后可加 QQ Mail、Outlook）。
- Gmail：一个主按钮 “Continue with Google”，跳转到 Google 授权页。
- 163 Mail：一个表单，包含：
  - 邮箱地址输入框（标签 “163 email address”）
  - 授权码输入框（标签 “Authorization code”，以密码形式显示）
  - 输入框下方的说明：“Use an authorization code, not your 163 password. Create one in 163 Mail: Settings → POP3/SMTP/IMAP → turn on IMAP.”
  - 一个可展开的 “How to get a code” 分步说明
  - 主按钮 “Connect 163 Mail”；连接成功后提示 “163 Mail connected”
- 错误提示要说清楚原因和怎么改，例如 “The authorization code didn’t work. Check that IMAP is turned on in 163 Mail, then create a new code.”
- 已连接的邮箱下方都有 “Pause checking” 开关和 “Disconnect” 按钮（`coralText` 文字）。

### 6.2 Progress 总览面板
- 三个圆环都是**开口圆环**：尺寸 84，半径 38，线宽 8，圆头端点。圆环只画 270°，开口在正下方（左下 135° 到右下 45°）。
- 圆环是进度，不是装饰：每个圆环的分母都是**总投递数**，彩色部分的长度 = 数字 ÷ 总投递数。彩色部分一律**从开口左端开始**，顺时针往上走。
- 圆环里：上面是大数字，下面是小字 “of 24”（总投递数），圆环下方是一个词的标签。
- 三个圆环按**求职流程的先后顺序**从左到右排：先收到回复，回复里才会有任务，任务（测试、选时间）之后才会有面试。所以数字一定是从左到右递减：Replies ≥ Tasks ≥ Interview。

| 顺序 | 圆环 | 颜色 | 中间数字 | 彩色部分 |
|---|---|---|---|---|
| 1 | Replies | 薄荷绿 | 收到回复的申请数（包括拒信） | 数字 ÷ 总投递数 |
| 2 | Tasks | 珊瑚橘 | 回复里要求你做事的申请数（测试、作业、选面试时间、补材料） | 数字 ÷ 总投递数 |
| 3 | Interview | 天空蓝 | 进入面试阶段的申请数 | 数字 ÷ 总投递数 |

示例（24 份申请）：Replies 10（2 个测试 + 3 个面试 + 5 封拒信）→ Tasks 5（2 个测试 + 3 个约面试）→ Interview 3。
- 圆环统计的是全部申请，所以面板标题是 “Progress”，不是 “This week”。还没完成的任务数量不放在圆环里，由下面的 L1/L2 任务卡展示。

- 阶段细条：高 8，段间距 3。顺序固定为 waiting → tests → interview → closed。上方左边写总数，右边写最大一段的数字，不加图例。
- 点击任意圆环或细条，进入对应的筛选列表。

### 6.3 任务卡（见第 7 节层级）
- **L1 紧急卡**：`coralCard` 实底。第一行左边是截止时间（`coralText`），右边是倒计时胶囊；下面是任务标题和公司、职位。
- **L2 本周卡**：`coralSoft` 底加 `coralSoftBorder` 描边，一行：左边标题加公司，右边星期几。
- 点击任意任务卡进入 Task Details。

### 6.4 日程卡
- 玻璃卡。左边是 46×46 的日期小方块（`skyTint` 底，上面月份、下面日期），右边是公司名和时间。

### 6.5 悬浮导航
- 高 62，距离左右和底部各 22，全圆角玻璃。
- 四个标签页：Home、Applications、Experience、Settings。
- 选中页：薄荷 22% 底色胶囊，图标加文字，文字用 `mintDeep`。
- 未选中页：只显示图标，颜色 `inkSecondary`。
- 实现：用系统 `TabView`（iOS 26 会自动显示成悬浮玻璃样式），不要自己画。

### 6.6 按钮（待在其他页面验证）
- 主按钮：`mintDeep` 实底、白字、全圆角，高度至少 44。
- 次按钮：玻璃底、`mintDeep` 文字。
- 完成任务的按钮文案统一用 “Mark as done”，完成后的提示也用 “Done”。

---

## 7. 提醒层级

| 层级 | 条件 | 样式 | 首页位置 |
|---|---|---|---|
| L1 马上要做 | 48 小时内截止，且没有完成 | 珊瑚橘实底大卡 + 倒计时胶囊 | 总览面板下面第一张 |
| L2 本周要做 | 7 天内截止 | 淡橘色一行卡 | L1 下面 |
| L3 值得读 | HR 回复、面试邀请 | 玻璃卡 + 天空蓝圆点 | Applications 和 Recent |
| L4 只更新记录 | 确认信、拒信 | 灰字，没有底色 | 只出现在申请详情的时间线里 |

规则（来自 proposal）：
- **Acknowledged ≠ Completed。** 已读或点了 Acknowledged，卡片也不会消失，只有点 “Mark as done” 才会移出。
- 拒信只通知一次，不会变成任务卡。

---

## 8. 图标
- 使用 **SF Symbols**，字重用 Regular（选中态用 Semibold）。
- 导航图标：`house`、`folder`、`book.closed`、`slider.horizontal.3`。
- 不使用 emoji 或插画式图标。

---

## 9. 文案语气
- 界面文字用英文，sentence case，简短直接。
- 标签只用一个词或短语：“Replies”、“Tasks”、“Interview”。
- 时间优先写相对时间：“Due tomorrow, 6:00 PM”、“27h left”、“4 min ago”。
- 不写问候语，不写鼓励口号；空状态要告诉用户下一步做什么，例如 “No tasks this week. Add an application to start.”。

---

## 10. SwiftUI 起步代码

```swift
import SwiftUI

extension Color {
    static let ink = Color(hex: 0x0F2E2A)
    static let inkSecondary = Color(hex: 0x4D6B64)
    static let appBackground = Color(hex: 0xF4FBF8)
    static let mint = Color(hex: 0x3DDC97)
    static let mintDeep = Color(hex: 0x0B7A5C)
    static let mintRing = Color(hex: 0x1DBF7E)
    static let coralCard = Color(hex: 0xFFE1D6)
    static let coralPill = Color(hex: 0xFF8A65)
    static let coralRing = Color(hex: 0xFF7A52)
    static let coralText = Color(hex: 0xA8341A)
    static let coralSoft = Color(hex: 0xFFF4EF)
    static let sky = Color(hex: 0x4BA3E3)
    static let skyTint = Color(hex: 0xDCEFFF)

    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

// 总览面板：iOS 26 Liquid Glass
struct WeekPanel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .glassEffect(.regular, in: .rect(cornerRadius: 30))
    }
}

// 开口圆环：数字 / 总投递数，从左下端开始填色
struct StatRing: View {
    let value: Int
    let total: Int
    let label: String
    let color: Color
    let track: Color
    private let sweep = 0.75   // 270°，开口在正下方
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                ZStack {
                    Circle().trim(from: 0, to: sweep)
                        .stroke(track, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    Circle().trim(from: 0, to: sweep * min(Double(value) / Double(max(total, 1)), 1))
                        .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                }
                .rotationEffect(.degrees(135)) // 只转圆环：起点转到左下
                .padding(4)
                VStack(spacing: 0) {
                    Text("\(value)").font(.custom("Sora", size: 26, relativeTo: .title)).bold()
                    Text("of \(total)").font(.custom("Sora", size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.inkSecondary)
                }
            }
            .frame(width: 84, height: 84)
            Text(label).font(.custom("Sora", size: 13, relativeTo: .footnote)).fontWeight(.semibold)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value) of \(total)")
    }
}

// 悬浮玻璃导航：直接用系统 TabView
struct RootView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { HomeView() }
            Tab("Applications", systemImage: "folder") { Text("Applications") }
            Tab("Experience", systemImage: "book.closed") { Text("Experience") }
            Tab("Settings", systemImage: "slider.horizontal.3") { Text("Settings") }
        }
        .tint(.mintDeep)
    }
}
```

> `.glassEffect` 和新的 `Tab` 写法需要 iOS 26 / Xcode 26。如果要支持更老的系统，玻璃效果可以退回 `.background(.ultraThinMaterial, in: .rect(cornerRadius: 30))`。`HomeView` 是首页本身，这里没有写出来。

---

## 11. 还没定的事
- 深色模式配色。
- Applications、Task Details、Experience Library、Interview Prep、Settings 这几页还没有按这套规范画。
- 主屏幕小组件（显示 L1 紧急任务或下一场面试）：方向已确定，优先级低。
- 按钮、输入框、开关等表单组件，需要在其他页面里验证（163 Mail 的连接表单是第一个用例）。
- 163 Mail 的原始邮件不能跳转到 163 网站，“View Original Email” 需要在 app 内显示保存下来的原文，这个页面的样式还没设计。
