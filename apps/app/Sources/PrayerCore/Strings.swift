import Foundation

/// Every word the app shows, in English, French and Arabic.
public struct Strings: Sendable {
  public let language: Language

  public init(_ language: Language) { self.language = language }

  public enum Key: CaseIterable, Sendable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha, jumuah
    case hijriYear, kemenag, calculated, silent, stopAdhan, settings, timeFor, reminder
    case general, location, calculation, notifications, advanced
    case showIcon, prayerName, nameFull, nameLetter, nameHidden, show, countdown, time, alwaysArabic
    case useMyLocation, city, search, notFound, locating, locationDenied
    case method, automatic, asr2, shafii, hanafi, highLatitude, middleOfNight, seventhOfNight, twilightAngle
    case fajrAngle, ishaAngle, methodDefault, adjust, minutes
    case adhan, notification, adhanSound, fajrAdhan, makkah, madinah, fajrRecording, custom, chooseFile, volume, dua
    case remindFajr, remindSunrise, off, pauseMusic, hijriOffset, days, refresh, publishedNote
    case resetAll, resetQuestion, resetInfo, reset, cancel, menuBar, language, schedule
  }

  private static let table: [Key: [String]] = [
    .fajr: ["Fajr", "Fajr", "الفجر"],
    .sunrise: ["Sunrise", "Chourouk", "الشروق"],
    .dhuhr: ["Dhuhr", "Dhohr", "الظهر"],
    .asr: ["Asr", "Asr", "العصر"],
    .maghrib: ["Maghrib", "Maghrib", "المغرب"],
    .isha: ["Isha", "Icha", "العشاء"],
    .jumuah: ["Jumuah", "Joumou’a", "الجمعة"],
    .hijriYear: ["h", "H", "هـ"],
    .kemenag: ["Kemenag RI", "Kemenag RI", "كمنآغ"],
    .calculated: ["calculated", "calculé", "محسوب"],
    .silent: ["Silent Mode", "Mode silencieux", "الوضع الصامت"],
    .stopAdhan: ["Stop Adhan", "Arrêter l’adhan", "إيقاف الأذان"],
    .settings: ["Settings…", "Réglages…", "الإعدادات…"],
    .timeFor: ["It’s time for %@ (%@)", "C’est l’heure de %@ (%@)", "حان وقت %@ (%@)"],
    .reminder: ["%@ in %d minutes", "%@ dans %d minutes", "%@ بعد %d دقيقة"],
    .general: ["General", "Général", "عام"],
    .location: ["Location", "Lieu", "الموقع"],
    .calculation: ["Calculation", "Calcul", "الحساب"],
    .notifications: ["Notifications", "Notifications", "التنبيهات"],
    .advanced: ["Advanced", "Avancé", "متقدم"],
    .showIcon: ["Show the icon", "Afficher l’icône", "إظهار الأيقونة"],
    .prayerName: ["Prayer name:", "Nom de la prière :", "اسم الصلاة:"],
    .nameFull: ["In full", "En entier", "كاملًا"],
    .nameLetter: ["One letter", "Une lettre", "حرف واحد"],
    .nameHidden: ["Hidden", "Masqué", "مخفي"],
    .show: ["Show:", "Afficher :", "إظهار:"],
    .countdown: ["Countdown", "Compte à rebours", "العد التنازلي"],
    .time: ["Time", "Heure", "الوقت"],
    .alwaysArabic: ["Always use Arabic", "Toujours en arabe", "العربية دائمًا"],
    .useMyLocation: ["Use my location", "Utiliser ma position", "استخدام موقعي"],
    .city: ["City:", "Ville :", "المدينة:"],
    .search: ["Search", "Rechercher", "بحث"],
    .notFound: ["No city by that name", "Aucune ville de ce nom", "لا توجد مدينة بهذا الاسم"],
    .locating: ["Finding your location…", "Recherche de votre position…", "جارٍ تحديد موقعك…"],
    .locationDenied: ["Location Services is off for PrayerTime", "Le service de localisation est désactivé pour PrayerTime", "خدمات الموقع متوقفة لـ PrayerTime"],
    .method: ["Method:", "Méthode :", "الطريقة:"],
    .automatic: ["Automatic", "Automatique", "تلقائي"],
    .asr2: ["Asr:", "Asr :", "العصر:"],
    .shafii: ["Shafi’i", "Chafiite", "الشافعي"],
    .hanafi: ["Hanafi", "Hanafite", "الحنفي"],
    .highLatitude: ["High latitude:", "Haute latitude :", "خطوط العرض العليا:"],
    .middleOfNight: ["Middle of the night", "Milieu de la nuit", "منتصف الليل"],
    .seventhOfNight: ["Seventh of the night", "Septième de la nuit", "سُبع الليل"],
    .twilightAngle: ["Twilight angle", "Angle du crépuscule", "زاوية الشفق"],
    .fajrAngle: ["Fajr angle:", "Angle du Fajr :", "زاوية الفجر:"],
    .ishaAngle: ["Isha angle:", "Angle de l’Icha :", "زاوية العشاء:"],
    .methodDefault: ["Method’s", "De la méthode", "حسب الطريقة"],
    .adjust: ["Adjust:", "Ajuster :", "تعديل:"],
    .minutes: ["min", "min", "د"],
    .adhan: ["Adhan", "Adhan", "الأذان"],
    .notification: ["Notification", "Notification", "إشعار"],
    .adhanSound: ["Adhan:", "Adhan :", "الأذان:"],
    .fajrAdhan: ["Fajr adhan:", "Adhan du Fajr :", "أذان الفجر:"],
    .makkah: ["Makkah", "La Mecque", "مكة"],
    .madinah: ["Madinah", "Médine", "المدينة"],
    .fajrRecording: ["Fajr", "Fajr", "الفجر"],
    .custom: ["Custom file", "Fichier personnel", "ملف خاص"],
    .chooseFile: ["Choose…", "Choisir…", "اختيار…"],
    .volume: ["Volume:", "Volume :", "مستوى الصوت:"],
    .dua: ["Dua after the adhan", "Dua après l’adhan", "الدعاء بعد الأذان"],
    .remindFajr: ["Remind before Fajr:", "Rappel avant le Fajr :", "تذكير قبل الفجر:"],
    .remindSunrise: ["Remind before sunrise:", "Rappel avant le lever :", "تذكير قبل الشروق:"],
    .off: ["Off", "Non", "إيقاف"],
    .pauseMusic: ["Pause music during the adhan", "Mettre la musique en pause pendant l’adhan", "إيقاف الموسيقى أثناء الأذان"],
    .hijriOffset: ["Hijri date:", "Date hégirienne :", "التاريخ الهجري:"],
    .days: ["days", "jours", "أيام"],
    .refresh: ["Refresh the schedule", "Actualiser les horaires", "تحديث المواقيت"],
    .resetAll: ["Reset to Defaults…", "Rétablir les réglages par défaut…", "استعادة الإعدادات الافتراضية…"],
    .resetQuestion: ["Reset PrayerTime to its defaults?", "Rétablir les réglages par défaut de PrayerTime ?", "استعادة الإعدادات الافتراضية لـ PrayerTime؟"],
    .resetInfo: [
      "Every setting goes back to its default. Start at Login and the menu bar position stay as they are.",
      "Chaque réglage reprend sa valeur par défaut. Le lancement à l’ouverture de session et la place dans la barre des menus ne changent pas.",
      "تعود كل الإعدادات إلى قيمها الافتراضية، ويبقى التشغيل عند تسجيل الدخول وموضع الأيقونة في شريط القوائم كما هما.",
    ],
    .reset: ["Reset", "Réinitialiser", "إعادة الضبط"],
    .menuBar: ["Menu bar:", "Barre des menus :", "شريط القوائم:"],
    .language: ["Language:", "Langue :", "اللغة:"],
    .schedule: ["Schedule:", "Horaires :", "المواقيت:"],
    .cancel: ["Cancel", "Annuler", "إلغاء"],
    .publishedNote: [
      "In Indonesia the times come from Kemenag RI’s published schedule while the method is Kemenag and Asr is Shafi’i.",
      "En Indonésie, les horaires viennent du calendrier publié par le Kemenag RI tant que la méthode est Kemenag et l’Asr chafiite.",
      "في إندونيسيا تؤخذ المواقيت من جدول وزارة الشؤون الدينية ما دامت الطريقة كمنآغ والعصر على المذهب الشافعي.",
    ],
  ]

  public subscript(_ key: Key) -> String { Self.table[key]![Self.index(language)] }

  private static func index(_ l: Language) -> Int { l == .english ? 0 : l == .french ? 1 : 2 }

  public func name(_ p: Prayer) -> String {
    self[[Key.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha][p.rawValue]]
  }

  /// Dhuhr is Jumuah on a Friday at the place.
  public func name(_ p: Prayer, on day: LocalDay, weekdayIn zone: TimeZone) -> String {
    if p == .dhuhr, Calendar.gregorian(zone).component(.weekday, from: day.start(in: zone).addingTimeInterval(43200)) == 6 {
      return self[.jumuah]
    }
    return name(p)
  }

  public func timeFor(_ p: String, at time: String) -> String { String(format: self[.timeFor], p, time) }
  public func reminder(_ p: String, minutes: Int) -> String { String(format: self[.reminder], p, minutes) }

  public func methodName(_ m: Method) -> String {
    switch m {
    case .kemenag: "Kemenag RI (Indonesia)"
    case .muslimWorldLeague: "Muslim World League"
    case .northAmerica: "ISNA (North America)"
    case .egypt: "Egyptian General Authority"
    case .ummAlQura: "Umm al-Qura (Makkah)"
    case .karachi: "University of Karachi"
    case .dubai: "Dubai"
    case .qatar: "Qatar"
    case .kuwait: "Kuwait"
    case .singapore: "MUIS (Singapore)"
    case .malaysia: "JAKIM (Malaysia)"
    case .turkey: "Diyanet (Türkiye)"
    case .tehran: "Tehran Institute of Geophysics"
    case .france: "UOIF (France, 12°)"
    }
  }

  /// "22 Jumada II 1448h"
  public func hijri(_ h: Hijri) -> String {
    var cal = Calendar(identifier: .islamicUmmAlQura)
    cal.locale = Locale(identifier: language.rawValue)
    return "\(h.day)  \(cal.monthSymbols[h.month - 1]) \(h.year)\(self[.hijriYear])"
  }
}
