# Lab 10B: UI Automation with XCUITest

## Unit Test vs. UI Test (R5)
- **Unit tests** verify isolated functions, models, and view-model logic quickly in memory without rendering the full interface or waiting on animations.
- **UI tests** launch the app in a simulator or device, interact with real controls (`XCUIApplication`, taps, text entry), wait asynchronously for UI state changes, and verify what appears on screen.
