import XCTest

final class ClassBookingUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    func testValidMemberCanSubmitBookingAndSeeConfirmation() {
        let nameField = app.textFields["memberNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Karan")

        let reserveButton = app.buttons["reserveSpotButton"]
        XCTAssertTrue(reserveButton.waitForExistence(timeout: 5))
        reserveButton.tap()

        let statusLabel = app.staticTexts["bookingStatusLabel"]
        let expected = NSPredicate(format: "label CONTAINS %@", "Booked")
        let expectation = XCTNSPredicateExpectation(predicate: expected, object: statusLabel)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 5), .completed)
    }

    func testEmptyMemberNameShowsValidationError() {
        let reserveButton = app.buttons["reserveSpotButton"]
        XCTAssertTrue(reserveButton.waitForExistence(timeout: 5))
        reserveButton.tap()

        let statusLabel = app.staticTexts["bookingStatusLabel"]
        let expected = NSPredicate(format: "label CONTAINS %@", "Error:")
        let expectation = XCTNSPredicateExpectation(predicate: expected, object: statusLabel)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 5), .completed)
    }
}
