# 💰 FinTrack

A modern Flutter-based personal finance tracker that helps users manage income, expenses, budgets, and spending insights with an elegant Material 3 interface.

---

## ✨ Features

### 📊 Dashboard
- View total balance
- Monthly income and expenses
- Budget tracking
- Budget warning alerts
- Recent transactions

### 💵 Transaction Management
- Add income and expense transactions
- Edit existing transactions
- Delete transactions with swipe gesture
- Category-based organization
- Add notes
- Select custom transaction dates

### 📜 Transaction History
- Search transactions
- Filter by:
  - All
  - Income
  - Expenses
  - Subscriptions
- Transactions grouped by date
- Daily expense summaries

### 📈 Statistics
- Interactive spending charts
- Category-wise expense breakdown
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

- 🏠 Home
- ➕ Add Transaction
- 📜 History
- 📊 Statistics
- ✏️ Edit Transaction Bottom Sheet

---

# 🛠️ Tech Stack

- Flutter
- Dart
- Hive
- Material 3
- Google Fonts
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
    └── edit_transaction_sheet.dart
```

---

# 🚀 Getting Started

## Prerequisites

- Flutter SDK (Latest Stable)
- Dart SDK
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

---

# 📦 Dependencies

```yaml
flutter
hive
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
