import AppKit
import PrayerCore
import UserNotifications

/// The status item, its menu and the one timer. Each tick reads the clock once, draws the title if
/// it changed, fires the alerts that are due and sets the timer for the next moment anything changes.
final class Controller: NSObject, NSMenuDelegate {
  let item = Signature.shared.statusItem(length: NSStatusItem.variableLength)
  let menu = NSMenu()
  let schedules = Schedules()
  let sounds = Sounds()
  let locator = Locator()
  var settings = Store.load()
  var strings = Strings(.english)
  var days: [DaySchedule] = []
  var loaded: (day: LocalDay, place: Place, calc: Calculation)?
  var book = AlertBook()
  var screensAsleep = false
  var settingsWindow: SettingsWindow?
  let trace = UserDefaults.standard.bool(forKey: "trace")
  private var timer: Timer?
  private var shown = ""
  private lazy var settingsItem = NSMenuItem(title: "", action: #selector(openSettings), keyEquivalent: ",")
  private lazy var silentItem = NSMenuItem(title: "", action: #selector(toggleSilent), keyEquivalent: "")
  private lazy var stopItem = NSMenuItem(title: "", action: #selector(stopAdhan), keyEquivalent: "")

  var place: Place { settings.place ?? .malang }

  override init() {
    super.init()
    item.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    item.button?.imagePosition = .imageLeading
    menu.delegate = self
    item.menu = menu
    for i in [settingsItem, silentItem, stopItem] { i.target = self }
    schedules.onFetched = { [unowned self] in reload() }
    sounds.onChange = { [unowned self] in
      menu.update()
      settingsWindow?.soundsChanged()
    }
    locator.onPlace = { [unowned self] p in
      settings.place = p
      save()
      settingsWindow?.placeChanged()
    }
    locator.onError = { [unowned self] _ in settingsWindow?.locationFailed() }
    let ws = NSWorkspace.shared.notificationCenter
    ws.addObserver(self, selector: #selector(screensSlept), name: NSWorkspace.screensDidSleepNotification, object: nil)
    ws.addObserver(self, selector: #selector(screensWoke), name: NSWorkspace.screensDidWakeNotification, object: nil)
    ws.addObserver(self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)
    let nc = NotificationCenter.default
    nc.addObserver(self, selector: #selector(clockChanged), name: .NSSystemClockDidChange, object: nil)
    nc.addObserver(self, selector: #selector(clockChanged), name: .NSSystemTimeZoneDidChange, object: nil)
    nc.addObserver(self, selector: #selector(clockChanged), name: NSLocale.currentLocaleDidChangeNotification, object: nil)
    apply()
    if settings.useLocationServices { locator.locate() }
  }

  /// Settings changed: redraw, rebuild the days and ask for what the new settings need.
  func apply() {
    strings = Strings(Language.preferred(Locale.preferredLanguages, forceArabic: settings.forceArabic))
    item.button?.image = settings.display.showIcon ? Self.icon : nil
    item.button?.imagePosition = settings.display.showIcon ? .imageLeading : .noImage
    if Signature.isPackaged, !settings.alerts.notify.isEmpty || settings.alerts.reminderBeforeFajr > 0 || settings.alerts.reminderBeforeSunrise > 0 {
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
    reload()
  }

  func save() {
    Store.save(settings)
    apply()
  }

  func reload() {
    loaded = nil
    shown = ""
    tick()
  }

  static let icon: NSImage? = {
    let image = NSImage(systemSymbolName: "moon.stars", accessibilityDescription: "Prayer time")
    image?.isTemplate = true
    return image
  }()

  @objc func tick() {
    let now = Date()
    let place = place
    let zone = place.timeZone
    let today = LocalDay(now, in: zone)
    if loaded?.day != today || loaded?.place != place || loaded?.calc != settings.calculation {
      days = schedules.days(around: today, place: place, calc: settings.calculation)
      loaded = (today, place, settings.calculation)
    }
    let next = nextPrayer(days, after: now)
    // Right-to-left text lays out a leading space at its far end, so the gap after the icon goes last.
    let text = next.map { next in
      let words = title(next, now: now, display: settings.display, strings: strings, zone: zone)
      return strings.language.isRightToLeft ? words + " " : " " + words
    } ?? "—"
    if text != shown {
      item.button?.title = text
      shown = text
    }
    if trace, let next {
      FileHandle.standardError.write(Data("\(now.timeIntervalSince1970) \(text.trimmingCharacters(in: .whitespaces)) \(next.at.timeIntervalSince1970)\n".utf8))
    }
    let planned = plan(days, settings.alerts)
    for alert in book.take(planned, now: now) { fire(alert) }
    let countdownVisible = settings.display.value == .countdown && !screensAsleep
    let wake = nextWake(
      now: now, countdownVisible: countdownVisible, nextPrayer: next?.at, nextAlert: book.nextDue(planned, after: now),
      dayEnd: today.adding(days: 1).start(in: zone))
    schedule(at: wake)
  }

  private func schedule(at date: Date) {
    if let timer {
      timer.fireDate = date
      return
    }
    let t = Timer(fireAt: date, interval: 86400, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
    t.tolerance = 0.02
    RunLoop.main.add(t, forMode: .common)
    timer = t
  }

  private func fire(_ alert: Alert) {
    let name = strings.name(alert.prayer, on: alert.key.day, weekdayIn: place.timeZone)
    switch alert.kind {
    case .adhan:
      if !settings.alerts.silent { sounds.playAdhan(for: alert.prayer, settings.alerts) }
    case .notice:
      notify(name, strings.timeFor(clock(alert.fireAt, in: place.timeZone)), sound: !settings.alerts.silent && !settings.alerts.adhan.contains(alert.prayer))
    case .reminder:
      let minutes = alert.prayer == .fajr ? settings.alerts.reminderBeforeFajr : settings.alerts.reminderBeforeSunrise
      notify(name, strings.reminder(minutes: minutes), sound: !settings.alerts.silent)
    }
  }

  private func notify(_ title: String, _ body: String, sound: Bool) {
    if trace { FileHandle.standardError.write(Data("notify \(title): \(body)\n".utf8)) }
    guard Signature.isPackaged else { return }
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    if sound { content.sound = .default }
    UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    tick()
    menu.removeAllItems()
    let zone = place.timeZone
    let now = Date()
    let today = LocalDay(now, in: zone)
    guard let schedule = days.first(where: { $0.day == today }) else { return }
    let next = nextPrayer(days, after: now)
    let rightToLeft = strings.language.isRightToLeft
    menu.userInterfaceLayoutDirection = rightToLeft ? .rightToLeft : .leftToRight
    menu.addItem(.sectionHeader(title: strings.hijri(Hijri(today, offset: settings.calculation.hijriOffset))))
    for p in Prayer.allCases {
      let isNext = next?.prayer == p && next?.at == schedule.times[p]
      menu.addItem(prayerRow(strings.name(p, on: today, weekdayIn: zone), clock(schedule.times[p], in: zone), isNext: isNext, rightToLeft: rightToLeft))
    }
    menu.addItem(.separator())
    menu.addItem(withTitle: "\(place.name) · \(strings[schedule.source == .kemenag ? .kemenag : .calculated])", action: nil, keyEquivalent: "")
    if sounds.isPlaying {
      stopItem.title = strings[.stopAdhan]
      menu.addItem(stopItem)
    }
    silentItem.title = strings[.silent]
    silentItem.state = settings.alerts.silent ? .on : .off
    menu.addItem(silentItem)
    settingsItem.title = strings[.settings]
    Signature.shared.menuFooter(settings: settingsItem).forEach(menu.addItem)
  }

  /// A prayer and its time as a view, since a menu item with no action is drawn greyed whatever its
  /// colour, and the next prayer must stand out from the rest.
  private func prayerRow(_ name: String, _ time: String, isNext: Bool, rightToLeft: Bool) -> NSMenuItem {
    let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: isNext ? .semibold : .regular)
    let labels = [name, time].map { text in
      let l = NSTextField(labelWithString: text)
      l.font = font
      l.textColor = isNext ? .labelColor : .secondaryLabelColor
      return l
    }
    let row = NSStackView(views: labels)
    row.distribution = .equalSpacing
    row.userInterfaceLayoutDirection = rightToLeft ? .rightToLeft : .leftToRight
    row.edgeInsets = NSEdgeInsets(top: 3, left: 17, bottom: 3, right: 17)
    row.frame.size = NSSize(width: 180, height: row.fittingSize.height)
    row.autoresizingMask = [.width]
    let item = NSMenuItem()
    item.view = row
    item.setAccessibilityLabel("\(name) \(time)")
    return item
  }

  @objc func toggleSilent() {
    settings.alerts.silent.toggle()
    if settings.alerts.silent { sounds.stop() }
    save()
  }

  @objc func stopAdhan() { sounds.stop() }

  @objc func openSettings() {
    if settingsWindow == nil { settingsWindow = SettingsWindow(controller: self) }
    settingsWindow?.show()
  }

  @objc private func screensSlept() {
    screensAsleep = true
    tick()
  }

  @objc private func screensWoke() {
    screensAsleep = false
    tick()
  }

  @objc private func woke() {
    schedules.refresh()
    if settings.useLocationServices { locator.locate() }
    reload()
  }

  @objc private func clockChanged() { reload() }
}
