# Lab 9 — Project Configuration Audit (`lab-9/`)

## Configuration Checklist
- [x] **Task 1 (Target Settings):** Inspected target name, Bundle Identifier, Version, Build number, iOS Deployment Target, signing setup, and supported device orientations.
- [x] **Task 2 (Info & Privacy):** Located target Info settings and identified privacy usage descriptions (`NSPhotoLibraryUsageDescription` only when photo access is used).
- [x] **Task 3 (Safe Feature + Optional Permission):** Built zero-permission metadata view first, plus optional `PhotosPicker` / `PHPhotoLibrary` status check.
- [x] **Task 4 (Purpose String & Graceful Denial):** Documented clear user-facing purpose text and handled `.denied` / `.restricted` states with a non-blocking message and `Open App Settings` shortcut.
- [x] **Task 5 (Scope Mapping):** Documented Project-level, Target-level, and Build Configuration (`Debug` vs. `Release`) differences.

## Scope Summary
- **Project Level:** Shared baseline settings and project structure across targets.
- **Target Level:** App-specific Bundle ID, deployment target, orientation support, signing identity, and Info entries.
- **Build Configuration (`Debug` vs. `Release`):**
  - **Debug:** Faster build turnaround, debug symbols/diagnostics enabled, easier local testing.
  - **Release:** Compiler optimizations enabled for performance, stripped debug overhead for distribution.

## Security Check
No signing certificates, private keys, tokens, or secrets are stored in this repository.
