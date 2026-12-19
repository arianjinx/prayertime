import Foundation

/// Every word the app shows, in English, French and Arabic.
public struct Strings: Sendable {
  public let language: Language

  public init(_ language: Language) { self.language = language }

  public enum Key: CaseIterable, Sendable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha, jumuah
    case hijriYear, kemenag, calculated, silent, stopAdhan, settings, timeFor, reminder
    case general, location, calculation, notifications, sounds
    case showIcon, prayerName, nameFull, nameLetter, nameHidden, show, countdown, time, alwaysArabic
    case locationSource, currentLocation, city, cityName, search, notFound, locating, locationDenied, openSystemSettings
    case method, automatic, asr2, shafii, hanafi, highLatitude, middleOfNight, seventhOfNight, twilightAngle
    case fajrAngle, ishaAngle, methodDefault, adjust, minutes
    case alertFor, adhan, notification, adhanSound, fajrAdhan, makkah, madinah, fajrRecording, custom, volume, dua, play, stop
    case remindFajr, remindSunrise, off, pauseMusic, hijriOffset, twoDaysEarlier, oneDayEarlier, asCalculated, oneDayLater, twoDaysLater, refresh, publishedNote, methodNote, highLatitudeNote
    case resetAll, resetQuestion, resetInfo, reset, cancel, menuBar, language
  }

  private static let table: [Key: [String]] = [
    .fajr: ["Fajr", "Fajr", "الفجر"],
    .sunrise: ["Sunrise", "Chourouk", "الشروق"],
    .dhuhr: ["Dhuhr", "Dhohr", "الظهر"],
    .asr: ["Asr", "Asr", "العصر"],
    .maghrib: ["Maghrib", "Maghrib", "المغرب"],
    .isha: ["Isha", "Icha", "العشاء"],
    .jumuah: ["Jumuah", "Joumou’a", "الجمعة"],
    .hijriYear: ["AH", "AH", "هـ"],
    .kemenag: ["Kemenag RI", "Kemenag RI", "وزارة الشؤون الدينية"],
    .calculated: ["Calculated", "Calculé", "محسوب"],
    .silent: ["Silent Mode", "Mode silencieux", "الوضع الصامت"],
    .stopAdhan: ["Stop Adhan", "Arrêter l’adhan", "إيقاف الأذان"],
    .settings: ["Settings…", "Réglages…", "الإعدادات…"],
    .timeFor: ["Starts now, at %@.", "Commence maintenant, à %@.", "حان الوقت، الساعة %@."],
    .reminder: ["Starts in %d minutes.", "Commence dans %d minutes.", "بعد %d دقيقة."],
    .general: ["General", "Général", "عام"],
    .location: ["Location", "Lieu", "الموقع"],
    .calculation: ["Calculation", "Calcul", "الحساب"],
    .notifications: ["Notifications", "Notifications", "الإشعارات"],
    .sounds: ["Sounds", "Sons", "الأصوات"],
    .showIcon: ["Show the icon", "Afficher l’icône", "إظهار الأيقونة"],
    .prayerName: ["Prayer name:", "Nom de la prière :", "اسم الصلاة:"],
    .nameFull: ["In Full", "En entier", "كاملًا"],
    .nameLetter: ["One Letter", "Une lettre", "حرف واحد"],
    .nameHidden: ["Hidden", "Masqué", "مخفي"],
    .show: ["Show:", "Afficher :", "إظهار:"],
    .countdown: ["Countdown", "Compte à rebours", "العد التنازلي"],
    .time: ["Time", "Heure", "الوقت"],
    .alwaysArabic: ["Always use Arabic", "Toujours en arabe", "العربية دائمًا"],
    .locationSource: ["Location:", "Position :", "الموقع:"],
    .currentLocation: ["Current location", "Position actuelle", "الموقع الحالي"],
    .city: ["City", "Ville", "مدينة"],
    .cityName: ["City name", "Nom de la ville", "اسم المدينة"],
    .search: ["Search", "Rechercher", "بحث"],
    .notFound: ["No city by that name", "Aucune ville de ce nom", "لا توجد مدينة بهذا الاسم"],
    .locating: ["Finding your location…", "Recherche de votre position…", "جارٍ تحديد موقعك…"],
    .locationDenied: ["Location Services is off for PrayerTime", "« Service de localisation » est désactivé pour PrayerTime", "خدمات الموقع متوقفة لتطبيق PrayerTime"],
    .openSystemSettings: ["Open System Settings", "Ouvrir Réglages Système", "فتح إعدادات النظام"],
    .method: ["Method:", "Méthode :", "الطريقة:"],
    .automatic: ["Automatic", "Automatique", "تلقائي"],
    .asr2: ["Asr method:", "Calcul de l’Asr :", "حساب العصر:"],
    .shafii: ["Shafi’i", "Chafiite", "الشافعي"],
    .hanafi: ["Hanafi", "Hanafite", "الحنفي"],
    .highLatitude: ["High latitude:", "Haute latitude :", "خطوط العرض العليا:"],
    .methodNote: [
      "Automatic follows the method most mosques in your country use.",
      "Automatique suit la méthode de la plupart des mosquées de votre pays.",
      "التلقائي يتبع الطريقة التي تعتمدها معظم المساجد في بلدك.",
    ],
    .highLatitudeNote: [
      "Sets Fajr and Isha where twilight lasts all night.",
      "Fixe le Fajr et l’Icha là où le crépuscule dure toute la nuit.",
      "يحدد الفجر والعشاء حيث يستمر الشفق طوال الليل.",
    ],
    .middleOfNight: ["Middle of the Night", "Milieu de la nuit", "منتصف الليل"],
    .seventhOfNight: ["Seventh of the Night", "Septième de la nuit", "سُبع الليل"],
    .twilightAngle: ["Twilight Angle", "Angle du crépuscule", "زاوية الشفق"],
    .fajrAngle: ["Fajr angle:", "Angle du Fajr :", "زاوية الفجر:"],
    .ishaAngle: ["Isha angle:", "Angle de l’Icha :", "زاوية العشاء:"],
    .methodDefault: ["Method Default", "Selon la méthode", "حسب الطريقة"],
    .adjust: ["Adjust (min):", "Ajuster (min) :", "تعديل (د):"],
    .minutes: ["min", "min", "د"],
    .alertFor: ["Alert:", "Alerte :", "التنبيه:"],
    .adhan: ["Adhan", "Adhan", "الأذان"],
    .notification: ["Notification", "Notification", "إشعار"],
    .adhanSound: ["Adhan:", "Adhan :", "الأذان:"],
    .fajrAdhan: ["Fajr adhan:", "Adhan du Fajr :", "أذان الفجر:"],
    .makkah: ["Makkah", "La Mecque", "مكة"],
    .madinah: ["Madinah", "Médine", "المدينة"],
    .fajrRecording: ["Fajr", "Fajr", "الفجر"],
    .custom: ["Other…", "Autre…", "أخرى…"],
    .volume: ["Volume:", "Volume :", "مستوى الصوت:"],
    .dua: ["Play dua after the adhan", "Jouer la doua après l’adhan", "تشغيل الدعاء بعد الأذان"],
    .remindFajr: ["Remind before Fajr:", "Rappel avant le Fajr :", "تذكير قبل الفجر:"],
    .remindSunrise: ["Remind before sunrise:", "Rappel avant le Chourouk :", "تذكير قبل الشروق:"],
    .off: ["Off", "Désactivé", "إيقاف"],
    .pauseMusic: ["Pause music during the adhan", "Mettre la musique en pause pendant l’adhan", "إيقاف الموسيقى أثناء الأذان"],
    .hijriOffset: ["Hijri date:", "Date hégirienne :", "التاريخ الهجري:"],
    .twoDaysEarlier: ["2 days earlier", "2 jours plus tôt", "قبل يومين"],
    .oneDayEarlier: ["1 day earlier", "1 jour plus tôt", "قبل يوم"],
    .asCalculated: ["As calculated", "Tel que calculé", "كما هو محسوب"],
    .oneDayLater: ["1 day later", "1 jour plus tard", "بعد يوم"],
    .twoDaysLater: ["2 days later", "2 jours plus tard", "بعد يومين"],
    .play: ["Play", "Écouter", "تشغيل"],
    .stop: ["Stop", "Arrêter", "إيقاف"],
    .refresh: ["Refresh Schedule", "Actualiser les horaires", "تحديث المواقيت"],
    .resetAll: ["Reset to Defaults…", "Rétablir les réglages par défaut…", "استعادة الإعدادات الافتراضية…"],
    .resetQuestion: ["Reset PrayerTime to its defaults?", "Rétablir les réglages par défaut de PrayerTime ?", "استعادة إعدادات PrayerTime الافتراضية؟"],
    .resetInfo: [
      "Every setting goes back to its default. Start at Login and the menu bar position stay as they are.",
      "Chaque réglage reprend sa valeur par défaut. Le lancement à l’ouverture de session et la place dans la barre des menus ne changent pas.",
      "تعود كل الإعدادات إلى قيمها الافتراضية، ويبقى التشغيل عند تسجيل الدخول وموضع الأيقونة في شريط القوائم كما هما.",
    ],
    .reset: ["Reset", "Réinitialiser", "إعادة الضبط"],
    .menuBar: ["Menu bar:", "Barre des menus :", "شريط القوائم:"],
    .language: ["Language:", "Langue :", "اللغة:"],
    .cancel: ["Cancel", "Annuler", "إلغاء"],
    .publishedNote: [
      "In Indonesia, times come from the schedule Kemenag RI publishes when Method is Kemenag RI and Asr is Shafi’i.",
      "En Indonésie, les horaires viennent du calendrier publié par le Kemenag RI lorsque la méthode est Kemenag RI et l’Asr chafiite.",
      "في إندونيسيا تؤخذ المواقيت من جدول وزارة الشؤون الدينية عندما تكون الطريقة وزارة الشؤون الدينية (إندونيسيا) والعصر على المذهب الشافعي.",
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

  public func timeFor(_ time: String) -> String { String(format: self[.timeFor], time) }
  /// Arabic counts 3 to 10 with a plural and 11 and up with a singular noun.
  public func reminder(minutes: Int) -> String {
    let text = String(format: self[.reminder], minutes)
    return language == .arabic && (3...10).contains(minutes) ? text.replacingOccurrences(of: "دقيقة", with: "دقائق") : text
  }

  public func methodName(_ m: Method) -> String {
    let names: [String] = switch m {
    case .kemenag: ["Kemenag RI (Indonesia)", "Kemenag RI (Indonésie)", "وزارة الشؤون الدينية (إندونيسيا)"]
    case .muslimWorldLeague: ["Muslim World League", "Ligue islamique mondiale", "رابطة العالم الإسلامي"]
    case .northAmerica: ["ISNA (North America)", "ISNA (Amérique du Nord)", "ISNA (أمريكا الشمالية)"]
    case .egypt: ["Egyptian General Authority of Survey", "Autorité générale égyptienne d’arpentage", "الهيئة المصرية العامة للمساحة"]
    case .ummAlQura: ["Umm al-Qura (Makkah)", "Umm al-Qura (La Mecque)", "أم القرى (مكة)"]
    case .karachi: ["University of Karachi", "Université de Karachi", "جامعة كراتشي"]
    case .dubai: ["Dubai", "Dubaï", "دبي"]
    case .qatar: ["Qatar", "Qatar", "قطر"]
    case .kuwait: ["Kuwait", "Koweït", "الكويت"]
    case .singapore: ["MUIS (Singapore)", "MUIS (Singapour)", "MUIS (سنغافورة)"]
    case .malaysia: ["JAKIM (Malaysia)", "JAKIM (Malaisie)", "JAKIM (ماليزيا)"]
    case .turkey: ["Diyanet (Türkiye)", "Diyanet (Turquie)", "ديانت (تركيا)"]
    case .tehran: ["Tehran Institute of Geophysics", "Institut de géophysique de Téhéran", "معهد الجيوفيزياء بطهران"]
    case .france: ["UOIF (France, 12°)", "UOIF (France, 12°)", "UOIF (فرنسا، 12°)"]
    }
    return names[Self.index(language)]
  }

  /// "22 Jumada II 1448 AH"
  public func hijri(_ h: Hijri) -> String {
    var cal = Calendar(identifier: .islamicUmmAlQura)
    cal.locale = Locale(identifier: language.rawValue)
    return "\(h.day) \(cal.monthSymbols[h.month - 1]) \(h.year)\u{00A0}\(self[.hijriYear])"
  }
}
