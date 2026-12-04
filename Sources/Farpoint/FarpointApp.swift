import SwiftUI

@main
struct FarpointApp: App {
    var body: some Scene {
        MenuBarExtra("Farpoint", systemImage: "eye") {
            Text("Farpoint")
            Divider()
            Button("Quit Farpoint") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
