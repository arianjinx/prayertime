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
  private let privacyButton = NSButton(title: "", target: nil, action: nil)
  private var playButtons: [NSButton] = []
  private var forms: [NSGridView] = []
  private var widths: [NSView] = []
  private var notes: [NSTextField] = []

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
    window.makeFirstResponder(nil)
  }

  func windowWillClose(_ notification: Notification) { controller.sounds.stop() }

  func placeChanged() {
    placeLabel.stringValue = describe(controller.place)
    showPrivacyButton(false)
  }

  func locationFailed() {
    placeLabel.stringValue = s[.locationDenied]
    showPrivacyButton(true)
  }

  /// The button to the Location Services pane shows only while access is off, and the window grows or
  /// shrinks with it so nothing slides under the toolbar.
  private func showPrivacyButton(_ shown: Bool) {
    guard privacyButton.isHidden == shown else { return }
    privacyButton.isHidden = !shown
    (window.contentViewController as? Panes)?.fit()
  }

  /// The play buttons turn into stop buttons while a sound plays.
  func soundsChanged() {
    let playing = controller.sounds.isPlaying
    for b in playButtons {
      b.image = (playing ? Glyph.stop : .play).image(16, label: s[playing ? .stop : .play])
    }
  }

  /// Rebuilds every pane, for a change of language. Each pane is a toolbar button, as in Apple's own
  /// Settings windows, and ends with the credit line; all share the widest pane's width. Right-to-left
  /// languages read the toolbar from the right, so General sits rightmost.
  private func build() {
    actions = [:]
    forms = []
    widths = []
    notes = []
    playButtons = []
    let direction: NSUserInterfaceLayoutDirection = s.language.isRightToLeft ? .rightToLeft : .leftToRight
    let panes: [(Strings.Key, Glyph, NSView)] = [
      (.general, .gear, general()), (.location, .location, location()), (.calculation, .sunHorizon, calculation()),
      (.notifications, .bell, notifications()), (.sounds, .speakerWave, sounds()),
    ]
    align()
    let views = panes.map { pane($0.2, direction) }
    let width = panes.map { $0.2.fittingSize.width }.max()! + 2 * Self.margin
    let tabs = Panes()
    tabs.tabStyle = .toolbar
    let order = Array(zip(panes, views))
    for ((key, glyph, _), view) in s.language.isRightToLeft ? order.reversed() : order {
      let page = NSViewController()
      page.view = view
      page.view.widthAnchor.constraint(equalToConstant: width).isActive = true
      let item = NSTabViewItem(viewController: page)
      item.identifier = "\(key)"
      item.label = s[key]
      item.image = glyph.image(18, label: s[key])
      tabs.addTabViewItem(item)
    }
    tabs.selectedTabViewItemIndex = tabs.tabViewItems.firstIndex { $0.identifier as? String == UserDefaults.standard.string(forKey: Panes.key) } ?? (s.language.isRightToLeft ? panes.count - 1 : 0)
    window.toolbarStyle = .preference
    window.contentViewController = tabs
    tabs.fit()
  }

  private var settings: Settings {
    get { controller.settings }
    set {
      controller.settings = newValue
      controller.save()
    }
  }

  // MARK: Panes

  private func general() -> NSView {
    let d = settings.display
    return form(
      [
        [label(s[.menuBar]), check(s[.showIcon], d.showIcon) { [unowned self] in settings.display.showIcon = $0 }],
        [label(s[.prayerName]), popup([s[.nameFull], s[.nameLetter], s[.nameHidden]], Display.Name.allCases.firstIndex(of: d.name)!) { [unowned self] in
          settings.display.name = Display.Name.allCases[$0]
        }],
        [label(s[.show]), popup([s[.countdown], s[.time]], Display.Value.allCases.firstIndex(of: d.value)!) { [unowned self] in
          settings.display.value = Display.Value.allCases[$0]
        }],
      ],
      [
        [label(s[.language]), check(s[.alwaysArabic], settings.forceArabic) { [unowned self] on in
          settings.forceArabic = on
          DispatchQueue.main.async { self.build() }
        }],
      ])
  }

  /// Current location and a named city are two exclusive sources, so they are radio buttons, and the
  /// city field only takes input while City is chosen. One line under them shows the place or what
  /// the search is doing.
  private func location() -> NSView {
    cityField.placeholderString = s[.cityName]
    cityField.target = self
    cityField.action = #selector(search)
    cityField.widthAnchor.constraint(equalToConstant: 180).isActive = true
    let searchButton = NSButton(title: s[.search], target: self, action: #selector(search))
    placeLabel.stringValue = describe(controller.place)
    placeLabel.textColor = .secondaryLabelColor
    placeLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    privacyButton.title = s[.openSystemSettings]
    privacyButton.controlSize = .small
    privacyButton.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    privacyButton.isHidden = true
    on(privacyButton) { _ in
      NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")!)
    }
    let current = NSButton(radioButtonWithTitle: s[.currentLocation], target: nil, action: nil)
    let city = NSButton(radioButtonWithTitle: s[.city], target: nil, action: nil)
    func sync() {
      let located = settings.useLocationServices
      current.state = located ? .on : .off
      city.state = located ? .off : .on
      cityField.isEnabled = !located
      searchButton.isEnabled = !located
    }
    sync()
    on(current) { [unowned self] _ in
      settings.useLocationServices = true
      sync()
      placeLabel.stringValue = s[.locating]
      showPrivacyButton(false)
      controller.locator.locate()
    }
    on(city) { [unowned self] _ in
      settings.useLocationServices = false
      sync()
      window.makeFirstResponder(cityField)
    }
    let placeRow = NSStackView(views: [placeLabel, privacyButton])
    placeRow.orientation = .vertical
    placeRow.alignment = .leading
    placeRow.spacing = 6
    let cityRow = NSStackView(views: [city, cityField, searchButton])
    cityRow.alignment = .firstBaseline
    let refresh = NSButton(title: s[.refresh], target: nil, action: nil)
    on(refresh) { [unowned self] _ in
      controller.schedules.refresh()
      for f in (try? FileManager.default.contentsOfDirectory(at: Cache.folder, includingPropertiesForKeys: nil)) ?? [] { try? FileManager.default.removeItem(at: f) }
      controller.reload()
    }
    return form(
      [
        [label(s[.locationSource]), current],
        [NSView(), cityRow],
        [NSView(), placeRow],
      ],
      [
        [NSView(), refresh],
      ])
  }

  private func calculation() -> NSView {
    let c = settings.calculation
    let methods = [s[.automatic]] + Method.allCases.map(s.methodName)
    let rules = [s[.automatic], s[.middleOfNight], s[.seventhOfNight], s[.twilightAngle]]
    let angles = [s[.methodDefault]] + stride(from: 12.0, through: 20.0, by: 0.5).map { String(format: "%.1f°", $0) }
    func angleIndex(_ a: Double?) -> Int { a.map { Int(($0 - 12) * 2) + 1 } ?? 0 }
    func angle(_ i: Int) -> Double? { i == 0 ? nil : 12 + Double(i - 1) / 2 }
    let cells = Prayer.allCases.map { p in
      [label(s.name(p)), stepper(c.adjustments[p] ?? 0, -30...30) { [unowned self] in settings.calculation.adjustments[p] = $0 == 0 ? nil : $0 }]
    }
    let adjust = NSGridView(views: stride(from: 0, to: cells.count, by: 2).map { cells[$0] + cells[$0 + 1] })
    adjust.rowSpacing = 6
    adjust.columnSpacing = 6
    adjust.column(at: 0).xPlacement = .trailing
    adjust.column(at: 2).xPlacement = .trailing
    adjust.column(at: 2).leadingPadding = 12
    adjust.rowAlignment = .firstBaseline
    let adjustLabel = label(s[.adjust])
    let offsets = [-2, -1, 0, 1, 2]
    let offsetTitles = [s[.twoDaysEarlier], s[.oneDayEarlier], s[.asCalculated], s[.oneDayLater], s[.twoDaysLater]]
    let g = form(
      [
        [label(s[.method]), popup(methods, c.method.flatMap { Method.allCases.firstIndex(of: $0) }.map { $0 + 1 } ?? 0) { [unowned self] in
          settings.calculation.method = $0 == 0 ? nil : Method.allCases[$0 - 1]
        }],
        [NSView(), note(.methodNote)],
        [label(s[.asr2]), popup([s[.shafii], s[.hanafi]], Madhab.allCases.firstIndex(of: c.madhab)!) { [unowned self] in
          settings.calculation.madhab = Madhab.allCases[$0]
        }],
        [NSView(), note(.publishedNote)],
        [label(s[.highLatitude]), popup(rules, HighLatitudeRule.allCases.firstIndex(of: c.highLatitude)!) { [unowned self] in
          settings.calculation.highLatitude = HighLatitudeRule.allCases[$0]
        }],
        [NSView(), note(.highLatitudeNote)],
      ],
      [
        [label(s[.fajrAngle]), popup(angles, angleIndex(c.fajrAngle)) { [unowned self] in settings.calculation.fajrAngle = angle($0) }],
        [label(s[.ishaAngle]), popup(angles, angleIndex(c.ishaAngle)) { [unowned self] in settings.calculation.ishaAngle = angle($0) }],
      ],
      [
        [adjustLabel, adjust],
      ],
      [
        [label(s[.hijriOffset]), popup(offsetTitles, offsets.firstIndex(of: c.hijriOffset) ?? 2) { [unowned self] in
          settings.calculation.hijriOffset = offsets[$0]
        }],
      ])
    let adjustRow = g.cell(for: adjustLabel)!.row!
    adjustRow.rowAlignment = .none
    g.cell(for: adjustLabel)!.yPlacement = .none
    g.cell(for: adjustLabel)!.customPlacementConstraints = [adjustLabel.firstBaselineAnchor.constraint(equalTo: cells[0][0].firstBaselineAnchor)]
    return g
  }

  private func notifications() -> NSView {
    let a = settings.alerts
    let rows = Prayer.allCases.map { p -> [NSView] in
      let adhan = check("", a.adhan.contains(p)) { [unowned self] on in
        if on { settings.alerts.adhan.insert(p) } else { settings.alerts.adhan.remove(p) }
      }
      let notice = check("", a.notify.contains(p)) { [unowned self] on in
        if on { settings.alerts.notify.insert(p) } else { settings.alerts.notify.remove(p) }
      }
      adhan.setAccessibilityLabel("\(s.name(p)) \(s[.adhan])")
      notice.setAccessibilityLabel("\(s.name(p)) \(s[.notification])")
      adhan.isHidden = p == .sunrise
      return [label(s.name(p)), adhan, notice]
    }
    let header = [s[.adhan], s[.notification]].map { title in
      let l = label(title)
      l.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
      l.textColor = .secondaryLabelColor
      return l
    }
    let reminders = [0, 5, 10, 15, 20, 30, 45, 60]
    let reminderTitles = reminders.map { $0 == 0 ? s[.off] : "\($0) \(s[.minutes])" }
    func reminder(_ key: Strings.Key, _ value: Int, _ set: @escaping (Int) -> Void) -> [NSView] {
      [label(s[key]), popup(reminderTitles, reminders.firstIndex(of: value) ?? 0) { set(reminders[$0]) }]
    }
    let table = NSGridView(views: [[NSGridCell.emptyContentView] + header] + rows)
    table.rowSpacing = 6
    table.columnSpacing = 18
    table.rowAlignment = .firstBaseline
    table.column(at: 0).xPlacement = .leading
    for column in 1...2 { table.column(at: column).xPlacement = .center }
    table.row(at: 0).bottomPadding = -2
    let alertLabel = label(s[.alertFor])
    let g = form(
      [[alertLabel, table]],
      [
        reminder(.remindFajr, a.reminderBeforeFajr) { [unowned self] in settings.alerts.reminderBeforeFajr = $0 },
        reminder(.remindSunrise, a.reminderBeforeSunrise) { [unowned self] in settings.alerts.reminderBeforeSunrise = $0 },
      ])
    g.row(at: 0).rowAlignment = .none
    g.cell(for: alertLabel)!.yPlacement = .none
    g.cell(for: alertLabel)!.customPlacementConstraints = [alertLabel.firstBaselineAnchor.constraint(equalTo: rows[0][0].firstBaselineAnchor)]
    return g
  }

  private func sounds() -> NSView {
    let a = settings.alerts
    let sounds = AlertSettings.Sound.allCases
    let soundTitles = [s[.makkah], s[.madinah], s[.fajrRecording], s[.custom]]
    func soundRow(_ key: Strings.Key, _ value: AlertSettings.Sound, _ set: @escaping (AlertSettings.Sound) -> Void) -> [NSView] {
      let play = NSButton(image: Glyph.play.image(16, label: s[.play]), target: nil, action: nil)
      play.isBordered = false
      playButtons.append(play)
      var chosen = value
      let pick = popup(soundTitles, sounds.firstIndex(of: value)!) { _ in }
      on(pick) { [unowned self] control in
        let i = (control as! NSPopUpButton).indexOfSelectedItem
        guard sounds[i] == .custom else {
          chosen = sounds[i]
          return set(chosen)
        }
        chooseFile { picked in
          if picked {
            chosen = .custom
            set(chosen)
          } else {
            pick.selectItem(at: sounds.firstIndex(of: chosen)!)
          }
        }
      }
      on(play) { [unowned self] _ in
        if controller.sounds.isPlaying { controller.sounds.stop() } else { controller.sounds.preview(chosen, custom: settings.alerts.customSoundPath, volume: settings.alerts.volume) }
      }
      let row = NSStackView(views: [pick, play])
      row.spacing = 6
      return [label(s[key]), row]
    }
    let slider = NSSlider(value: a.volume, minValue: 0, maxValue: 1, target: nil, action: nil)
    on(slider) { [unowned self] in settings.alerts.volume = ($0 as! NSSlider).doubleValue }
    let mirrored = s.language.isRightToLeft
    func volumeEnd(_ glyph: Glyph, filled: Bool) -> NSImageView {
      let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
        if mirrored {
          let mirror = NSAffineTransform()
          mirror.translateX(by: rect.width, yBy: 0)
          mirror.scaleX(by: -1, yBy: 1)
          mirror.concat()
        }
        glyph.draw(in: rect, filled: filled)
        return true
      }
      image.isTemplate = true
      let view = NSImageView(image: image)
      view.contentTintColor = .secondaryLabelColor
      return view
    }
    let quiet = volumeEnd(.speaker, filled: true)
    let loud = volumeEnd(.speakerWave, filled: false)
    let volume = NSStackView(views: [quiet, slider, loud])
    volume.spacing = 6
    slider.setContentHuggingPriority(.defaultLow, for: .horizontal)
    widths.append(volume)
    return form(
      [
        soundRow(.adhanSound, a.sound) { [unowned self] in settings.alerts.sound = $0 },
        soundRow(.fajrAdhan, a.fajrSound) { [unowned self] in settings.alerts.fajrSound = $0 },
        [label(s[.volume]), volume],
      ],
      [
        [NSView(), check(s[.dua], a.dua) { [unowned self] in settings.alerts.dua = $0 }],
        [NSView(), check(s[.pauseMusic], a.pauseMusic) { [unowned self] in settings.alerts.pauseMusic = $0 }],
      ])
  }

  // MARK: Actions

  @objc private func search() {
    let name = cityField.stringValue.trimmingCharacters(in: .whitespaces)
    guard !name.isEmpty else { return }
    placeLabel.stringValue = s[.locating]
    showPrivacyButton(false)
    controller.locator.search(name) { [weak self] place in
      guard let self else { return }
      guard let place else {
        placeLabel.stringValue = s[.notFound]
        return
      }
      settings.useLocationServices = false
      settings.place = place
      build()
      placeChanged()
    }
  }

  /// Clears every saved value in the app's defaults after a warning, except the menu bar spot and the
  /// login item's first-run mark, so the icon stays put and the app does not re-add itself to Login Items.
  @objc private func confirmReset() {
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = s[.resetQuestion]
    alert.informativeText = s[.resetInfo]
    alert.addButton(withTitle: s[.reset])
    alert.addButton(withTitle: s[.cancel])
    alert.beginSheetModal(for: window) { [unowned self] response in
      guard response == .alertFirstButtonReturn else { return }
      controller.sounds.stop()
      let defaults = UserDefaults.standard
      for key in defaults.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?.keys ?? [:].keys
      where !key.hasPrefix("NSStatusItem Preferred Position") && key != "loginItemConfigured" {
        defaults.removeObject(forKey: key)
      }
      controller.settings = Store.load()
      controller.apply()
      if controller.settings.useLocationServices { controller.locator.locate() }
      cityField.stringValue = ""
      build()
      placeChanged()
    }
  }

  private func chooseFile(_ done: @escaping (Bool) -> Void) {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.audio]
    panel.beginSheetModal(for: window) { [unowned self] response in
      guard response == .OK, let url = panel.url else { return done(false) }
      settings.alerts.customSoundPath = url.path
      done(true)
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

  /// A line under a control that says what it does, in the small secondary style, wrapped to the control width.
  private func note(_ key: Strings.Key) -> NSTextField {
    let note = NSTextField(wrappingLabelWithString: s[key])
    note.textColor = .secondaryLabelColor
    note.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    notes.append(note)
    return note
  }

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
    widths.append(p)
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

  /// One settings form: labels in a trailing column, controls on one leading edge, and a gap between
  /// sections. A row shorter than the widest one spreads its last control over the remaining columns.
  private func form(_ sections: [[NSView]]...) -> NSGridView {
    let rows = sections.flatMap { $0 }
    let columns = rows.map(\.count).max()!
    let g = NSGridView(views: rows.map { $0 + Array(repeating: NSGridCell.emptyContentView, count: columns - $0.count) })
    g.column(at: 0).xPlacement = .trailing
    for c in 1..<columns { g.column(at: c).xPlacement = .leading }
    g.rowAlignment = .firstBaseline
    g.rowSpacing = 10
    g.columnSpacing = 8
    var start = 0
    for (i, section) in sections.enumerated() {
      if i > 0 { g.row(at: start).topPadding = 16 }
      for (j, row) in section.enumerated() where row.count < columns {
        g.row(at: start + j).mergeCells(in: NSRange(location: row.count - 1, length: columns - row.count + 1))
        g.cell(atColumnIndex: row.count - 1, rowIndex: start + j).xPlacement = .leading
      }
      start += section.count
    }
    forms.append(g)
    return g
  }

  /// Every pane puts its labels in a column of the same width and gives popups and sliders one width,
  /// so switching panes leaves the edge between labels and controls where it was.
  private func align() {
    let labelWidth = forms.flatMap { g in (0..<g.numberOfRows).compactMap { g.cell(atColumnIndex: 0, rowIndex: $0).contentView?.fittingSize.width } }.max()!
    for g in forms { g.column(at: 0).width = labelWidth }
    let controlWidth = max(widths.map(\.fittingSize.width).max()!, 200)
    for v in widths { v.widthAnchor.constraint(equalToConstant: controlWidth).isActive = true }
    for n in notes { n.preferredMaxLayoutWidth = controlWidth }
  }

  private static let margin: CGFloat = 32

  /// The form and Reset to Defaults on the margin where the language starts reading, with the credit
  /// line centred under them. Pinned to the window's left or right edge by direction, since a stack
  /// view drops its trailing margin right to left. AppKit views do not inherit a direction, so every
  /// view gets it.
  private func pane(_ form: NSView, _ direction: NSUserInterfaceLayoutDirection) -> NSView {
    let credit = Signature.shared.creditButton()
    let reset = NSButton(title: s[.resetAll], target: self, action: #selector(confirmReset))
    let view = NSView()
    for v in [form, reset, credit] {
      v.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(v)
    }
    func start(_ v: NSView) -> NSLayoutConstraint {
      direction == .rightToLeft
        ? v.rightAnchor.constraint(equalTo: view.rightAnchor, constant: -Self.margin)
        : v.leftAnchor.constraint(equalTo: view.leftAnchor, constant: Self.margin)
    }
    NSLayoutConstraint.activate([
      form.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
      start(form),
      reset.topAnchor.constraint(equalTo: form.bottomAnchor, constant: 24),
      start(reset),
      credit.topAnchor.constraint(equalTo: reset.bottomAnchor, constant: 12),
      credit.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      credit.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14),
    ])
    func orient(_ v: NSView) {
      v.userInterfaceLayoutDirection = direction
      if let text = v as? NSTextField, text.alignment == .natural { text.alignment = direction == .rightToLeft ? .right : .left }
      v.subviews.forEach(orient)
    }
    orient(view)
    return view
  }
}

/// Resizes the window to each pane and keeps its top edge still, so the credit line always sits under
/// the pane's last row. Remembers the last pane for the next open.
private final class Panes: NSTabViewController {
  static let key = "settingsPane"

  override func tabView(_ tabView: NSTabView, didSelect item: NSTabViewItem?) {
    super.tabView(tabView, didSelect: item)
    UserDefaults.standard.set(item?.identifier, forKey: Self.key)
    fit()
  }

  func fit() {
    guard let window = view.window else { return }
    let item = tabViewItems[selectedTabViewItemIndex]
    window.title = item.label
    window.makeFirstResponder(nil)
    guard let pane = item.view else { return }
    let size = window.frameRect(forContentRect: NSRect(origin: .zero, size: pane.fittingSize)).size
    let frame = NSRect(x: window.frame.minX, y: window.frame.maxY - size.height, width: size.width, height: size.height)
    window.setFrame(frame, display: true, animate: window.isVisible)
  }
}
