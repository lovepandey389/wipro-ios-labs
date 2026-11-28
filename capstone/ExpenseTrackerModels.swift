import Foundation

enum ExpenseCategory: String, CaseIterable, Identifiable, Codable {
    case food = "Food & Dining"
    case transit = "Transit & Commute"
    case study = "Books & Courses"
    case utilities = "Utilities & Bills"

    var id: String { rawValue }
}

struct ExpenseEntry: Identifiable, Hashable, Codable {
    let id: UUID
    let title: String
    let amount: Double
    let category: ExpenseCategory
    let note: String
    let date: Date

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        category: ExpenseCategory,
        note: String = "",
        date: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.category = category
        self.note = note
        self.date = date
    }
}

enum ExpenseInputError: LocalizedError, Equatable {
    case emptyTitle
    case nonPositiveAmount
    case excessiveAmount

    var errorDescription: String? {
        switch self {
        case .emptyTitle:
            return "Enter an expense title before saving."
        case .nonPositiveAmount:
            return "Amount must be greater than zero."
        case .excessiveAmount:
            return "Amount cannot exceed 1,000,000 per entry."
        }
    }
}

protocol ExpenseLedgerStore {
    func loadEntries() -> [ExpenseEntry]
    func saveEntries(_ entries: [ExpenseEntry])
}

final class InMemoryExpenseStore: ExpenseLedgerStore {
    private var storage: [ExpenseEntry]

    init(initialEntries: [ExpenseEntry] = []) {
        self.storage = initialEntries
    }

    func loadEntries() -> [ExpenseEntry] {
        storage
    }

    func saveEntries(_ entries: [ExpenseEntry]) {
        storage = entries
    }
}

enum ExpenseAnalytics {
    static func validateAndBuildEntry(
        rawTitle: String,
        amount: Double,
        category: ExpenseCategory,
        rawNote: String,
        date: Date = Date()
    ) throws -> ExpenseEntry {
        let trimmedTitle = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw ExpenseInputError.emptyTitle
        }
        guard !amount.isNaN, amount > 0 else {
            throw ExpenseInputError.nonPositiveAmount
        }
        guard amount <= 1_000_000 else {
            throw ExpenseInputError.excessiveAmount
        }

        let cleanedNote = rawNote.trimmingCharacters(in: .whitespacesAndNewlines)
        return ExpenseEntry(
            title: trimmedTitle,
            amount: amount,
            category: category,
            note: cleanedNote,
            date: date
        )
    }

    static func filteredAndSorted(
        entries: [ExpenseEntry],
        categoryFilter: ExpenseCategory?,
        searchQuery: String
    ) -> [ExpenseEntry] {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return entries
            .filter { entry in
                let matchesCategory = categoryFilter == nil || entry.category == categoryFilter
                let matchesQuery = trimmedQuery.isEmpty
                    || entry.title.lowercased().contains(trimmedQuery)
                    || entry.note.lowercased().contains(trimmedQuery)
                return matchesCategory && matchesQuery
            }
            .sorted { lhs, rhs in
                if lhs.amount != rhs.amount {
                    return lhs.amount > rhs.amount
                }
                return lhs.date > rhs.date
            }
    }

    static func totalsByCategory(entries: [ExpenseEntry]) -> [(category: ExpenseCategory, total: Double)] {
        let grouped = Dictionary(grouping: entries, by: \.category)
        return ExpenseCategory.allCases.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            let sum = items.reduce(0.0) { $0 + $1.amount }
            return (category: category, total: sum)
        }
    }

    static func totalSpend(entries: [ExpenseEntry]) -> Double {
        entries.reduce(0.0) { $0 + $1.amount }
    }
}

@MainActor
final class ExpenseTrackerViewModel: ObservableObject {
    @Published private(set) var entries: [ExpenseEntry] = []
    @Published var selectedCategory: ExpenseCategory?
    @Published var searchText: String = ""
    @Published var monthlyBudgetCap: Double = 15000
    @Published var validationMessage: String?

    private let store: ExpenseLedgerStore

    init(store: ExpenseLedgerStore = InMemoryExpenseStore()) {
        self.store = store
        self.entries = store.loadEntries()
    }

    var visibleEntries: [ExpenseEntry] {
        ExpenseAnalytics.filteredAndSorted(
            entries: entries,
            categoryFilter: selectedCategory,
            searchQuery: searchText
        )
    }

    var totalSpent: Double {
        ExpenseAnalytics.totalSpend(entries: entries)
    }

    var remainingBudget: Double {
        monthlyBudgetCap - totalSpent
    }

    var isOverBudget: Bool {
        totalSpent > monthlyBudgetCap
    }

    var categoryBreakdown: [(category: ExpenseCategory, total: Double)] {
        ExpenseAnalytics.totalsByCategory(entries: entries)
    }

    @discardableResult
    func addExpense(title: String, amount: Double, category: ExpenseCategory, note: String) -> Bool {
        do {
            let newEntry = try ExpenseAnalytics.validateAndBuildEntry(
                rawTitle: title,
                amount: amount,
                category: category,
                rawNote: note
            )
            entries.append(newEntry)
            store.saveEntries(entries)
            validationMessage = nil
            return true
        } catch let error as ExpenseInputError {
            validationMessage = error.errorDescription
            return false
        } catch {
            validationMessage = "Could not save expense entry."
            return false
        }
    }

    func deleteEntry(id: UUID) {
        entries.removeAll { $0.id == id }
        store.saveEntries(entries)
    }

    func updateBudgetCap(_ newCap: Double) {
        guard !newCap.isNaN, newCap >= 100 else {
            validationMessage = "Budget cap must be at least 100."
            return
        }
        monthlyBudgetCap = newCap
        validationMessage = nil
    }
}
