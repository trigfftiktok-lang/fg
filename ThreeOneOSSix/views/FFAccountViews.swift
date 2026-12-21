import SwiftUI

enum FFMode: String {
    case normal = "FF Normal"
    case max = "FF Max"
    case india = "FF INDIA"

    var targetBundleID: String? {
        switch self {
        case .normal, .max: return nil
        case .india: return "com.garena.game.ffi"
        }
    }

    var icon: String {
        switch self {
        case .normal: return "bolt.horizontal.circle"
        case .max: return "bolt.horizontal.circle.fill"
        case .india: return "globe.asia.australia.fill"
        }
    }

    func project(for base: PatchProject) -> PatchProject {
        guard let targetBundleID else { return base }
        var project = base
        project.bundleIdentifiers = project.bundleIdentifiers.map { _ in targetBundleID }
        project.directories = project.directories.map { directory in
            var directory = directory
            directory.bundleID = targetBundleID
            return directory
        }
        project.rules = project.rules.map { rule in
            var rule = rule
            rule.bundleID = targetBundleID
            return rule
        }
        return project
    }
}

struct FFModeView: View {
    let mode: FFMode
    @AppStorage private var isEnabled: Bool
    @EnvironmentObject private var patchStore: PatchProjectStore
    @EnvironmentObject private var licenseManager: LicenseManager
    @ObservedObject private var remoteConfig = RemoteAthConfig.shared
    @State private var patchStates = [false, false, false]
    @State private var patchOperationBusy = false
    @State private var patchMessage = "READY — SELECT A PATCH"

    init(mode: FFMode) {
        self.mode = mode
        _isEnabled = AppStorage(wrappedValue: false, "ff.mode.\(mode.rawValue.lowercased().replacingOccurrences(of: " ", with: "-"))")
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(mode.rawValue)
                            .font(.title2.weight(.bold))
                    }
                    .padding(.vertical, 8)
                }

                Section {
                    ForEach(Array(patchNames.enumerated()), id: \.offset) { index, name in
                        patchButton(name: name, index: index)
                    }

                    HStack(spacing: 8) {
                        Circle()
                            .fill(patchOperationBusy ? Color.orange : FFPremiumPalette.cyan)
                            .frame(width: 7, height: 7)
                        Text(patchMessage)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.86))
                            .lineLimit(2)
                        Spacer()
                    }
                } header: {
                    Text("PATCH CONTROL")
                        .foregroundStyle(FFPremiumPalette.gold)
                } footer: {
                    Text("Tap a row to apply or restore the bundled \(mode.rawValue) patch.")
                        .foregroundStyle(.white.opacity(0.70))
                }
            }
            .navigationTitle(mode.rawValue)
            .scrollContentBackground(.hidden)
            .background(FFPremiumPalette.midnight)
            .foregroundStyle(.white)
        }
        .onAppear { syncPatchStates() }
        .onChange(of: patchStore.items.count) { _ in syncPatchStates() }
        .onChange(of: remoteConfig.payload) { _ in
            // Remote package version bump / mirror completed → refresh ON/OFF state
            syncPatchStates()
        }
        .onReceive(NotificationCenter.default.publisher(for: .athExternalPackageDidUpdate)) { _ in
            syncPatchStates()
        }
        .onChange(of: remoteConfig.payload) { _ in syncPatchStates() }
    }

    private var remoteModeKey: String {
        switch mode {
        case .normal: return "normal"
        case .max: return "max"
        case .india: return "india"
        }
    }

    /// Prefer live remote button list when the control panel has pushed config.
    private var remoteButtons: [RemoteAthConfig.Button] {
        remoteConfig.visibleButtons(for: remoteModeKey)
    }

    private var patchNames: [String] {
        let remote = remoteButtons
        if !remote.isEmpty {
            return remote.map(\.name)
        }
        // Offline / first-launch fallback (bundled defaults)
        return [
            "AIM DRAG",
            "AIMBODY",
            "AIM DRAG + ANTENA",
            "AIM NECK",
            "NECK ANTENA",
            "BODY ANTENA"
        ]
    }

    private var patchPackages: [String] {
        let remote = remoteButtons
        if !remote.isEmpty {
            return remote.map(\.package)
        }
        if mode == .normal || mode == .india {
            return [
                "DRAGFF.3106",
                "BODYFF.3106",
                "DRAGANTENAFF.3106",
                "AIMNECKFF.3106",
                "NECKANTENAFF.3106",
                "BODYANTENAFF.3106"
            ]
        }
        return [
            "DRAGFFM-2.3106",
            "BODYFFM.3106",
            "DRAGANTENAFFM.3106",
            "AIMNECKFFM.3106",
            "NECKANTENAFFM.3106",
            "BODYANTENAFFM.3106"
        ]
    }


    @ViewBuilder
    private func patchButton(name: String, index: Int) -> some View {
        let active = index < patchStates.count ? patchStates[index] : false
        Button {
            togglePatch(at: index)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: active ? "checkmark.shield.fill" : "bolt.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(active ? FFPremiumPalette.cyan : FFPremiumPalette.violet)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        Text(mode == .normal ? "FREE FIRE • NORMAL" : mode == .max ? "FREE FIRE • MAX" : "FREE FIRE • INDIA")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(FFPremiumPalette.gold.opacity(0.88))
                }

                Spacer()

                Text(active ? "ON" : "OFF")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(active ? Color.green : FFPremiumPalette.cyan)

                Toggle("", isOn: .constant(active))
                    .labelsHidden()
                    .tint(FFPremiumPalette.cyan)
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                Color.black.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 14)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(
                        active ? FFPremiumPalette.cyan.opacity(0.55) : Color.clear,
                        lineWidth: 1
                    )
            )
            .opacity(patchOperationBusy ? 0.55 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(patchOperationBusy)
    }

    private func isPatchActive(_ packageFilename: String) -> Bool {
        patchStore.items
            .first(where: { $0.packageURL.lastPathComponent.caseInsensitiveCompare(packageFilename) == .orderedSame })
            .flatMap { DevicePatchService.latestReceipt(projectID: $0.id) } != nil
    }

    private func syncPatchStates() {
        patchStates = patchPackages.map(isPatchActive)
    }

    private func togglePatch(at index: Int) {
        guard !patchOperationBusy, index < patchPackages.count else { return }
        let packageFilename = patchPackages[index]
        let displayName = patchNames[index]

        // Prefer library item; if missing, try ATH External cache and force-import.
        var item = patchStore.items.first(where: {
            $0.packageURL.lastPathComponent.caseInsensitiveCompare(packageFilename) == .orderedSame
        })
        if item == nil, let remoteURL = remoteConfig.localPackageURL(filename: packageFilename) {
            patchMessage = "SYNCING — \(displayName)"
            _ = patchStore.forceReplacePackage(at: remoteURL, preferredFilename: packageFilename)
            // reload is async; give store a moment then re-resolve
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                self.finishToggleAfterPossibleImport(
                    index: index,
                    packageFilename: packageFilename,
                    displayName: displayName
                )
            }
            return
        }

        guard let resolved = item else {
            patchMessage = "ERROR — PACKAGE NOT FOUND"
            return
        }
        performToggle(item: resolved, index: index, displayName: displayName)
    }

    private func finishToggleAfterPossibleImport(
        index: Int,
        packageFilename: String,
        displayName: String
    ) {
        guard let item = patchStore.items.first(where: {
            $0.packageURL.lastPathComponent.caseInsensitiveCompare(packageFilename) == .orderedSame
        }) else {
            patchMessage = "ERROR — PACKAGE NOT FOUND"
            return
        }
        performToggle(item: item, index: index, displayName: displayName)
    }

    private func performToggle(item: PatchLibraryItem, index: Int, displayName: String) {
        let wasEnabled = index < patchStates.count ? patchStates[index] : false
        if !wasEnabled && (!licenseManager.isActive || !licenseManager.injectionAllowed) {
            patchMessage = licenseManager.isActive
                ? "INJECTION DISABLED BY API PACKAGE POLICY"
                : "ACTIVE ATH IOS LICENSE REQUIRED"
            return
        }

        patchOperationBusy = true
        patchMessage = "PROCESSING — \(displayName)"
        guard let baseProject = item.project else {
            patchStore.requestUnlock(for: item)
            patchMessage = "PASSWORD REQUIRED — ENTER PACKAGE PASSWORD"
            patchOperationBusy = false
            return
        }
        let project = mode.project(for: baseProject)
        let projectID = item.id

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                if wasEnabled {
                    guard let receipt = DevicePatchService.latestReceipt(projectID: projectID) else {
                        throw PatchPackageError.invalidProject
                    }
                    try DevicePatchService.restore(receipt: receipt)
                } else {
                    _ = try DevicePatchService.apply(project: project)
                }

                DispatchQueue.main.async {
                    if index < self.patchStates.count {
                        self.patchStates[index] = !wasEnabled
                    }
                    self.patchMessage = wasEnabled
                        ? "Restore Successful — \(displayName)"
                        : "Inject Successful — \(displayName)"
                    self.patchOperationBusy = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.patchMessage = "FAILED — PATCH OPERATION FAILED"
                    self.patchOperationBusy = false
                }
            }
        }
    }
}

private struct PremiumFFModeIcon: View {
    let mode: FFMode
    let isEnabled: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    AngularGradient(
                        colors: [
                            FFPremiumPalette.cyan,
                            Color.white.opacity(0.82),
                            FFPremiumPalette.violet.opacity(0.68),
                            FFPremiumPalette.cyan
                        ],
                        center: .center
                    )
                )
                .frame(width: 40, height: 40)
                .shadow(color: FFPremiumPalette.cyan.opacity(isEnabled ? 0.48 : 0.20), radius: 10)

            Circle()
                .fill(Color(uiColor: .systemBackground).opacity(0.94))
                .frame(width: 35, height: 35)

            Image(systemName: mode.icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(FFPremiumPalette.gold)

            Circle()
                .stroke(Color.white.opacity(0.62), lineWidth: 1)
                .frame(width: 35, height: 35)
        }
        .scaleEffect(isEnabled ? 1.04 : 1.0)
        .animation(.easeOut(duration: 0.22), value: isEnabled)
    }
}

private struct PremiumFFToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                configuration.isOn.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 12)
                ZStack {
                    Capsule()
                        .fill(
                            configuration.isOn
                                ? LinearGradient(
                                    colors: [FFPremiumPalette.cyan, FFPremiumPalette.violet],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                : LinearGradient(
                                    colors: [Color.secondary.opacity(0.30), Color.secondary.opacity(0.16)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                        )
                        .frame(width: 58, height: 32)

                    Capsule()
                        .stroke(Color.white.opacity(configuration.isOn ? 0.48 : 0.20), lineWidth: 1)
                        .frame(width: 58, height: 32)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 25, height: 25)
                        .overlay {
                            Image(systemName: configuration.isOn ? "checkmark" : "lock.fill")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(configuration.isOn ? FFPremiumPalette.deepNavy : Color.secondary)
                        }
                        .shadow(color: .black.opacity(0.20), radius: 5, y: 2)
                        .offset(x: configuration.isOn ? 12 : -12)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private enum FFPremiumPalette {
    static let midnight = Color(red: 0.015, green: 0.012, blue: 0.008)
    static let deepNavy = Color(red: 0.015, green: 0.075, blue: 0.035)
    static let gold = Color(red: 0.28, green: 0.92, blue: 0.52)
    static let amber = Color(red: 0.08, green: 0.58, blue: 0.26)
    static let cyan = gold
    static let violet = amber
}

struct AccountView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var licenseManager: LicenseManager

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: Date(), by: 60)) { timeline in
                List {
                    Section {
                        Label("ATH IOS", systemImage: "person.crop.circle.fill")
                            .font(.headline)
                        LabeledContent("Status", value: licenseManager.licenseStatus)
                        if let expiry = licenseManager.expirationDate {
                            LabeledContent("Valid until", value: expiry.formatted(date: .abbreviated, time: .shortened))
                            LabeledContent("Time remaining", value: remainingValidity(until: expiry, now: timeline.date))
                        }
                    } header: {
                        Text("Account")
                    }

                    Section {
                        if let key = licenseManager.activeLicenseKey {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("License key")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(key)
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.vertical, 2)
                        }
                        LabeledContent(
                            "Injection",
                            value: licenseManager.injectionAllowed ? "Allowed" : "Disabled"
                        )
                    } header: {
                        Text("License")
                    }

                    Section {
                        HStack {
                            Text(language.text("settings.current_version"))
                            Spacer()
                            Text(language.text(appState.isSupported ? "settings.supported" : "settings.unsupported"))
                                .foregroundStyle(appState.isSupported ? Color.green : Color.red)
                        }
                        LabeledContent("Device", value: AppInfo.displayMachineName)
                        LabeledContent("iOS", value: "\(AppInfo.osVersion) (\(AppInfo.osBuild))")
                        LabeledContent("Backend", value: SandboxAccess.backend.displayName)
                        LabeledContent("iOS 17", value: ExploitSupportPolicy.verifiedIOS17Range)
                        LabeledContent("iOS 18", value: ExploitSupportPolicy.verifiedIOS18Range)
                        LabeledContent(
                            "iOS 26",
                            value: "\(ExploitSupportPolicy.verifiedIOS26BadQueryRange) · \(ExploitSupportPolicy.verifiedIOS26WorseQueryRange)"
                        )
                        LabeledContent("iOS 27", value: ExploitSupportPolicy.verifiedIOS27Range)
                        LabeledContent(
                            "iOS 27.3",
                            value: "\(ExploitSupportPolicy.verifiedIOS27BuildGatedRange) · \(ExploitSupportPolicy.verifiedIOS27Builds.joined(separator: ", "))"
                        )
                        if let reason = appState.unsupportedMessage {
                            Text(reason)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } header: {
                        Text(language.text("settings.verified_versions"))
                    } footer: {
                        Text(language.text("settings.supported_versions_footer"))
                    }

                    Section {
                        Button("Remove activation", role: .destructive) {
                            licenseManager.deactivate()
                        }
                    }
                }
                .navigationTitle("Account")
            }
        }
    }

    private func remainingValidity(until expiry: Date, now: Date) -> String {
        let seconds = expiry.timeIntervalSince(now)
        guard seconds > 0 else { return "Expired" }

        let totalMinutes = Int(seconds / 60)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            return "\(days) day\(days == 1 ? "" : "s") \(hours) hour\(hours == 1 ? "" : "s") remaining"
        }
        if hours > 0 {
            return "\(hours) hour\(hours == 1 ? "" : "s") \(minutes) minute\(minutes == 1 ? "" : "s") remaining"
        }
        return "\(max(minutes, 1)) minute\(minutes == 1 ? "" : "s") remaining"
    }
}
