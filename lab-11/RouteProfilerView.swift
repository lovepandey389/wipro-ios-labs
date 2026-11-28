import SwiftUI

struct TransitStop: Identifiable, Hashable {
    let id: UUID
    let code: String
    let area: String
    let baseFare: Double
}

struct RouteMetricSummary {
    let totalItems: Int
    let averageFareText: String
    let runDurationMs: Double
}

final class RouteWorkloadEngine {
    func buildCatalog(count: Int) -> [TransitStop] {
        let areas = ["North Hub", "Central Line", "Tech Park", "Airport Link", "Harbor Bay"]
        return (0..<count).map { index in
            TransitStop(
                id: UUID(),
                code: "ST-\(1000 + index)",
                area: areas[index % areas.count],
                baseFare: Double((index % 12) + 1) * 1.5
            )
        }
    }

    func baselineRun(items: [TransitStop], filterArea: String?) -> ([TransitStop], RouteMetricSummary) {
        let start = CFAbsoluteTimeGetCurrent()
        var output: [TransitStop] = []

        for _ in 0..<25 {
            let filtered = items.filter { stop in
                guard let filterArea, !filterArea.isEmpty else { return true }
                return stop.area.localizedCaseInsensitiveContains(filterArea)
            }
            let sorted = filtered.sorted { lhs, rhs in
                let lhsScore = lhs.code.lowercased() + lhs.area.lowercased()
                let rhsScore = rhs.code.lowercased() + rhs.area.lowercased()
                return lhsScore < rhsScore
            }
            output = sorted
        }

        let elapsedMs = (CFAbsoluteTimeGetCurrent() - start) * 1000
        let avg = output.isEmpty ? 0 : output.map(\.baseFare).reduce(0, +) / Double(output.count)
        let summary = RouteMetricSummary(
            totalItems: output.count,
            averageFareText: String(format: "%.2f", avg),
            runDurationMs: elapsedMs
        )
        return (output, summary)
    }

    func improvedRun(items: [TransitStop], filterArea: String?) -> ([TransitStop], RouteMetricSummary) {
        let start = CFAbsoluteTimeGetCurrent()
        let normalizedFilter = filterArea?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = items.filter { stop in
            guard let normalizedFilter, !normalizedFilter.isEmpty else { return true }
            return stop.area.lowercased().contains(normalizedFilter)
        }

        let sorted = filtered.sorted { $0.code < $1.code }
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - start) * 1000
        let totalFare = sorted.reduce(0.0) { $0 + $1.baseFare }
        let avg = sorted.isEmpty ? 0 : totalFare / Double(sorted.count)

        let summary = RouteMetricSummary(
            totalItems: sorted.count,
            averageFareText: String(format: "%.2f", avg),
            runDurationMs: elapsedMs
        )
        return (sorted, summary)
    }
}

final class LeakySessionNode {
    let label: String
    var onEvent: (() -> Void)?

    init(label: String) {
        self.label = label
        self.onEvent = {
            _ = self.label.count
        }
    }
}

final class SafeSessionNode {
    let label: String
    var onEvent: (() -> Void)?

    init(label: String) {
        self.label = label
        self.onEvent = { [weak self] in
            guard let self else { return }
            _ = self.label.count
        }
    }
}

struct RouteProfilerView: View {
    private let engine = RouteWorkloadEngine()

    @State private var sourceStops: [TransitStop] = []
    @State private var displayedStops: [TransitStop] = []
    @State private var useOptimizedPass = false
    @State private var queryText = ""
    @State private var datasetSize = 1500
    @State private var latestSummary: RouteMetricSummary?
    @State private var retainCycleCheckText = "Not checked"

    var body: some View {
        NavigationStack {
            List {
                Section("Workload Setup (R1)") {
                    Stepper("Dataset size: \(datasetSize)", value: $datasetSize, in: 300...5000, step: 300)
                    TextField("Filter by area (optional)", text: $queryText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Toggle("Use targeted optimization (R5)", isOn: $useOptimizedPass)
                    Button("Run Repeatable Workload") {
                        executeWorkload()
                    }
                }

                Section("Measurement Output (R3 & R5)") {
                    if let latestSummary {
                        LabeledContent("Mode", value: useOptimizedPass ? "Improved" : "Baseline")
                        LabeledContent("Matched stops", value: "\(latestSummary.totalItems)")
                        LabeledContent("Avg fare", value: latestSummary.averageFareText)
                        LabeledContent("Elapsed time", value: String(format: "%.2f ms", latestSummary.runDurationMs))
                    } else {
                        Text("Run the workload to record baseline or improved timing.")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Lab 1E Retain Cycle Check (Optional)") {
                    Text(retainCycleCheckText)
                        .font(.caption)
                    Button("Simulate & Fix Closure Capture") {
                        runRetainCycleComparison()
                    }
                }

                Section("Sample Rows (\(displayedStops.count))") {
                    ForEach(displayedStops.prefix(25)) { stop in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(stop.code).font(.headline)
                                Text(stop.area).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(String(format: "%.2f", stop.baseFare))
                                .font(.subheadline)
                        }
                    }
                }
            }
            .navigationTitle("Lab 11 Profiler")
            .onAppear {
                if sourceStops.isEmpty {
                    sourceStops = engine.buildCatalog(count: datasetSize)
                    executeWorkload()
                }
            }
            .onChange(of: datasetSize) { _, newSize in
                sourceStops = engine.buildCatalog(count: newSize)
            }
        }
    }

    private func executeWorkload() {
        if sourceStops.count != datasetSize {
            sourceStops = engine.buildCatalog(count: datasetSize)
        }
        let result = useOptimizedPass
            ? engine.improvedRun(items: sourceStops, filterArea: queryText)
            : engine.baselineRun(items: sourceStops, filterArea: queryText)
        displayedStops = result.0
        latestSummary = result.1
    }

    private func runRetainCycleComparison() {
        weak var weakLeaky: LeakySessionNode?
        weak var weakSafe: SafeSessionNode?

        autoreleasepool {
            let leaky = LeakySessionNode(label: "Leaky")
            weakLeaky = leaky

            let safe = SafeSessionNode(label: "Safe")
            weakSafe = safe
        }

        let leakyAlive = weakLeaky != nil ? "retained by strong self capture" : "released"
        let safeAlive = weakSafe != nil ? "still alive" : "released cleanly"
        retainCycleCheckText = "Leaky node: \(leakyAlive) | Fixed [weak self] node: \(safeAlive)"
    }
}

#Preview {
    RouteProfilerView()
}
