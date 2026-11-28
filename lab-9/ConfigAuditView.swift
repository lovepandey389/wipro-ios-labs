import SwiftUI
import PhotosUI
import Photos

// MARK: - Metadata & Permission Models

struct TargetMetadataSummary {
    let displayName: String
    let bundleIdentifier: String
    let marketingVersion: String
    let buildNumber: String
    let buildModeLabel: String

    static func current() -> TargetMetadataSummary {
        let info = Bundle.main.infoDictionary ?? [:]
        let name = (info["CFBundleDisplayName"] as? String)
            ?? (info["CFBundleName"] as? String)
            ?? "AuditSampleApp"
        let bundleId = Bundle.main.bundleIdentifier ?? "com.example.auditsample"
        let version = info["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info["CFBundleVersion"] as? String ?? "1"

        #if DEBUG
        let mode = "Debug (Diagnostics Enabled)"
        #else
        let mode = "Release (Optimized Build)"
        #endif

        return TargetMetadataSummary(
            displayName: name,
            bundleIdentifier: bundleId,
            marketingVersion: version,
            buildNumber: build,
            buildModeLabel: mode
        )
    }
}

enum ConfigScopeLayer: String, CaseIterable, Identifiable {
    case project = "Project Level"
    case target = "Target Level"
    case buildConfig = "Build Configuration (Debug / Release)"

    var id: String { rawValue }

    var auditNotes: String {
        switch self {
        case .project:
            return "Holds project-wide build settings shared as defaults across targets and overall project organization."
        case .target:
            return "Defines bundle identifier, deployment target, supported orientations, Info metadata, and app-specific signing."
        case .buildConfig:
            return "Varies behavior between Debug (faster iteration, extra checks) and Release (compiler optimization, stripped debug flags)."
        }
    }
}

// MARK: - Audit View

struct ConfigAuditView: View {
    private let metadata = TargetMetadataSummary.current()

    @State private var selectedScope: ConfigScopeLayer = .target
    @State private var photoAccessState: String = "Not Checked"
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var pickedPreview: Image?
    @State private var permissionNotice: String?

    var body: some View {
        NavigationStack {
            List {
                // Task 1 & 2: Target & Info Metadata (No sensitive permission required)
                Section("Target & Info Metadata") {
                    LabeledContent("App Name", value: metadata.displayName)
                        .lineLimit(1)
                    LabeledContent("Bundle ID", value: metadata.bundleIdentifier)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    LabeledContent("Version", value: "\(metadata.marketingVersion) (\(metadata.buildNumber))")
                    LabeledContent("Active Mode", value: metadata.buildModeLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Task 5 & Optional Extension: Scope & Debug vs. Release Notes
                Section("Configuration Scope Audit") {
                    Picker("Scope Layer", selection: $selectedScope) {
                        ForEach(ConfigScopeLayer.allCases) { layer in
                            Text(layer.rawValue).tag(layer)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(selectedScope.rawValue)
                            .font(.headline)
                        Text(selectedScope.auditNotes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                }

                // Task 3 & 4: Optional Photo Library Access + Graceful Denial Handling
                Section("Optional Photo Access Check") {
                    LabeledContent("Library Status", value: photoAccessState)

                    Button("Inspect Photo Authorization") {
                        refreshPhotoAuthorization()
                    }

                    PhotosPicker(
                        selection: $selectedPhotoItem,
                        matching: .images,
                        photoLibrary: .shared()
                    ) {
                        Label("Select Sample Image", systemImage: "photo.on.rectangle")
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let pickedPreview {
                        pickedPreview
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 160)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    if let permissionNotice {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(permissionNotice)
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)

                            Button("Open App Settings") {
                                openAppSettings()
                            }
                            .font(.caption.weight(.semibold))
                        }
                        .padding(.vertical, 2)
                    }
                } footer: {
                    Text("If photo access is denied or restricted, core metadata inspection continues without blocking.")
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("Lab 9 Config Audit")
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task {
                    await loadSelectedPhoto(from: newItem)
                }
            }
        }
    }

    private func refreshPhotoAuthorization() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized:
            photoAccessState = "Authorized"
            permissionNotice = nil
        case .limited:
            photoAccessState = "Limited"
            permissionNotice = "Limited library access is active. You can update selection in Settings if needed."
        case .denied, .restricted:
            photoAccessState = "Denied / Restricted"
            permissionNotice = "Photo library permission is off. Core app features still work; enable access in Settings if you want to attach images."
        case .notDetermined:
            photoAccessState = "Not Determined"
            permissionNotice = nil
        @unknown default:
            photoAccessState = "Unknown"
        }
    }

    private func loadSelectedPhoto(from item: PhotosPickerItem?) async {
        refreshPhotoAuthorization()
        guard let item else { return }

        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                pickedPreview = Image(uiImage: uiImage)
                permissionNotice = nil
            } else {
                permissionNotice = "Could not decode the selected image. Choose another photo or continue without an image."
            }
        } catch {
            permissionNotice = "Unable to load photo right now. Core metadata features remain available."
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString),
              UIApplication.shared.canOpenURL(url) else { return }
        UIApplication.shared.open(url)
    }
}

#Preview {
    ConfigAuditView()
}
