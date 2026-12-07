import AppKit
import FarpointCore
import SwiftUI

/// State behind the settings window. Changes apply immediately (SPEC §6).
@MainActor
final class SettingsModel: ObservableObject {
    @Published private(set) var settings: FarpointCore.Settings
    @Published private(set) var launchAtLogin = LoginItem.isEnabled
    @Published private(set) var loginNote: String? = LoginItem.note
    private let onChange: (FarpointCore.Settings) -> Void

    init(settings: FarpointCore.Settings, onChange: @escaping (FarpointCore.Settings) -> Void) {
        self.settings = settings
        self.onChange = onChange
    }

    func update(_ change: (inout FarpointCore.Settings) -> Void) {
        var next = settings
        change(&next)
        next = next.normalized()
        guard next != settings else { return }
        settings = next
        onChange(next)
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        loginNote = LoginItem.set(enabled)
        launchAtLogin = LoginItem.isEnabled
    }

    /// The user may change login items in System Settings while the window is closed.
    func refreshLoginState() {
        launchAtLogin = LoginItem.isEnabled
        loginNote = LoginItem.note
    }

    #if DEBUG
    func debugShowLoginNote(_ note: String) {
        loginNote = note
    }
    #endif
}

struct SettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Form {
            Section(Strings.sectionReminders) {
                Picker(Strings.workInterval, selection: binding(\.workInterval)) {
                    ForEach(FarpointCore.Settings.workIntervalOptions, id: \.self) { Text(Strings.minutes(Int($0 / 60))).tag($0) }
                }
                Picker(Strings.remindInterval, selection: binding(\.remindInterval)) {
                    ForEach(FarpointCore.Settings.remindIntervalOptions, id: \.self) {
                        Text(Strings.minutes(Int($0 / 60))).tag(Optional($0))
                    }
                    Text(Strings.off).tag(TimeInterval?.none)
                }
                Picker(Strings.idleThreshold, selection: binding(\.idleThreshold)) {
                    ForEach(FarpointCore.Settings.idleThresholdOptions, id: \.self) { Text(Strings.minutes(Int($0 / 60))).tag($0) }
                }
            }
            Section(Strings.sectionGeneral) {
                Picker(Strings.naturalBlink, selection: binding(\.naturalBlink)) {
                    ForEach(NaturalBlink.allCases.reversed(), id: \.self) { Text(Strings.naturalBlink($0)).tag($0) }
                }
                Toggle(Strings.launchAtLogin, isOn: Binding(
                    get: { model.launchAtLogin },
                    set: { model.setLaunchAtLogin($0) }
                ))
                if let note = model.loginNote {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(Strings.openLoginItems) { LoginItem.openSystemSettings() }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<FarpointCore.Settings, Value>) -> Binding<Value> {
        Binding(
            get: { model.settings[keyPath: keyPath] },
            set: { value in model.update { $0[keyPath: keyPath] = value } }
        )
    }
}

/// Owns the single settings window.
@MainActor
final class SettingsWindowController {
    private var window: NSWindow?
    private let model: SettingsModel

    init(model: SettingsModel) {
        self.model = model
    }

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
            window.title = Strings.settingsTitle
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.centerOnScreen()
            self.window = window
        }
        model.refreshLoginState()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        // A menu bar app may not get activated (macOS 14 asks the active app to
        // yield), so put the window on top either way.
        window?.orderFrontRegardless()
    }
}
