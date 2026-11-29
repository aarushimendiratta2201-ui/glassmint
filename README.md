# glassmint

**A calm budgeting app for students.** Glassmint turns a semester's worth of money into one simple answer: *how much can I safely spend today?* It warns you before you overspend and suggests how to fix it.

Designed with a Frutiger Zen look: soft blues and greens, frosted-glass cards, and light, airy spacing.


> **Status:** working prototype. Data lives in memory only (a refresh resets it), and there is no backend yet.

## Why Glassmint?

Most budgeting apps assume a monthly paycheck. Students usually get a lump sum for a whole semester, and small daily purchases like coffee quietly break the plan. Glassmint reserves your fixed costs first, then spreads what's left over the days you have remaining.

## Features

- **Setup survey:** enter your funds, choose Monthly or Semester, add fixed costs (rent, books, phone, savings), and enter what you've already spent.
- **Midway-through-the-period math:** the budget is calculated from today's date, so you can start in week 7 and still get an accurate number.
- **Safe to spend:** daily and weekly allowances based on the money you have left.
- **Log a purchase:** custom name, amount, date, and 13 categories.
- **Fixed vs. flexible costs:** rent, books, and phone payments draw from reserved buckets (shown as *paid / left*). Everything else comes out of your flexible pool and changes your daily number.
- **Quick-add:** one-tap presets for common purchases.
- **Overspend alert:** flags a category when weekly spending runs hot, projects the overspend, and shows the daily cap to get back on track.
- **Auto-rebalance:** move $25 from a lower-priority bucket to the overspent one.
- **Student savings tips:** suggestions that appear when a category runs hot.
- **Charts:** a budget-vs-time ring, a spending-pace line (ideal vs. actual), and category progress bars.

## How the math works

```
flexible pool   = income − fixed costs − flexible spending so far
daily allowance = flexible pool ÷ days left
weekly allowance = daily allowance × min(7, days left)
ideal pace      = flexible budget × (day ÷ total days)
```

Category budgets are a percentage split of the flexible budget (for example, groceries 20%, dining 25%).

**Overspend check:** a category is flagged when its spending in the last 7 days is more than 115% of its weekly budget.

```
projected overspend = (weekly spend − weekly budget) × weeks left
suggested daily cap = remaining category budget ÷ days left
```

This is a rule-based pace check, not machine learning. Smarter forecasting is on the roadmap.

## Tech stack

| Layer | Tools |
|---|---|
| Web prototype | HTML, CSS, vanilla JavaScript (single file), inline SVG charts |
| Mobile app | Flutter (Dart), `ChangeNotifier` for state, `CustomPainter` for charts |
| Styling | CSS variables, `backdrop-filter` glass effect, light and dark themes |
| Data | In memory (no backend yet) |

## Getting started

### Web prototype
Open `prototype/glassmint.html` in any modern browser.

### Flutter app
```bash
flutter pub get
flutter run            # pick a device, or use: flutter run -d chrome
```
Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install).

## Project structure

```
glassmint/
├── lib/main.dart              # Flutter app (state, screens, charts)
├── prototype/glassmint.html   # single-file web prototype
└── README.md
```

## Roadmap

- [ ] **Backend and accounts:** Supabase (Postgres + auth), with row-level security so each user only sees their own data
- [ ] **Deployment:** CI with GitHub Actions, web hosting, and test builds for iOS and Android
- [ ] **Smarter forecasting:** recent-spending average and a probability of overspending
- [ ] **CSV import** with auto-categorization, and bank linking later
- [ ] Irregular income, such as financial aid and paychecks
- [ ] Savings goals and push notifications
- [ ] Shared costs for roommates
