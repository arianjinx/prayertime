import AppKit
import PrayerCore
import UniformTypeIdentifiers

/// Built on first open only, so an app that is never configured never pays for it. Every control
/// writes straight to the controller's settings, which saves and redraws.
final class SettingsWindow: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private unowned let controller: Controller
  private var s: Strings { controller.strings }
  private var actions: [ObjectIdentifier: (NSControl) -> Void] = [:]
  private let cityField = NSTextField()
  private let placeLabel = NSTextField(labelWithString: "")
  private let statusLabel = NSTextField(labelWithString: "")

  init(controller: Controller) {
    self.controller = controller
    window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 400), styleMask: [.titled, .closable], backing: .buffered, defer: true)
    super.init()
    window.isReleasedWhenClosed = false
    window.delegate = self
    build()
  }

  func show() {
    NSApp.activate()
    window.center()
    window.makeKeyAndOrderFront(nil)
  }

  func windowWillClose(_ notification: Notification) { controller.sounds.stop() }

  func placeChanged() {
    placeLabel.stringValue = describe(controller.place)
    statusLabel.stringValue = ""
  }

  func locationFailed() { statusLabel.stringValue = s[.locationDenied] }

  /// Rebuilds every tab, for a change of language.
  private func build() {
    actions = [:]
    window.title = "PrayerTime \(s[.settings].replacingOccurrences(of: "…", with: ""))"
    let tabs = NSTabView()
    for (key, view) in [(Strings.Key.general, general()), (.location, location()), (.calculation, calculation()), (.notifications, notifications()), (.advanced, advanced())] {
      let tab = NSTabViewItem()
      tab.label = s[key]
      tab.view = pad(view)
      tabs.addTabViewItem(tab)
    }
    let content = NSStackView(views: [tabs, Signature.shared.creditButton()])
    content.orientation = .vertical
    content.spacing = 12
    content.edgeInsets = NSEdgeInsets(top: 12, left: 16, bottom: 16, right: 16)
    content.userInterfaceLayoutDirection = s.language.isRightToLeft ? .rightToLeft : .leftToRight
    tabs.widthAnchor.constraint(greaterThanOrEqualToConstant: 500).isActive = true
    window.contentView = content
    window.setContentSize(content.fittingSize)
  }

  private var settings: Settings {
    get { controller.settings }
    set {
      controller.settings = newValue
      controller.save()
    }
  }

  // MARK: Tabs

  private func general() -> NSView {
    let d = settings.display
    return grid([
      [NSView(), check(s[.showIcon], d.showIcon) { [unowned self] in settings.display.showIcon = $0 }],
      [label(s[.prayerName]), popup([s[.nameFull], s[.nameLetter], s[.nameHidden]], Display.Name.allCases.firstIndex(of: d.name)!) { [unowned self] in
        settings.display.name = Display.Name.allCases[$0]
      }],
      [label(s[.show]), popup([s[.countdown], s[.time]], Display.Value.allCases.firstIndex(of: d.value)!) { [unowned self] in
        settings.display.value = Display.Value.allCases[$0]
      }],
    ])
  }

  private func location() -> NSView {
    cityField.placeholderString = "Malang"
    cityField.target = self
    cityField.action = #selector(search)
    cityField.widthAnchor.constraint(equalToConstant: 220).isActive = true
    let searchButton = NSButton(title: s[.search], target: self, action: #selector(search))
    placeLabel.stringValue = describe(controller.place)
    placeLabel.textColor = .secondaryLabelColor
    statusLabel.textColor = .secondaryLabelColor
    return grid([
      [NSView(), check(s[.useMyLocation], settings.useLocationServices) { [unowned self] on in
        settings.useLocationServices = on
        if on {
          statusLabel.stringValue = s[.locating]
          controller.locator.locate()
        }
      }],
      [label(s[.city]), NSStackView(views: [cityField, searchButton])],
      [NSView(), placeLabel],
      [NSView(), statusLabel],
    ])
  }

  private func calculation() -> NSView {
    let c = settings.calculation
    let methods = [s[.automatic]] + Method.allCases.map(s.methodName)
    let rules = [s[.automatic], s[.middleOfNight], s[.seventhOfNight], s[.twilightAngle]]
    let angles = [s[.methodDefault]] + stride(from: 12.0, through: 20.0, by: 0.5).map { String(format: "%.1f°", $0) }
    func angleIndex(_ a: Double?) -> Int { a.map { Int(($0 - 12) * 2) + 1 } ?? 0 }
    func angle(_ i: Int) -> Double? { i == 0 ? nil : 12 + Double(i - 1) / 2 }
    let adjust = NSStackView(views: Prayer.allCases.map { p in
      let field = stepper(c.adjustments[p] ?? 0, -30...30) { [unowned self] in settings.calculation.adjustments[p] = $0 == 0 ? nil : $0 }
      let stack = NSStackView(views: [NSTextField(labelWithString: s.name(p)), field])
      stack.orientation = .vertical
      stack.spacing = 2
      return stack
    })
    let note = NSTextField(wrappingLabelWithString: s[.publishedNote])
    note.textColor = .secondaryLabelColor
    note.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    note.preferredMaxLayoutWidth = 340
    return grid([
      [label(s[.method]), popup(methods, c.method.flatMap { Method.allCases.firstIndex(of: $0) }.map { $0 + 1 } ?? 0) { [unowned self] in
        settings.calculation.method = $0 == 0 ? nil : Method.allCases[$0 - 1]
      }],
      [label(s[.asr2]), popup([s[.shafii], s[.hanafi]], Madhab.allCases.firstIndex(of: c.madhab)!) { [unowned self] in
        settings.calculation.madhab = Madhab.allCases[$0]
      }],
      [label(s[.highLatitude]), popup(rules, HighLatitudeRule.allCases.firstIndex(of: c.highLatitude)!) { [unowned self] in
        settings.calculation.highLatitude = HighLatitudeRule.allCases[$0]
      }],
      [label(s[.fajrAngle]), popup(angles, angleIndex(c.fajrAngle)) { [unowned self] in settings.calculation.fajrAngle = angle($0) }],
      [label(s[.ishaAngle]), popup(angles, angleIndex(c.ishaAngle)) { [unowned self] in settings.calculation.ishaAngle = angle($0) }],
      [label(s[.adjust]), adjust],
      [NSView(), note],
    ])
  }

  private func notifications() -> NSView {
    let a = settings.alerts
    let rows = Prayer.allCases.map { p -> [NSView] in
      let adhan = check(s[.adhan], a.adhan.contains(p)) { [unowned self] on in
        if on { settings.alerts.adhan.insert(p) } else { settings.alerts.adhan.remove(p) }
      }
      let notice = check(s[.notification], a.notify.contains(p)) { [unowned self] on in
        if on { settings.alerts.notify.insert(p) } else { settings.alerts.notify.remove(p) }
      }
      if p == .sunrise { adhan.isEnabled = false }
      return [label(s.name(p)), NSStackView(views: [adhan, notice])]
    }
    let reminders = [0, 5, 10, 15, 20, 30, 45, 60]
    let reminderTitles = reminders.map { $0 == 0 ? s[.off] : "\($0) \(s[.minutes])" }
    func reminder(_ key: Strings.Key, _ value: Int, _ set: @escaping (Int) -> Void) -> [NSView] {
      [label(s[key]), popup(reminderTitles, reminders.firstIndex(of: value) ?? 0) { set(reminders[$0]) }]
    }
    return grid(rows + [
      reminder(.remindFajr, a.reminderBeforeFajr) { [unowned self] in settings.alerts.reminderBeforeFajr = $0 },
      reminder(.remindSunrise, a.reminderBeforeSunrise) { [unowned self] in settings.alerts.reminderBeforeSunrise = $0 },
    ])
  }

  private func advanced() -> NSView {
    let a = settings.alerts
    let sounds = AlertSettings.Sound.allCases
    let soundTitles = [s[.makkah], s[.madinah], s[.fajrRecording], s[.custom]]
    func soundRow(_ key: Strings.Key, _ value: AlertSettings.Sound, _ set: @escaping (AlertSettings.Sound) -> Void) -> [NSView] {
      let play = NSButton(image: NSImage(systemSymbolName: "play.circle", accessibilityDescription: "Play")!, target: nil, action: nil)
      play.isBordered = false
      let pick = popup(soundTitles, sounds.firstIndex(of: value)!) { [unowned self] i in
        if sounds[i] == .custom { chooseFile() }
        set(sounds[i])
      }
      on(play) { [unowned self] _ in
        let current = sounds[pick.indexOfSelectedItem]
        if controller.sounds.isPlaying { controller.sounds.stop() } else { controller.sounds.preview(current, custom: settings.alerts.customSoundPath, volume: settings.alerts.volume) }
      }
      return [label(s[key]), NSStackView(views: [pick, play])]
    }
    let volume = NSSlider(value: a.volume, minValue: 0, maxValue: 1, target: nil, action: nil)
    volume.widthAnchor.constraint(equalToConstant: 180).isActive = true
    on(volume) { [unowned self] in settings.alerts.volume = ($0 as! NSSlider).doubleValue }
    let offsets = [-2, -1, 0, 1, 2]
    let refresh = NSButton(title: s[.refresh], target: nil, action: nil)
    on(refresh) { [unowned self] _ in
      controller.schedules.refresh()
      for f in (try? FileManager.default.contentsOfDirectory(at: Cache.folder, includingPropertiesForKeys: nil)) ?? [] { try? FileManager.default.removeItem(at: f) }
      controller.reload()
    }
    return grid([
      soundRow(.adhanSound, a.sound) { [unowned self] in settings.alerts.sound = $0 },
      soundRow(.fajrAdhan, a.fajrSound) { [unowned self] in settings.alerts.fajrSound = $0 },
      [label(s[.volume]), volume],
      [NSView(), check(s[.dua], a.dua) { [unowned self] in settings.alerts.dua = $0 }],
      [NSView(), check(s[.pauseMusic], a.pauseMusic) { [unowned self] in settings.alerts.pauseMusic = $0 }],
      [label(s[.hijriOffset]), popup(offsets.map { $0 == 0 ? "0" : String(format: "%+d %@", $0, s[.days]) }, offsets.firstIndex(of: settings.calculation.hijriOffset) ?? 2) { [unowned self] in
        settings.calculation.hijriOffset = offsets[$0]
      }],
      [NSView(), check(s[.alwaysArabic], settings.forceArabic) { [unowned self] on in
        settings.forceArabic = on
        DispatchQueue.main.async { self.build() }
      }],
      [NSView(), refresh],
    ])
  }

  // MARK: Actions

  @objc private func search() {
    let name = cityField.stringValue.trimmingCharacters(in: .whitespaces)
    guard !name.isEmpty else { return }
    statusLabel.stringValue = s[.locating]
    controller.locator.search(name) { [weak self] place in
      guard let self else { return }
      guard let place else {
        statusLabel.stringValue = s[.notFound]
        return
      }
      settings.useLocationServices = false
      settings.place = place
      build()
      placeChanged()
    }
  }

  private func chooseFile() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.audio]
    panel.beginSheetModal(for: window) { [unowned self] response in
      if response == .OK, let url = panel.url { settings.alerts.customSoundPath = url.path }
    }
  }

  @objc private func changed(_ sender: NSControl) { actions[ObjectIdentifier(sender)]?(sender) }

  // MARK: Building blocks

  private func describe(_ p: Place) -> String {
    let source = controller.settings.calculation.usesPublishedSchedule(at: p) ? " · \(s[.kemenag])" : ""
    return "\(p.name) (\(String(format: "%.3f, %.3f", p.latitude, p.longitude)), \(p.timeZoneID))\(source)"
  }

  private func on(_ control: NSControl, _ action: @escaping (NSControl) -> Void) {
    control.target = self
    control.action = #selector(changed(_:))
    actions[ObjectIdentifier(control)] = action
  }

  private func label(_ text: String) -> NSTextField { NSTextField(labelWithString: text) }

  private func check(_ title: String, _ value: Bool, _ set: @escaping (Bool) -> Void) -> NSButton {
    let b = NSButton(checkboxWithTitle: title, target: nil, action: nil)
    b.state = value ? .on : .off
    on(b) { set(($0 as! NSButton).state == .on) }
    return b
  }

  private func popup(_ titles: [String], _ selected: Int, _ set: @escaping (Int) -> Void) -> NSPopUpButton {
    let p = NSPopUpButton()
    p.addItems(withTitles: titles)
    p.selectItem(at: selected)
    on(p) { set(($0 as! NSPopUpButton).indexOfSelectedItem) }
    return p
  }

  private func stepper(_ value: Int, _ range: ClosedRange<Int>, _ set: @escaping (Int) -> Void) -> NSView {
    let field = NSTextField(labelWithString: "\(value)")
    field.alignment = .center
    field.widthAnchor.constraint(equalToConstant: 28).isActive = true
    let step = NSStepper()
    step.minValue = Double(range.lowerBound)
    step.maxValue = Double(range.upperBound)
    step.integerValue = value
    on(step) {
      field.integerValue = $0.integerValue
      set($0.integerValue)
    }
    return NSStackView(views: [field, step])
  }

  private func grid(_ rows: [[NSView]]) -> NSView {
    let g = NSGridView(views: rows)
    g.column(at: 0).xPlacement = .trailing
    g.rowSpacing = 10
    g.columnSpacing = 10
    return g
  }

  private func pad(_ view: NSView) -> NSView {
    let stack = NSStackView(views: [view])
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
    return stack
  }
}
