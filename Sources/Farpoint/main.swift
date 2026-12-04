import AppKit

#if DEBUG
if CommandLine.arguments.contains("--export-icons") {
    // Debug only: render every icon style and pose to a PNG contact sheet.
    let path = IconPreview.exportContactSheet()
    print(path)
    exit(0)
}
#endif

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
