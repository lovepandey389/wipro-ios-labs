# Lab 11: Instruments — Measure, Diagnose, Improve

## Test Conditions (R6)
- **Device / Simulator:** [e.g., iPhone 16 Simulator / physical test device]
- **Xcode & iOS Version:** [e.g., Xcode 16.x, iOS 18.x]
- **Build Configuration:** [Debug or Release — state clearly]
- **Repeatable Workload:** Dataset of 1,500 transit stops, optional area filter, and explicit trigger via `Run Repeatable Workload`.

## Baseline Observation (R2 & R3)
- **Instrument Used:** Time Profiler / Allocations
- **Baseline Finding:** `baselineRun` repeated filtering and lowercased string sorting across 25 passes on each tap, creating extra temporary arrays and string allocations.

## Targeted Change & Re-Measurement (R5)
- **Improvement Made:** Replaced repeated passes with a single pre-lowercased filter pass and direct `code` comparison in `improvedRun`, plus `[weak self]` capture in `SafeSessionNode`.
- **Before vs. After Measurement:** Compare your recorded baseline vs. improved duration and allocation counts from the same test conditions, noting any variance across runs rather than overstating gains.
