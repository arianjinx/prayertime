// The floor for the speed rungs: an AppKit status item and nothing else. Built plain, it draws one
// title once. Built with -D TICK, it redraws a seconds countdown on each wall-clock second, the
// least work a menubar countdown can do. scripts/bench measures both beside PrayerTime.
import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
item.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
item.button?.title = "Asr -1:02:03"
FileHandle.standardError.write(Data("drawn\n".utf8))
#if TICK
final class Ticker: NSObject {
  @objc func tick(_ timer: Timer) {
    let s = Int(Date().timeIntervalSince1970)
    item.button?.title = String(format: "Asr -%d:%02d:%02d", s / 3600 % 10, s / 60 % 60, 59 - s % 60)
    timer.fireDate = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.down) + 1.002)
  }
}
let ticker = Ticker()
let timer = Timer(timeInterval: 1000, target: ticker, selector: #selector(Ticker.tick(_:)), userInfo: nil, repeats: true)
timer.tolerance = 0.02
RunLoop.main.add(timer, forMode: .common)
timer.fireDate = Date()
#endif
app.run()
