# Assessment Milestone 4: SwiftUI and Configuration (`assessment-m4/`)

## Task 4: App Entry Point, Bundle ID, Deployment Target & Privacy Usage Descriptions
- **App Entry Point (`@main` + `App` struct):** Marks the starting type of the application and composes its `Scene` hierarchy (such as `WindowGroup`) when the app launches.
- **Bundle Identifier:** Unique reverse-DNS identifier (for example, `com.example.milestone4`) that distinguishes your app target in Xcode, on simulators/devices, and in provisioning/signing.
- **Deployment Target:** The minimum iOS version your app supports; APIs or SwiftUI modifiers newer than this target require availability checks or a higher deployment target.
- **Privacy Usage Descriptions:** Human-readable `Info` / `Info.plist` keys (such as `NSPhotoLibraryUsageDescription`) explaining to users why protected data or hardware is requested, paired with graceful fallback handling if access is denied.

## Task 5: Viva Quick Reference
- **`@State` vs. `@Binding`:**
  - `@State` owns and manages value-type state within a view (or drives view updates when mutated), acting as a source of truth.
  - `@Binding` creates a two-way reference to state owned elsewhere so a child view or control (like a `Toggle`) can read and update the parent's state without duplicating it.
- **Role of `App` and `View` types:**
  - `App` defines the application's lifecycle and scenes (`var body: some Scene`).
  - `View` is a lightweight protocol describing a piece of user interface (`var body: some View`) recomputed declaratively whenever observed state changes.
