# Lab 8D Test Cases — SwiftUI Layout and Form Interaction

1. **Empty Input on Launch**
   - Input: Name `""`, Email `""`, Toggle `false`.
   - Expected: `Review & Register` button is disabled (`canProceed == false`); no premature error clutter before interaction.

2. **Invalid Email & Short Name**
   - Input: Name `"A"`, Email `"user@invalid"`, Toggle `true`.
   - Expected: Inline red messages appear for minimum name length and email domain format; button remains disabled.

3. **Valid Input + Optional Review Sheet**
   - Input: Name `"Rohan Verma"`, Email `"rohan.verma@example.com"`, Toggle `true`.
   - Expected: Button enables; tapping opens `PassSummarySheet`; tapping `Confirm` dismisses sheet and renders `Confirmed Pass` card with a pass reference ID.

4. **Long Text & Small-Screen Layout (Compact Simulator / Narrow Width)**
   - Input: Very long name and long email address tested on a compact iPhone simulator / small preview size.
   - Expected: `.fixedSize(horizontal: false, vertical: true)` wraps labels, descriptions, and error text vertically without truncating or overflowing horizontally.
