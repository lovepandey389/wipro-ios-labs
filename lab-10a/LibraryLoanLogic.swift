import Foundation

// MARK: - Errors & Models

enum LoanInputError: Error, Equatable {
    case blankMemberName
    case invalidOverdueDays
}

struct LoanRecord: Equatable {
    let memberName: String
    let overdueDays: Int
    let fineAmount: Double
    let statusLabel: String
}

protocol LoanPolicyProvider {
    func fetchGracePeriodDays() async throws -> Int
}

struct FakeLoanPolicyProvider: LoanPolicyProvider {
    let graceDays: Int

    func fetchGracePeriodDays() async throws -> Int {
        graceDays
    }
}

// MARK: - Pure Logic & ViewModel

enum FineEngine {
    private static let dailyFineRate: Double = 2.50

    static func evaluateFine(overdueDays: Int) throws -> (fine: Double, status: String) {
        guard overdueDays >= 0, overdueDays <= 365 else {
            throw LoanInputError.invalidOverdueDays
        }

        if overdueDays == 0 {
            return (0.0, "On Time")
        }

        let amount = Double(overdueDays) * dailyFineRate
        let tier = overdueDays <= 7 ? "Standard Overdue" : "Extended Overdue"
        return (amount, tier)
    }

    static func sanitizeMemberName(_ raw: String) throws -> String {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count >= 2 else {
            throw LoanInputError.blankMemberName
        }
        return cleaned
    }
}

@MainActor
final class LibraryLoanViewModel {
    private let policyProvider: LoanPolicyProvider
    private(set) var loans: [LoanRecord] = []
    private(set) var feedbackMessage: String?

    init(policyProvider: LoanPolicyProvider) {
        self.policyProvider = policyProvider
    }

    @discardableResult
    func registerReturn(memberName: String, overdueDays: Int) -> Bool {
        do {
            let validName = try FineEngine.sanitizeMemberName(memberName)
            let result = try FineEngine.evaluateFine(overdueDays: overdueDays)
            let record = LoanRecord(
                memberName: validName,
                overdueDays: overdueDays,
                fineAmount: result.fine,
                statusLabel: result.status
            )
            loans.append(record)
            feedbackMessage = nil
            return true
        } catch LoanInputError.blankMemberName {
            feedbackMessage = "Member name must have at least 2 characters."
            return false
        } catch LoanInputError.invalidOverdueDays {
            feedbackMessage = "Overdue days must be between 0 and 365."
            return false
        } catch {
            feedbackMessage = "Unable to record book return."
            return false
        }
    }

    func applyGracePeriodWaiver(to index: Int) async {
        guard loans.indices.contains(index) else { return }
        let grace = (try? await policyProvider.fetchGracePeriodDays()) ?? 0
        let existing = loans[index]
        let adjustedDays = max(0, existing.overdueDays - grace)

        if let updated = try? FineEngine.evaluateFine(overdueDays: adjustedDays) {
            loans[index] = LoanRecord(
                memberName: existing.memberName,
                overdueDays: adjustedDays,
                fineAmount: updated.fine,
                statusLabel: updated.status
            )
        }
    }
}
