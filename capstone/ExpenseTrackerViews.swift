import SwiftUI

struct CapstoneExpenseRootView: View {
    @StateObject private var viewModel = ExpenseTrackerViewModel(
        store: InMemoryExpenseStore(initialEntries: [
            ExpenseEntry(title: "Metro Pass", amount: 650, category: .transit, note: "Monthly commuter card"),
            ExpenseEntry(title: "Lunch Bowl", amount: 220, category: .food, note: "Campus cafeteria")
        ])
    )
    @State private var showingAddSheet = false
    @State private var showingSummarySheet = false

    var body: some View {
        NavigationStack {
            List {
                Section("Budget Overview") {
                    LabeledContent("Total Spent", value: String(format: "%.2f", viewModel.totalSpent))
                    LabeledContent("Budget Cap", value: String(format: "%.2f", viewModel.monthlyBudgetCap))
                    LabeledContent("Remaining", value: String(format: "%.2f", viewModel.remainingBudget))
                        .foregroundStyle(viewModel.isOverBudget ? .red : .green)
                }

                Section("Filter by Category") {
                    Picker("Category", selection: $viewModel.selectedCategory) {
                        Text("All Categories").tag(ExpenseCategory?.none)
                        ForEach(ExpenseCategory.allCases) { category in
                            Text(category.rawValue).tag(ExpenseCategory?.some(category))
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Expenses (\(viewModel.visibleEntries.count))") {
                    if viewModel.visibleEntries.isEmpty {
                        Text("No matching expenses. Tap Add Expense or clear your filter.")
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        ForEach(viewModel.visibleEntries) { item in
                            NavigationLink(value: item) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title)
                                            .font(.headline)
                                        Text(item.category.rawValue)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(String(format: "%.2f", item.amount))
                                        .font(.subheadline.weight(.semibold))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Expense Tracker")
            .searchable(text: $viewModel.searchText, prompt: "Search title or note")
            .navigationDestination(for: ExpenseEntry.self) { item in
                ExpenseDetailDestinationView(item: item) {
                    viewModel.deleteEntry(id: item.id)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Summary") {
                        showingSummarySheet = true
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") {
                        viewModel.validationMessage = nil
                        showingAddSheet = true
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddExpenseFormView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingSummarySheet) {
                CategorySummaryView(viewModel: viewModel)
            }
        }
    }
}

private struct AddExpenseFormView: View {
    @ObservedObject var viewModel: ExpenseTrackerViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var amountText = ""
    @State private var category: ExpenseCategory = .food
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Expense Details") {
                    TextField("Title", text: $title)
                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("Category", selection: $category) {
                        ForEach(ExpenseCategory.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    TextField("Note (Optional)", text: $note)
                }

                if let message = viewModel.validationMessage {
                    Section("Validation Error") {
                        Text(message)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Section {
                    Button("Save Expense") {
                        let parsedAmount = Double(amountText.trimmingCharacters(in: .whitespaces)) ?? -1
                        if viewModel.addExpense(
                            title: title,
                            amount: parsedAmount,
                            category: category,
                            note: note
                        ) {
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("New Expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct ExpenseDetailDestinationView: View {
    let item: ExpenseEntry
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Record Info") {
                LabeledContent("Title", value: item.title)
                LabeledContent("Category", value: item.category.rawValue)
                LabeledContent("Amount", value: String(format: "%.2f", item.amount))
                LabeledContent("Date", value: item.date.formatted(date: .abbreviated, time: .shortened))
            }

            Section("Notes") {
                Text(item.note.isEmpty ? "No notes added." : item.note)
                    .foregroundStyle(item.note.isEmpty ? .secondary : .primary)
            }

            Section {
                Button("Delete Expense", role: .destructive) {
                    onDelete()
                    dismiss()
                }
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CategorySummaryView: View {
    @ObservedObject var viewModel: ExpenseTrackerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var capInput: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Budget Cap") {
                    TextField("Monthly Budget Cap", text: $capInput)
                        .keyboardType(.decimalPad)
                    Button("Update Budget Cap") {
                        if let value = Double(capInput.trimmingCharacters(in: .whitespaces)) {
                            viewModel.updateBudgetCap(value)
                        } else {
                            viewModel.validationMessage = "Enter a numeric budget cap."
                        }
                    }
                    if let error = viewModel.validationMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("Category Totals") {
                    if viewModel.categoryBreakdown.isEmpty {
                        Text("No category totals available.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.categoryBreakdown, id: \.category) { bucket in
                            LabeledContent(
                                bucket.category.rawValue,
                                value: String(format: "%.2f", bucket.total)
                            )
                        }
                    }
                }
            }
            .navigationTitle("Category Summary")
            .onAppear {
                capInput = String(format: "%.0f", viewModel.monthlyBudgetCap)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    CapstoneExpenseRootView()
}
