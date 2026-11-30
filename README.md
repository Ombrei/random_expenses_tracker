# Finance Tracker (Android)

An offline-first personal finance tracker built with **Flutter**, **Material 3**, and **SQLite**—designed for fast daily expense logging, payday-aligned budgeting, multi-wallet management, and Philippine loan & bill tracking with zero cloud lock-in or account sign-up.

## Key Features

### Payday-Aligned Budgeting & Expense Summaries
- **Semi-Monthly Payday Cycles:** Built around customizable payday dates (defaulting to the **15th & 30th** of each month), plus support for **Monthly (custom start day)** and **Calendar Month** cycles.
- **Payday Countdown & Daily Safe-to-Spend:** Tracks days remaining until the next payday and computes how much you can safely spend per day to stay within budget.
- **One-Click Payday Expense Summary:** Instant breakdown of all expenses per payday period—including total spend, average daily spend, net leftover, ranked category totals, wallet breakdown, and one-tap **Copy / Share** plain-text reports.

### Multiple Wallets & Philippine Bank Presets
- **Starter Wallets:** Pre-configured with **Cash**, **Bank Account**, **E-Wallet**, and **Credit Card**, ready to use or customize right away.
- **27 Philippine Bank & E-Wallet Presets:** Searchable wallet picker with distinctive brand-colored logo badges across major PH traditional banks (**BPI, UnionBank, BDO, Metrobank, LandBank, PNB, Security Bank, RCBC, China Bank, EastWest, PSBank, AUB, DBP**), BSP-licensed digital banks (**MariBank, GoTyme Bank, Maya Bank, CIMB Bank, Tonik, UNO Bank, OwnBank, Netbank, OFBank**), and e-wallets (**GCash, Maya, ShopeePay, GrabPay, Coins.ph**), plus custom wallets.
- **Live Computed Balances & Transfers:** Account balances are computed directly in SQLite from opening balances, income, expenses, and wallet-to-wallet transfers. Unused wallets can be permanently removed, while wallets with transaction history are safely archived and restorable.

### Philippine Loans Tracker & Monthly Bills Tracker
- **26 Philippine Loan Providers + Custom Loan:** Track **SLoan, SPayLater, GLoan, GGives, GCredit, Maya Credit, Maya Personal Loan, LazPayLater, TikTok PayLater, BillEase, Home Credit, Atome, Tala, JuanHand, Cashalo, Skyro, Salmon, AEON Credit, BPI/UnionBank/BDO/CIMB/Tonik Loans, SSS, Pag-IBIG, GSIS**, or any custom lender.
- **Loan Progress & One-Tap Pay:** Displays total remaining debt, due-this-payday totals, installment progress bars, payment history, and a one-tap **Pay** action that deducts from the chosen wallet and logs an expense under **Loans & Debt** (automatically marking loans **Paid Off** once settled).
- **15 Philippine Billers + Custom Bill:** Track **Meralco, VECO, Davao Light, Maynilad, Manila Water, PrimeWater, PLDT Home, Converge ICT, Globe At Home, Sky Fiber, Smart/Globe Postpaid, Condo/HOA Dues, Credit Card Bills, Insurance/HMO**, or custom bills.
- **Variable Bill Payments:** Supports editable monthly amounts when marking bills paid (ideal for variable utilities like electricity and water), automatically logging an expense under **Bills & Utilities** and advancing the due date to next month.

### Fast Logging, Budgets & Recurring Schedules
- **Quick-Add Transactions:** Log **Expenses**, **Income**, and **Transfers** with customizable categories, multi-select `#tags` (with inline tag creation), dates/times, and notes.
- **Searchable Ledger:** Filter transactions by pay period or all time, transaction type, wallet, category, tag, or search text, with swipe-to-delete and Undo.
- **Overall & Category Budgets:** Set pay-period spending limits with configurable warning thresholds (default `80%`) and visual status indicators.
- **Recurring Transactions & Subscriptions:** Supports Daily, Weekly, Bi-weekly, **Semi-monthly (e.g., 15th & 30th)**, Monthly, and Yearly schedules. Due items auto-post on app launch with a dismissible Home banner and one-tap **Undo**.

### Analytics & Data Portability
- **Interactive Charts (`fl_chart`):** Category spending donut chart with ranked percentages and a 6-period income vs. expenses cash-flow bar chart.
- **CSV Import & Export:** Export all transactions to RFC-4180 CSV and share/save backups, or import bank statements using an interactive column mapper and live preview.
- **Offline-First & Private:** All data stays locally on-device in SQLite using integer minor-unit (`centavos`) precision to avoid floating-point rounding errors.
- **Configurable Currency & Theme:** Defaults to **PHP (`₱`)** with configurable currencies and **Material 3** Light, Dark, and System themes.

## Tech Stack
- **Framework:** Flutter (Dart) with Material 3 (`material_ui`) — Android & Web/PWA (iPhone Safari "Add to Home Screen")
- **Architecture:** Layered MVVM (`ChangeNotifier` + `provider`) & Repository pattern
- **Database:** Local SQLite (`sqflite` on mobile, `sqflite_common_ffi_web` / IndexedDB on Web/PWA) with versioned schema migrations and `sqflite_common_ffi` for automated testing
- **Charts & Utilities:** `fl_chart`, `intl`, `csv`, `file_picker`, `path_provider`, `share_plus`, `uuid`, `flutter_launcher_icons`

## Getting Started

```bash
flutter pub get
dart analyze --fatal-infos lib test
flutter test
flutter build apk --release
flutter build web --release
```

- The built Android release APK is output to `build/app/outputs/flutter-apk/app-release.apk`.
- The built Web/PWA bundle is output to `build/web` (deployable to GitHub Pages via `.github/workflows/deploy-web.yml` and installable on iPhone via Safari → **Share** → **Add to Home Screen**).
