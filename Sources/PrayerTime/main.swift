import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = Controller()
Signature.shared.enableLoginOnFirstRun()
app.run()
