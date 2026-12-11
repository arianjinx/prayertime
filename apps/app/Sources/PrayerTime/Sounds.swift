import AVFoundation
import AppKit
import PrayerCore

/// Plays the adhan, then the dua when it is on. Pauses Music or Spotify for the length of it and
/// starts them again after, but only a player this app paused.
final class Sounds: NSObject, AVAudioPlayerDelegate {
  var onChange: () -> Void = {}
  private var player: AVAudioPlayer?
  private var queue: [URL] = []
  private var volume: Float = 0.8
  private var paused: [String] = []

  var isPlaying: Bool { player != nil }

  func playAdhan(for prayer: Prayer, _ s: AlertSettings) {
    stop()
    let sound = prayer == .fajr ? s.fajrSound : s.sound
    guard let adhan = Self.url(sound, custom: s.customSoundPath) else { return }
    queue = [adhan] + (s.dua ? [Self.bundled("dua")].compactMap { $0 } : [])
    volume = Float(min(1, max(0, s.volume)))
    if s.pauseMusic { paused = MusicPlayers.pausePlaying() }
    next()
  }

  func preview(_ sound: AlertSettings.Sound, custom: String?, volume: Double) {
    stop()
    guard let url = Self.url(sound, custom: custom) else { return }
    queue = [url]
    self.volume = Float(volume)
    next()
  }

  func stop() {
    queue = []
    player?.stop()
    finish()
  }

  private func next() {
    guard !queue.isEmpty else { return finish() }
    let url = queue.removeFirst()
    guard let p = try? AVAudioPlayer(contentsOf: url) else { return next() }
    p.volume = volume
    p.delegate = self
    player = p
    p.play()
    onChange()
  }

  private func finish() {
    let wasPlaying = player != nil
    player = nil
    MusicPlayers.resume(paused)
    paused = []
    if wasPlaying { onChange() }
  }

  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    MainActor.assumeIsolated { next() }
  }

  static func url(_ sound: AlertSettings.Sound, custom: String?) -> URL? {
    switch sound {
    case .makkah: bundled("adhan-1")
    case .madinah: bundled("adhan-2")
    case .fajr: bundled("fajr")
    case .custom: custom.map { URL(fileURLWithPath: $0) }.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil } ?? bundled("adhan-1")
    }
  }

  static func bundled(_ name: String) -> URL? { Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "sounds") }
}

/// Music and Spotify, driven by Apple Events. A player that is not running is never started.
enum MusicPlayers {
  static let apps = ["com.apple.Music": "Music", "com.spotify.client": "Spotify"]

  static func pausePlaying() -> [String] {
    var paused: [String] = []
    for (id, name) in apps where !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty {
      let script = "tell application \"\(name)\" to if player state is playing then\npause\nreturn \"paused\"\nend if"
      if run(script) == "paused" { paused.append(name) }
    }
    return paused
  }

  static func resume(_ names: [String]) {
    for name in names { _ = run("tell application \"\(name)\" to play") }
  }

  private static func run(_ source: String) -> String? {
    var error: NSDictionary?
    return NSAppleScript(source: source)?.executeAndReturnError(&error).stringValue
  }
}
