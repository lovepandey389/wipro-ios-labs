# Capstone: Personal Expense Tracker (`capstone/`)

## Problem & Target Users
Students or early professionals who want a lightweight SwiftUI app to log daily expenses, filter by category or keyword, track remaining budget, and inspect category totals.

## Key Features
- **Multi-Screen SwiftUI Flow:** Main expense list + budget card, Add Expense modal form, Expense Detail screen, and Category Summary sheet.
- **Model, Store & ViewModel:** `ExpenseEntry`, `ExpenseLedgerStore` protocol, `ExpenseAnalytics`, and `ExpenseTrackerViewModel`.
- **Collection Transformations & Rules:** Filtering by category and search text, descending amount/date sorting, category aggregation, and budget cap alerts.
- **Validation & Empty States:** Rejects blank titles, zero/negative amounts, and amounts above `1,000,000`, with clear messages when no records match.

## Architecture Diagram (Text Overview)
`CapstoneExpenseRootView` / `AddExpenseFormView` / `ExpenseDetailDestinationView` / `CategorySummaryView`
  --> `ExpenseTrackerViewModel` (@MainActor, @Published state)
  --> `ExpenseAnalytics` (validation, filtering, sorting, aggregation) + `ExpenseLedgerStore`

## Setup & Run Steps
1. Open the SwiftUI project in Xcode and include the `capstone/` source files in your app target (and `ExpenseTrackerTests.swift` in your unit test target).
2. Run the app on an iOS Simulator (`Command + R`) and run unit tests (`Command + U`).

## Test Evidence, Limitations & Known Bugs
- **Test Evidence:** 9 unit tests in `ExpenseTrackerTests.swift` verify validation, boundaries, filtering/sorting, category totals, and view-model state updates.
- **Limitations & Known Bugs:** Uses in-memory storage in the starter sample (`InMemoryExpenseStore`), so entries reset on app restart unless backed by persistent storage; no API secrets, private keys, or credentials are stored in this repo.
