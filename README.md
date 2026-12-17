# 💰 FinTrack

A modern Flutter-based personal finance tracker that helps users manage income, expenses, budgets, and spending insights with an elegant Material 3 interface.

---

## ✨ Features

### 📊 Dashboard
- View total balance
- All-time income and expenses
- Monthly budget tracking (tap to change)
- Budget warning alerts
- Recent transactions

### 💵 Transaction Management
- Add expenses, income and subscriptions
- Optional title for each transaction (falls back to the category name)
- Edit existing transactions (tap any transaction)
- Delete transactions with swipe gesture
- Category-based organization
- Add notes
- Select custom transaction dates

### 📜 Transaction History
- Search by title, category or notes
- Filter by:
  - All
  - Income
  - Expenses
  - Subscriptions
- Transactions grouped by date
- Daily expense summaries

### 📈 Statistics
- Interactive spending charts
- This month's expense breakdown by category
- Last 6 months spending analysis
- Smart financial insights
- Monthly spending overview

### 📄 PDF Reports
- Generate professional monthly reports
- Income vs Expense summary
- Budget analysis
- Transaction list
- Export PDF to device

### 💾 Local Storage
- Offline support
- Persistent data using Hive
- Automatic data loading on app startup

---

# 📱 Screens

- 🏠 Overview — balance, monthly budget, recent activity
- 📜 History — search, filters, entries grouped by day
- 📊 Stats — category donut, last 6 months, insight, PDF export
- ➕ Log Entry — full-screen add flow (opened from the **Add** button on every tab)
- ✏️ Edit sheet (tap any entry) · ⚙️ Settings sheet (account button)

Design: "FinTrack Simple" — Instrument Serif / Instrument Sans / Spline Sans Mono,
deep-green palette, outlined cards, 3-tab navigation.

---

# 🛠️ Tech Stack

- Flutter
- Dart
- Hive
- Material 3
- Google Fonts (Instrument Serif, Instrument Sans, Spline Sans Mono)
- FL Chart
- PDF
- Path Provider
- Open FileX
- Intl

---

# 📂 Project Structure

```
lib/
│
├── main.dart
│
├── models/
│   └── transaction.dart
│
├── screens/
│   ├── home_screen.dart
│   ├── add_screen.dart
│   ├── history_screen.dart
│   └── stats_screen.dart
│
├── services/
│   └── report_service.dart
│
├── store/
│   └── app_store.dart
│
├── theme/
│   └── app_theme.dart
│
└── widgets/
    ├── transaction_tile.dart
    ├── edit_transaction_sheet.dart
    ├── form_widgets.dart      # type tabs, category pills, date chip, text field
    ├── settings_sheet.dart    # budget + delete all data
    └── ui.dart                # header, pill buttons, cards, empty states

assets/
└── fonts/                     # Noto Sans, used by the PDF so ₹ renders

test/
└── transaction_test.dart
```

---

# 🚀 Getting Started

## Prerequisites

- Flutter SDK 3.32 or newer (Dart 3.8+)
- Android Studio or VS Code

---

## Installation

Clone the repository

```bash
git clone https://github.com/Akram23679/fintrack.git
```

Navigate into the project

```bash
cd fintrack
```

Install dependencies

```bash
flutter pub get
```

Run the application

```bash
flutter run
```

Run the tests

```bash
flutter test
```

---

# 📦 Dependencies

```yaml
flutter
hive_flutter
google_fonts
intl
fl_chart
pdf
path_provider
open_filex
```

---

# 🎯 Key Features

✔ Budget Management

✔ Income Tracking

✔ Expense Tracking

✔ Transaction Editing

✔ Search & Filters

✔ Spending Analytics

✔ Monthly Reports

✔ Local Database

✔ Material 3 Design

✔ Offline Support

---

# 📸 Screenshots

Add screenshots here.

```
screenshots/
    home.png
    add.png
    history.png
    stats.png
```

---

# 🔮 Future Improvements

- Cloud Backup
- Authentication
- Dark Mode
- Multiple Wallets
- Currency Selection
- Recurring Transactions
- Expense Notifications
- CSV/Excel Export
- Data Synchronization

---

# 🤝 Contributing

Contributions are welcome!

1. Fork the repository
2. Create your feature branch

```bash
git checkout -b feature/new-feature
```

3. Commit your changes

```bash
git commit -m "Add new feature"
```

4. Push to the branch

```bash
git push origin feature/new-feature
```

5. Open a Pull Request

---

# 📄 License

This project is licensed under the MIT License.

---

# 👨‍💻 Author

**Ali Akram**

If you found this project useful, don't forget to ⭐ the repository!
