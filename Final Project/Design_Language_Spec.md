# Design Language Spec: C+ v2 · Liquid Glass

AI Job Application Assistant (iOS) · Version 1.0 · 2026-12-03

Final artboard: [C+ v2 Liquid Glass](https://claude.ai/artifact/QSTLujD3WFTki9H1bjQHQg#artboard-DirG)

---

## 1. Design Principles

1. **Bright and light, but still a tool.** Job hunting is tiring enough: white backgrounds, mint tones, and light glass, with no dark industrial look. The structure follows native iOS conventions, so there is nothing new to learn.
2. **Louder when urgent, quiet otherwise.** Only things that need the user to act use the warm color (coral). Everything else uses mint, sky blue, or white glass and stays in the background.
3. **One number + one word.** If a number can say it, don't write a sentence. Each item in the overview has one number and one label; details are one tap away.
4. **Clear at first glance.** The Home order is fixed: status → this week's overview → things to do → schedule. No greetings and no decorative illustrations.

---

## 2. Color

### 2.1 Palette

| Token | Hex | Use |
|---|---|---|
| `ink` | `#0F2E2A` | Body text, titles, numbers inside rings |
| `inkSecondary` | `#4D6B64` | Secondary text, unselected tab icons |
| `background` | `#F4FBF8` | Page background |
| `bgGlowMint` | `#C9F2DE` | Radial glow at the top left of the page (gives the glass something to show through) |
| `bgGlowSky` | `#D6ECFF` | Radial glow on the right of the page |
| `mint` | `#3DDC97` | Brand color: selected tab background (22% opacity) |
| `mintDeep` | `#0B7A5C` | Links, selected text, status text |
| `mintRing` | `#1DBF7E` | Replies ring, online status dot |
| `mintTint` | `#D4F6E6` | Replies ring track |
| `mintStage` | `#BDEBD5` | “waiting” segment of the stage bar |
| `coralCard` | `#FFE1D6` | **L1 urgent card background** (must stay solid) |
| `coralPill` | `#FF8A65` | Countdown pill (“27h left”) |
| `coralRing` | `#FF7A52` | Tasks ring |
| `coralText` | `#A8341A` | Deadline text (“Due tomorrow, 6:00 PM”) |
| `coralTextSecondary` | `#5C3B32` | Company and role text on the urgent card |
| `coralSoft` | `#FFF4EF` | L2 this-week task card background |
| `coralSoftBorder` | `#FFD8C9` | L2 card border |
| `coralStage` | `#FF9B7A` | “tests” segment of the stage bar |
| `sky` | `#4BA3E3` | Interview ring, “interview” segment of the stage bar |
| `skyTint` | `#DCEFFF` | Interview ring track, date tile background |
| `neutralStage` | `#D5DEDA` | “closed” segment of the stage bar |
| `glassFill` | White 72% | Glass card fill |
| `glassStroke` | White 95% | Glass card 1px border |

### 2.2 Color Rules

- **Coral only means “you need to act”:** tasks, deadlines, countdowns. Never for decoration, buttons, or brand elements.
- **Sky blue only means “schedule”:** interviews and times.
- **Mint means “brand and progress”:** selected states, replies, online status.
- At most these three hues on one screen at once, plus neutrals.
- Rejections and routine confirmations use no color.

### 2.3 Contrast (calculated)

| Text / Background | Ratio | Result |
|---|---|---|
| `ink` / `background` | 13.8 : 1 | Pass |
| `inkSecondary` / `background` | 5.6 : 1 | Pass |
| `mintDeep` / white | 5.3 : 1 | Pass |
| `coralText` / `coralCard` | 5.4 : 1 | Pass |
| `coralTextSecondary` / `coralCard` | 8.0 : 1 | Pass |
| `ink` / `coralPill` | 6.3 : 1 | Pass |
| `coralText` / `coralSoft` | 6.1 : 1 | Pass |

> Note: `coralRing`, `mintRing`, and `sky` reach only 2.4–2.7 : 1 on white, so **use them for graphics only, never for text**. Every ring has a number and a label next to it, so the information doesn't depend on color alone.

---

## 3. Typography

- **Latin text and numbers: Sora** (geometric sans serif, bundled with the app)
- **Chinese: PingFang SC** (built into the system; Noto Sans SC stands in for it in the design files)
- No serif, handwritten, or monospaced typefaces.

| Role | Size / Weight | Example |
|---|---|---|
| Page title | 30 / Bold 700, tracking -2% | Applications |
| Ring number | 26 / Bold 700, tracking -2% | 10 |
| Card title (L1) | 19 / Semibold 600, tracking -1.5% | Finish the take-home design exercise |
| Section title | 17 / Semibold 600 | Progress |
| Date, row title | 15 / Semibold 600 | Wed, Dec 2 |
| Body, secondary info | 14 / Regular 400 | Parallel Labs, Product Designer |
| Label, ring name | 13 / Semibold 600 | Replies |
| Pill, micro label | 12 / Semibold–Bold | 27h left |

- Use sentence case: capitalize only the first word. **No all-caps labels.**
- Tighten tracking at large sizes and keep it at 0 for small sizes, so large titles look compact and refined.
- The back and more buttons at the top are 44×44 glass circles (meeting the minimum tap target).
- Text sizes follow Dynamic Type: use `Font.custom("Sora", size:, relativeTo:)`.

---

## 4. Layout, Corner Radius, Spacing

| Item | Value |
|---|---|
| Design size | 390 × 844 pt |
| Page side margins | 18 pt (text rows indented another 4 pt) |
| Space between modules | 14 pt (10 pt extra above section titles, 8 pt between a title and its content) |
| Card padding | 16–18 pt |
| Overview panel radius | 30 |
| L1 urgent card radius | 26 |
| Row card radius (L2, interview card) | 22 |
| Date tile radius | 14 |
| Pills, tab bar | Fully rounded |

**Fixed Home order:**

```
┌────────────────────────────┐
│ Wed, Dec 2   (● Mail ...)  │  Status row
│ ┌────────────────────────┐ │
│ │ Progress               │ │  Overview panel (glass)
│ │  (10)    (5)    (3)    │ │  Three rings
│ │ Replies Tasks Interview│ │
│ │ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬  │ │  Thin stage bar
│ └────────────────────────┘ │
│ ┌────────────────────────┐ │
│ │ Due tomorrow  [27h left]│ │  L1 urgent card (solid coral)
│ └────────────────────────┘ │
│ [ Choose interview time Fri]│  L2 this-week card
│ [ Dec 4  Monarch Bank      ]│  Schedule card (glass)
│                            │
│  ( Home   ▢   ▢   ▢ )      │  Floating glass tab bar
└────────────────────────────┘
```

Everything is left aligned except the rings and their labels, which are centered.

---

## 5. Liquid Glass Material

| Use on | Don't use on |
|---|---|
| Bottom tab bar, Progress overview panel, mail status pill, schedule card | L1 urgent card, L2 this-week card (must be solid so they stay readable and prominent) |

Glass values in the design files (SwiftUI uses the system material directly):

- Fill: white gradient from top to bottom, 82% → 60% (tab bar 74% → 56%)
- Border: 1px white gradient, 100% at the top → 45% at the bottom, imitating the highlight on a glass edge
- Inner highlight: 1px white 90% along the top
- Shadow: two layers, `0 1 2` ink 5% + `0 10 28 -10` ink 8%

**Content cards use Surface, not glass:** list rows, timelines, settings groups, form notes, experience entries, and other content cards use a solid 92% white fill + 1px ink 6% border + a very light shadow (`0 1 2` ink 4% + `0 6 18 -6` ink 5%). Glass is kept for navigation, controls, and the overview panel; otherwise the whole page looks gray and muddy.

**L1 urgent card:** keeps its solid coral fill and adds a tinted shadow (`0 10 24 -12` coralRing 22%) and a 1px white inner highlight at the top, lifting it one level above the other cards.

The page background must keep its three soft glows: mint at the top left, sky blue on the right, and pale mint at the bottom left. Without them, the glass looks like plain white cards.

---

## 6. Components

### 6.1 Mail Status Pill
- Position: top right of Home, on the same row as the date.
- Content: green dot + mailbox name + time of the last check. The name follows the mailbox the user connected:
  - Gmail: “Gmail checked 4 min ago”
  - 163 Mail: “163 Mail checked 4 min ago”
  - Several mailboxes: “Mail checked 4 min ago”; tap to see each mailbox's status
- States:
  - Syncing: the dot becomes a spinner
  - Paused: gray dot + “163 Mail paused”
  - Connection failed (for example, the authorization code was revoked): `coralText` text + “Reconnect 163 Mail”; tap to reconnect
- 163 Mail is checked every few minutes, not pushed in real time, so the time text must show the actual last check.

### 6.1b Connect Email (Settings and first-run onboarding)
- Step one: choose the mailbox type from two large side-by-side options: **Gmail** and **163 Mail** (QQ Mail and Outlook can come later).
- Gmail: one primary button, “Continue with Google”, which opens Google's authorization page.
- 163 Mail: a form with:
  - An email address field (label “163 email address”)
  - An authorization code field (label “Authorization code”, shown as a password)
  - A note under the fields: “Use an authorization code, not your 163 password. Create one in 163 Mail: Settings → POP3/SMTP/IMAP → turn on IMAP.”
  - An expandable “How to get a code” with step-by-step instructions
  - Primary button “Connect 163 Mail”; after a successful connection it shows “163 Mail connected”
- Error messages say what went wrong and how to fix it, for example “The authorization code didn’t work. Check that IMAP is turned on in 163 Mail, then create a new code.”
- Every connected mailbox has a “Pause checking” toggle and a “Disconnect” button (`coralText` text) below it.

### 6.2 Progress Overview Panel
- All three rings are **open rings**: size 84, radius 38, line width 8, round caps. Each ring draws only 270°, with the opening at the bottom (from 135° at the lower left to 45° at the lower right).
- The rings show progress, not decoration: the denominator of every ring is the **total number of applications**, and the colored length = number ÷ total applications. The colored part always **starts at the left end of the opening** and runs clockwise upward.
- Inside each ring: a large number on top, small text “of 24” (total applications) below, and a one-word label under the ring.
- The rings are ordered left to right by **the order of the hiring process**: replies come first, tasks only come from replies, and interviews follow tasks (tests, choosing a time). So the numbers always decrease from left to right: Replies ≥ Tasks ≥ Interview.

| Order | Ring | Color | Center number | Colored part |
|---|---|---|---|---|
| 1 | Replies | Mint | Applications that received a reply (including rejections) | Number ÷ total applications |
| 2 | Tasks | Coral | Applications whose reply asks you to do something (test, assignment, choose an interview time, send materials) | Number ÷ total applications |
| 3 | Interview | Sky blue | Applications that reached the interview stage | Number ÷ total applications |

Example (24 applications): Replies 10 (2 tests + 3 interviews + 5 rejections) → Tasks 5 (2 tests + 3 interview scheduling) → Interview 3.
- The rings count all applications, so the panel title is “Progress”, not “This week”. The number of unfinished tasks isn't in the rings; the L1/L2 task cards below show it.

- Thin stage bar: height 8, 3 between segments. Fixed order: waiting → tests → interview → closed. The total is on the left above it and the largest segment's number on the right, with no legend.
- Tapping any ring or the bar opens the matching filtered list.

### 6.3 Task Cards (see Section 7 for levels)
- **L1 urgent card:** solid `coralCard`. The first row has the deadline on the left (`coralText`) and the countdown pill on the right; the task title and company and role are below.
- **L2 this-week card:** `coralSoft` fill with a `coralSoftBorder` border, one row: title and company on the left, weekday on the right.
- Tapping any task card opens Task Details.

### 6.4 Schedule Card
- Glass card. A 46×46 date tile on the left (`skyTint` fill, month on top, day below), with the company name and time on the right.

### 6.5 Floating Tab Bar
- Height 62, 22 from the left, right, and bottom edges, fully rounded glass.
- Four tabs: Home, Applications, Experience, Settings.
- Selected tab: 22% mint pill background, icon plus text, text in `mintDeep`.
- Unselected tabs: icon only, in `inkSecondary`.
- Implementation: use the system `TabView` (iOS 26 shows it as a floating glass bar automatically); don't draw it by hand.

### 6.6 Buttons (to be validated on other screens)
- Primary button: solid `mintDeep`, white text, fully rounded, at least 44 tall.
- Secondary button: glass fill, `mintDeep` text.
- The button that completes a task always says “Mark as done”, and the confirmation after completing also says “Done”.

---

## 7. Alert Levels

| Level | Condition | Style | Place on Home |
|---|---|---|---|
| L1 Do now | Due within 48 hours and not completed | Large solid coral card + countdown pill | First card below the overview panel |
| L2 Do this week | Due within 7 days | Light coral row card | Below L1 |
| L3 Worth reading | Recruiter replies, interview invitations | Glass card + sky blue dot | Applications and Recent |
| L4 Record update only | Confirmations, rejections | Gray text, no fill | Only in the application's detail timeline |

Rules (from the proposal):
- **Acknowledged ≠ Completed.** Reading a task or tapping Acknowledged doesn't remove the card; only “Mark as done” does.
- A rejection is notified once and never becomes a task card.

---

## 8. Icons
- Use **SF Symbols** at Regular weight (Semibold when selected).
- Tab icons: `house`, `folder`, `book.closed`, `slider.horizontal.3`.
- No emoji or illustrated icons.

---

## 9. Copy Tone
- Interface text is in English, sentence case, short and direct.
- Labels are one word or a short phrase: “Replies”, “Tasks”, “Interview”.
- Prefer relative times: “Due tomorrow, 6:00 PM”, “27h left”, “4 min ago”.
- No greetings and no motivational slogans. Empty states tell the user what to do next, for example “No tasks this week. Add an application to start.”

---

## 10. SwiftUI Starter Code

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

// Overview panel: iOS 26 Liquid Glass
struct WeekPanel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .glassEffect(.regular, in: .rect(cornerRadius: 30))
    }
}

// Open ring: number / total applications, filled from the lower-left end
struct StatRing: View {
    let value: Int
    let total: Int
    let label: String
    let color: Color
    let track: Color
    private let sweep = 0.75   // 270°, opening at the bottom
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                ZStack {
                    Circle().trim(from: 0, to: sweep)
                        .stroke(track, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    Circle().trim(from: 0, to: sweep * min(Double(value) / Double(max(total, 1)), 1))
                        .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                }
                .rotationEffect(.degrees(135)) // Rotate only the ring: move the start to the lower left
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

// Floating glass tab bar: use the system TabView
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

> `.glassEffect` and the new `Tab` syntax require iOS 26 / Xcode 26. To support older systems, the glass can fall back to `.background(.ultraThinMaterial, in: .rect(cornerRadius: 30))`. `HomeView` is the Home screen itself and isn't written out here.

---

## 11. Still Open
- Dark mode colors.
- Applications, Task Details, Experience Library, Interview Prep, and Settings haven't been drawn with this spec yet.
- Home Screen widget (showing the L1 urgent task or the next interview): direction decided, low priority.
- Form components such as buttons, text fields, and toggles need to be validated on other screens (the 163 Mail connection form is the first case).
- Original 163 emails can't be opened on the 163 website, so “View Original Email” needs to show the saved original text inside the app. The style of that screen hasn't been designed yet.
