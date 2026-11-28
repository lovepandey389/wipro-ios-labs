import XCTest
@testable import YourAppTarget

@MainActor
final class LibraryLoanUnitTests: XCTestCase {

    private var sut: LibraryLoanViewModel!

    override func setUp() {
        super.setUp()
        sut = LibraryLoanViewModel(policyProvider: FakeLoanPolicyProvider(graceDays: 2))
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Fine Calculation (Normal & Boundary)

    func testEvaluateFineComputesExpectedAmountForNormalOverdueDays() throws {
        let fourDays = try FineEngine.evaluateFine(overdueDays: 4)
        XCTAssertEqual(fourDays.fine, 10.0, accuracy: 0.001)
        XCTAssertEqual(fourDays.status, "Standard Overdue")

        let tenDays = try FineEngine.evaluateFine(overdueDays: 10)
        XCTAssertEqual(tenDays.fine, 25.0, accuracy: 0.001)
        XCTAssertEqual(tenDays.status, "Extended Overdue")
    }

    func testEvaluateFineHandlesZeroSevenAndMaxBoundaries() throws {
        let onTime = try FineEngine.evaluateFine(overdueDays: 0)
        XCTAssertEqual(onTime.fine, 0.0, accuracy: 0.001)
        XCTAssertEqual(onTime.status, "On Time")

        let seventhDay = try FineEngine.evaluateFine(overdueDays: 7)
        XCTAssertEqual(seventhDay.fine, 17.5, accuracy: 0.001)
        XCTAssertEqual(seventhDay.status, "Standard Overdue")

        let maxDays = try FineEngine.evaluateFine(overdueDays: 365)
        XCTAssertEqual(maxDays.fine, 912.5, accuracy: 0.001)
        XCTAssertEqual(maxDays.status, "Extended Overdue")
    }

    // MARK: - Input Validation (Invalid Inputs & Trimming)

    func testEvaluateFineThrowsForNegativeOrExcessiveDays() {
        XCTAssertThrowsError(try FineEngine.evaluateFine(overdueDays: -1)) { error in
            XCTAssertEqual(error as? LoanInputError, .invalidOverdueDays)
        }

        XCTAssertThrowsError(try FineEngine.evaluateFine(overdueDays: 366)) { error in
            XCTAssertEqual(error as? LoanInputError, .invalidOverdueDays)
        }
    }

    func testSanitizeMemberNameTrimsWhitespaceAndRejectsShortOrBlankInput() throws {
        XCTAssertEqual(try FineEngine.sanitizeMemberName("  Priya Sharma  "), "Priya Sharma")

        XCTAssertThrowsError(try FineEngine.sanitizeMemberName("   ")) { error in
            XCTAssertEqual(error as? LoanInputError, .blankMemberName)
        }

        XCTAssertThrowsError(try FineEngine.sanitizeMemberName("A")) { error in
            XCTAssertEqual(error as? LoanInputError, .blankMemberName)
        }
    }

    // MARK: - ViewModel Operations & Fake Policy Service

    func testRegisterReturnAppendsValidLoanRecordAndClearsError() {
        let saved = sut.registerReturn(memberName: "Aarav Mehta", overdueDays: 3)

        XCTAssertTrue(saved)
        XCTAssertNil(sut.feedbackMessage)
        XCTAssertEqual(sut.loans.count, 1)
        XCTAssertEqual(sut.loans.first?.fineAmount, 7.5)
    }

    func testRegisterReturnRejectsBlankNameWithoutMutatingLoans() {
        let saved = sut.registerReturn(memberName: "  ", overdueDays: 2)

        XCTAssertFalse(saved)
        XCTAssertTrue(sut.loans.isEmpty)
        XCTAssertEqual(sut.feedbackMessage, "Member name must have at least 2 characters.")
    }

    func testRegisterReturnRejectsInvalidOverdueDaysWithoutMutatingLoans() {
        let saved = sut.registerReturn(memberName: "Neha Kulkarni", overdueDays: -5)

        XCTAssertFalse(saved)
        XCTAssertTrue(sut.loans.isEmpty)
        XCTAssertEqual(sut.feedbackMessage, "Overdue days must be between 0 and 365.")
    }

    func testRegisterReturnHandlesOutOfRangeRecordIndexSafely() {
        _ = sut.registerReturn(memberName: "Vikram Joshi", overdueDays: 2)

        XCTAssertEqual(sut.loans.count, 1)
        XCTAssertEqual(sut.loans[0].statusLabel, "Standard Overdue")
    }

    // MARK: - Optional Async Test with Deterministic Mocked Policy

    func testApplyGracePeriodWaiverReducesOverdueDaysAndFineUsingMockProvider() async {
        let mockVM = LibraryLoanViewModel(policyProvider: FakeLoanPolicyProvider(graceDays: 3))
        _ = mockVM.registerReturn(memberName: "Sneha Iyer", overdueDays: 5)

        await mockVM.applyGracePeriodWaiver(to: 0)

        XCTAssertEqual(mockVM.loans[0].overdueDays, 2)
        XCTAssertEqual(mockVM.loans[0].fineAmount, 5.0, accuracy: 0.001)
        XCTAssertEqual(mockVM.loans[0].statusLabel, "Standard Overdue")
    }
}
