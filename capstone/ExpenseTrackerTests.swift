import XCTest
@testable import YourAppModuleName

@MainActor
final class ExpenseTrackerTests: XCTestCase {

    func testValidateAndBuildEntryAcceptsValidInput() throws {
        let entry = try ExpenseAnalytics.validateAndBuildEntry(
            rawTitle: "  Textbook  ",
            amount: 450,
            category: .study,
            rawNote: "  Swift guide  "
        )
        XCTAssertEqual(entry.title, "Textbook")
        XCTAssertEqual(entry.amount, 450)
        XCTAssertEqual(entry.note, "Swift guide")
    }

    func testValidateRejectsEmptyTitle() {
        XCTAssertThrowsError(
            try ExpenseAnalytics.validateAndBuildEntry(rawTitle: "   ", amount: 100, category: .food, rawNote: "")
        ) { error in
            XCTAssertEqual(error as? ExpenseInputError, .emptyTitle)
        }
    }

    func testValidateRejectsZeroAndNegativeAmounts() {
        XCTAssertThrowsError(
            try ExpenseAnalytics.validateAndBuildEntry(rawTitle: "Coffee", amount: 0, category: .food, rawNote: "")
        ) { error in
            XCTAssertEqual(error as? ExpenseInputError, .nonPositiveAmount)
        }

        XCTAssertThrowsError(
            try ExpenseAnalytics.validateAndBuildEntry(rawTitle: "Coffee", amount: -15, category: .food, rawNote: "")
        ) { error in
            XCTAssertEqual(error as? ExpenseInputError, .nonPositiveAmount)
        }
    }

    func testValidateRejectsExcessiveAmountBoundary() {
        XCTAssertThrowsError(
            try ExpenseAnalytics.validateAndBuildEntry(rawTitle: "Laptop", amount: 1_000_001, category: .study, rawNote: "")
        ) { error in
            XCTAssertEqual(error as? ExpenseInputError, .excessiveAmount)
        }
    }

    func testFilteredAndSortedFiltersByCategoryAndQueryAndSortsDescending() {
        let items = [
            ExpenseEntry(title: "Bus Ticket", amount: 50, category: .transit, note: "Morning"),
            ExpenseEntry(title: "Train Pass", amount: 300, category: .transit, note: "Weekly"),
            ExpenseEntry(title: "Snacks", amount: 120, category: .food, note: "Break")
        ]
        let result = ExpenseAnalytics.filteredAndSorted(
            entries: items,
            categoryFilter: .transit,
            searchQuery: "pass"
        )
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "Train Pass")
    }

    func testTotalsByCategoryAggregatesSpendPerCategory() {
        let items = [
            ExpenseEntry(title: "Lunch", amount: 200, category: .food),
            ExpenseEntry(title: "Dinner", amount: 350, category: .food),
            ExpenseEntry(title: "Cab", amount: 150, category: .transit)
        ]
        let totals = Dictionary(uniqueKeysWithValues: ExpenseAnalytics.totalsByCategory(entries: items).map { ($0.category, $0.total) })
        XCTAssertEqual(totals[.food], 550)
        XCTAssertEqual(totals[.transit], 150)
        XCTAssertNil(totals[.study])
    }

    func testViewModelAddAndDeleteUpdatesStateAndBudget() {
        let vm = ExpenseTrackerViewModel(store: InMemoryExpenseStore())
        XCTAssertTrue(vm.visibleEntries.isEmpty)

        let added = vm.addExpense(title: "Notebook", amount: 180, category: .study, note: "Lab log")
        XCTAssertTrue(added)
        XCTAssertEqual(vm.entries.count, 1)
        XCTAssertEqual(vm.totalSpent, 180)

        if let id = vm.entries.first?.id {
            vm.deleteEntry(id: id)
        }
        XCTAssertTrue(vm.entries.isEmpty)
    }

    func testViewModelFlagsOverBudgetWhenSpendExceedsCap() {
        let vm = ExpenseTrackerViewModel(
            store: InMemoryExpenseStore(initialEntries: [
                ExpenseEntry(title: "Tuition Fee", amount: 2000, category: .study)
            ])
        )
        vm.updateBudgetCap(1500)
        XCTAssertTrue(vm.isOverBudget)
        XCTAssertEqual(vm.remainingBudget, -500)
    }

    func testViewModelSetsValidationMessageOnInvalidInput() {
        let vm = ExpenseTrackerViewModel(store: InMemoryExpenseStore())
        let saved = vm.addExpense(title: "", amount: 50, category: .food, note: "")
        XCTAssertFalse(saved)
        XCTAssertEqual(vm.validationMessage, ExpenseInputError.emptyTitle.errorDescription)
    }
}
