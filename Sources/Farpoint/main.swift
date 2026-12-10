import AppKit

#if DEBUG
if CommandLine.arguments.contains("--dump-strings") {
    DebugTools.dumpStrings()
    exit(0)
}
if CommandLine.arguments.contains("--export-settings") {
    _ = NSApplication.shared
    print(DebugTools.exportSettings())
    exit(0)
}
if CommandLine.arguments.contains("--export-card") {
    _ = NSApplication.shared
    print(DebugTools.exportCard())
    exit(0)
}
if CommandLine.arguments.contains("--export-guide") {
    _ = NSApplication.shared
    print(DebugTools.exportGuide())
    exit(0)
}
if CommandLine.arguments.contains("--export-states") {
    // Debug only: the README picture of the default eye's four states.
    print(IconPreview.exportStates())
    exit(0)
}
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
