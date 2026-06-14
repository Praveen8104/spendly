# Flutter Clean Architecture Build Prompt

Copy and paste the prompt below into Claude (or any other coding assistant) to begin the implementation phase of your Monthly Expense Tracker.

---

```text
Act as a senior mobile developer. We are going to build a premium, glassmorphic Dark Mode Monthly Expense Tracker in Flutter using a .NET-style Clean Architecture (5 layers). The app is offline-first but includes optional Firebase Cloud Sync (Google Auth) and is designed to easily swap to a custom API backend in the future.

Here is the finalized directory structure to create:
- lib/domain/entities/ (Core business logic models)
- lib/domain/value_objects/ (Immutable, identity-less structures)
- lib/domain/repositories/ (Contracts/Interfaces for repos)
- lib/data/models/ (DTOs extending domain entities with JSON serialization)
- lib/data/datasources/ (Local Isar/Hive and Firebase remote sources)
- lib/data/repositories/ (Implements interfaces, handles local/remote sync logic)
- lib/presentation/state/ (BLoC or Cubit state managers)
- lib/presentation/screens/ (Dashboard, Ledger, SplitHub, SettleUp, Settings, Analytics)
- lib/presentation/widgets/ (Premium glassmorphic cards, buttons, charts)

First, please write the Domain layer Value Objects and Entities:
1. Value Objects (compared by value, not reference):
   - Money (double amount, String currency). Overload operators (+, -) to prevent currency mismatch.
   - SplitDetails (String friendId, Money friendShareAmount, bool isSettled).
   - UpiAccount (String id, String label, String upiId, bool isDefault).
   - BudgetValue (double limit, double warningThreshold).

2. Entities (unique identities):
   - Transaction (String id, String title, Money amount, DateTime date, String categoryId, bool isExpense, SplitDetails? splitDetails, DateTime lastUpdated). 
     - Note: Transaction ID must be generated deterministically on creation using a hash of (date + category + amount + title) to prevent duplicates during sync.
   - Category (String id, String name, String iconCode, String colorHex, BudgetValue? budget, bool isActive).
   - Friend (String id, String name, String? profileImageUrl).
   - UserSettings (BudgetValue overallBudget, double monthlySavingsGoal, RolloverPreference rolloverPreference, double accumulatedFlexFundBalance, bool isCloudSyncEnabled).

Please outline these domain structures first and ask me for confirmation before implementing the Data access repositories.
```

---

## Complete Feature & Design Reference

For complete feature specifications, UI mockup layouts, SQL DB schemas, and sync rules to feed to Claude as secondary context, share the companion master plan document:
- Master Plan File: `expense_tracker_master_plan.md`

# Appendix: App Features & UI Components Reference

Include this detailed specification block in your conversation with Claude to provide complete context on how the UI screens, dynamic features, and value options must behave:

```markdown
## 1. App Navigation Tabs & Layout
- 4-tab bottom navigation bar with a prominent, glowing central floating action button (FAB) for adding new transactions.
  1. Home / Dashboard
  2. Analytics / Insights
  [Center FAB: Add Transaction]
  3. Friends Ledger (Split Hub)
  4. Settings / Configurations

## 2. Screen Specifications & Components

### A. Dashboard / Home Tab
- **Net Balance Hero Card**: Glowing glassmorphic container showing Net Available Balance (Total Income - Total Spent) and side-by-side mini indicators for Total Income (+) and Total Expenses (-).
- **Central Budget Progress Ring**: A circular visual tracker showing overall monthly spending percentage and the remaining amount (e.g. "$850.00 left").
- **Savings Goal Widget**: Horizontal green progress bar showing progression towards target monthly savings (e.g., "85% reached").
- **Friends Ledger Summary**: Simple card highlighting "Owed to you: $140.00" and "You owe: $30.00". Tapping goes to the Split Hub.
- **Recent Activity Widget**: Displays a list of the 3 most recent transactions with clean category icons.

### B. Transactions Ledger Tab
- **Sticky Header**: Includes a text search bar and a horizontal scrollable list of filter chips (All, Rent, Food, Drinks, Savings, Friends).
- **Date Grouped History**: Sections labeled "Today", "Yesterday", or specific dates.
- **Transaction Item Rows**: Color-coded amounts (Red for expenses, Green for income) accompanied by category icons and a 👥 badge indicating a split.

### C. Transaction Details Screen
- **Hero Header**: Displays a large category avatar, bold transaction description, colored amount, and date/time timestamp.
- **Meta Cards**: Show tags, custom notes, and payment mode description (e.g., Cash, Credit Card).
- **Dynamic Split Details Card**: Displays who paid, the mathematical division of shares (e.g. "Your share: $20.00, Alex's share: $20.00"), and an unsettled/settled status badge.
- **Actions Drawer**: "Mark as Settled" (clears balance), "Edit", and "Delete".
- **"Request Payment" Button**: Opens the native sharing tray with a pre-filled UPI payment link using the selected UPI account.

### D. Friends Split (Split Hub) & Settle Up
- **Split Hub Summary Card**: Summarizes cumulative totals for "Owed to you" vs. "You owe".
- **Active Friends List**: Shows friends, active balances, recent notes, and custom profile icons.
- **Settle Up Screen**: Opens when clicking a friend. Features checkboxes next to unpaid bills and a green "Record Settle Up" button.
- **QR Code Pay Mode**: Generates a standard UPI QR code or a custom, amount-specific QR code containing your UPI ID and the exact balance amount. Friends can scan your screen using their UPI app (G-Pay, Paytm, PhonePe) to pay on the spot.

### E. Add Transaction Form
- **Input Header**: Large dynamic text field ($0.00) focused on launch with the keyboard active.
- **Segmented Control**: Toggle button for Expense, Income, and Savings transfer.
- **Category Grid**: Grid layout of icon buttons.
- **Dynamic Split Drawer**: Visible only when "Friends Split" category is active. Lets you select friends, choose equal/unequal split styles, and displays a live preview (e.g., "Alex will owe you $20.00").

### F. Analytics Screen
- **Donut Chart**: Interactive category percentages with color-coded divisions.
- **Monthly Trend**: Vertical weekly bar charts tracking spending spikes.
- **Budget Threshold Indicators**: Warning progress bars (turn yellow when approaching 80%, red when exceeded).

### G. Settings & Configurations
- **Profile Card**: Displays name, avatar, and Google account login status.
- **My UPI IDs**: Configure multiple UPI IDs (e.g., HDFC, G-Pay) and assign a default.
- **Category Manager**: Add custom categories (with icon grid and color picker), disable, or reorder.
- **Import/Export Utility**: File picker to import old CSV/Excel sheets with column mapping tools, and data backups (CSV).
- **Rollover Preferences**: Choose what happens to leftover monthly money:
  1. Rollover to next month (adds to limit).
  2. Sweep to Savings (adds to savings progress).
  3. Transfer to Flex Fund (stores in a buffer to cover over-spending months).
```
