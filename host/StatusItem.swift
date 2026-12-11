// Dumb menubar host: reads one JSON frame per line on stdin and draws it. All logic lives in TypeScript.
import AppKit
import ServiceManagement

struct Row: Decodable { let name: String; let time: String; let next: Bool }
struct Header: Decodable { let day: String; let month: String; let year: String }
struct Frame: Decodable { let title: String; let header: Header; let rows: [Row]; let footer: String }

final class Host: NSObject, NSMenuDelegate {
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  let menu = NSMenu()
  var frame: Frame?

  override init() {
    super.init()
    item.button?.image = NSImage(systemSymbolName: "moon.stars", accessibilityDescription: "Prayer time")
    item.button?.imagePosition = .imageLeading
    menu.delegate = self
    item.menu = menu
  }

  func show(_ f: Frame) {
    frame = f
    item.button?.attributedTitle = NSAttributedString(
      string: " " + f.title,
      attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)])
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    guard let f = frame else { return }
    let header = NSMenuItem()
    header.attributedTitle = NSAttributedString(
      string: "\(f.header.day)  \(f.header.month) \(f.header.year)",
      attributes: [.font: NSFont.systemFont(ofSize: 15, weight: .medium)])
    menu.addItem(header)
    menu.addItem(.separator())
    let tabs = NSMutableParagraphStyle()
    tabs.tabStops = [NSTextTab(textAlignment: .right, location: 170)]
    for r in f.rows {
      let row = NSMenuItem()
      row.attributedTitle = NSAttributedString(
        string: "\(r.name)\t\(r.time)",
        attributes: [
          .font: NSFont.monospacedDigitSystemFont(ofSize: 14, weight: r.next ? .bold : .regular),
          .paragraphStyle: tabs,
        ])
      menu.addItem(row)
    }
    menu.addItem(.separator())
    menu.addItem(withTitle: f.footer, action: nil, keyEquivalent: "")
    if LoginItem.available {
      let login = NSMenuItem(title: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "")
      login.target = self
      login.state = LoginItem.enabled ? .on : .off
      menu.addItem(login)
    }
    let quit = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    menu.addItem(quit)
  }

  @objc func toggleLogin() { LoginItem.set(!LoginItem.enabled) }
}

// Only the packaged app can be a login item; a bare binary from `bun run start` has no bundle id.
enum LoginItem {
  static let available = Bundle.main.bundleIdentifier != nil
  static var enabled: Bool { SMAppService.mainApp.status == .enabled }

  static func set(_ on: Bool) {
    do { try on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() } catch {
      FileHandle.standardError.write(Data("login item: \(error)\n".utf8))
    }
  }

  // Turn it on the first time the app runs; after that the menu toggle decides.
  static func enableOnFirstRun() {
    let key = "loginItemConfigured"
    guard available, !UserDefaults.standard.bool(forKey: key) else { return }
    set(true)
    UserDefaults.standard.set(true, forKey: key)
  }
}

// In the app bundle the host is the parent: it starts the bundled core and reads its frames
// on stdin. Run bare, the core is the parent and already writes to our stdin.
func startCore() -> Process? {
  guard let core = Bundle.main.url(forAuxiliaryExecutable: "prayer-core") else { return nil }
  let proc = Process()
  let pipe = Pipe()
  proc.executableURL = core
  proc.environment = ProcessInfo.processInfo.environment.merging(["STATUS_ITEM_HOST": "-"]) { $1 }
  proc.standardOutput = pipe
  do { try proc.run() } catch {
    FileHandle.standardError.write(Data("core: \(error)\n".utf8))
    exit(1)
  }
  dup2(pipe.fileHandleForReading.fileDescriptor, STDIN_FILENO)
  return proc
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let host = Host()
let core = startCore()
NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: nil) { _ in
  core?.terminate()
}
LoginItem.enableOnFirstRun()

Thread.detachNewThread {
  let decoder = JSONDecoder()
  while let line = readLine() {
    guard let f = try? decoder.decode(Frame.self, from: Data(line.utf8)) else { continue }
    DispatchQueue.main.async { host.show(f) }
  }
  DispatchQueue.main.async { app.terminate(nil) }
}

app.run()
