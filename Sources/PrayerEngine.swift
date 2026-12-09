import Foundation
import SwiftUI
import UIKit
import CoreText
import AVFoundation
import UserNotifications
import WidgetKit

struct CityInfo: Identifiable {
    let id: Int; let countryAr: String; let countryEn: String; let ar: String; let en: String
    let lat: Double; let lng: Double; let tzId: String
}
struct MethodInfo: Identifiable {
    let id: Int; let ar: String; let en: String; let fajr: Double; let isha: Double; let ishaMin: Int; let margin: Double
}

class PrayerEngine: ObservableObject {
    static let shared = PrayerEngine()
    static let suite = UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard
    var player: AVAudioPlayer?
    private var loadedFontNames: [Int: String] = [:]

    let cities = [
        CityInfo(id: 0, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "المنصورية", en: "El Mansouria", lat: 33.6835, lng: -7.2919, tzId: "Africa/Casablanca"),
        CityInfo(id: 1, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "الدار البيضاء", en: "Casablanca", lat: 33.5731, lng: -7.5898, tzId: "Africa/Casablanca"),
        CityInfo(id: 2, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "المحمدية", en: "Mohammedia", lat: 33.6861, lng: -7.3830, tzId: "Africa/Casablanca"),
        CityInfo(id: 3, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "الرباط", en: "Rabat", lat: 34.0209, lng: -6.8416, tzId: "Africa/Casablanca"),
        CityInfo(id: 4, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "مراكش", en: "Marrakech", lat: 31.6295, lng: -7.9811, tzId: "Africa/Casablanca"),
        CityInfo(id: 5, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "فاس", en: "Fès / Fez", lat: 34.0181, lng: -5.0078, tzId: "Africa/Casablanca"),
        CityInfo(id: 6, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "طنجة", en: "Tanger / Tangier", lat: 35.7595, lng: -5.8340, tzId: "Africa/Casablanca"),
        CityInfo(id: 7, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "أكادير", en: "Agadir", lat: 30.4278, lng: -9.5981, tzId: "Africa/Casablanca"),
        CityInfo(id: 8, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "مكناس", en: "Meknès", lat: 33.8935, lng: -5.5473, tzId: "Africa/Casablanca"),
        CityInfo(id: 9, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "وجدة", en: "Oujda", lat: 34.6814, lng: -1.9086, tzId: "Africa/Casablanca"),
        CityInfo(id: 10, countryAr: "المغرب", countryEn: "Maroc / Morocco", ar: "العيون", en: "Laâyoune", lat: 27.1253, lng: -13.1625, tzId: "Africa/Casablanca"),
        CityInfo(id: 11, countryAr: "الجزائر", countryEn: "Algérie / Algeria", ar: "الجزائر العاصمة", en: "Alger", lat: 36.7538, lng: 3.0588, tzId: "Africa/Algiers"),
        CityInfo(id: 12, countryAr: "الجزائر", countryEn: "Algérie / Algeria", ar: "وهران", en: "Oran", lat: 35.6971, lng: -0.6308, tzId: "Africa/Algiers"),
        CityInfo(id: 13, countryAr: "تونس", countryEn: "Tunisie / Tunisia", ar: "تونس العاصمة", en: "Tunis", lat: 36.8065, lng: 10.1815, tzId: "Africa/Tunis"),
        CityInfo(id: 14, countryAr: "مصر", countryEn: "Égypte / Egypt", ar: "القاهرة", en: "Le Caire / Cairo", lat: 30.0444, lng: 31.2357, tzId: "Africa/Cairo"),
        CityInfo(id: 15, countryAr: "السعودية", countryEn: "Arabie Saoudite / KSA", ar: "مكة المكرمة", en: "Makkah", lat: 21.4225, lng: 39.8262, tzId: "Asia/Riyadh"),
        CityInfo(id: 16, countryAr: "السعودية", countryEn: "Arabie Saoudite / KSA", ar: "المدينة المنورة", en: "Madinah", lat: 24.5247, lng: 39.5692, tzId: "Asia/Riyadh"),
        CityInfo(id: 17, countryAr: "فرنسا", countryEn: "France", ar: "باريس", en: "Paris", lat: 48.8566, lng: 2.3522, tzId: "Europe/Paris"),
        CityInfo(id: 18, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "روما", en: "Roma", lat: 41.9028, lng: 12.4964, tzId: "Europe/Rome"),
        CityInfo(id: 19, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "ميلانو", en: "Milano", lat: 45.4642, lng: 9.1900, tzId: "Europe/Rome"),
        CityInfo(id: 20, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "بارما", en: "Parma", lat: 44.8015, lng: 10.3279, tzId: "Europe/Rome"),
        CityInfo(id: 21, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "كوليكيو", en: "Collecchio", lat: 44.7533, lng: 10.2144, tzId: "Europe/Rome"),
        CityInfo(id: 22, countryAr: "إسبانيا", countryEn: "Espagne / Spain", ar: "مدريد", en: "Madrid", lat: 40.4168, lng: -3.7038, tzId: "Europe/Madrid"),
        CityInfo(id: 23, countryAr: "بلجيكا", countryEn: "Belgique / Belgium", ar: "بروكسل", en: "Bruxelles", lat: 50.8503, lng: 4.3517, tzId: "Europe/Brussels"),
        CityInfo(id: 24, countryAr: "ألمانيا", countryEn: "Allemagne / Germany", ar: "برلين", en: "Berlin", lat: 52.5200, lng: 13.4050, tzId: "Europe/Berlin"),
        CityInfo(id: 25, countryAr: "بريطانيا", countryEn: "Royaume-Uni / UK", ar: "لندن", en: "London", lat: 51.5072, lng: -0.1276, tzId: "Europe/London")
    ]

    let methods = [
        MethodInfo(id: 0, ar: "وزارة الأوقاف المغرب (19° / 17°)", en: "Maroc Habous (19° / 17°)", fajr: 19.0, isha: 17.0, ishaMin: 0, margin: 5.0),
        MethodInfo(id: 1, ar: "رابطة العالم الإسلامي (18° / 17°)", en: "MWL (18° / 17°)", fajr: 18.0, isha: 17.0, ishaMin: 0, margin: 0.0),
        MethodInfo(id: 2, ar: "أم القرى مكة (18.5° / 90m)", en: "Umm Al-Qura (18.5° / 90m)", fajr: 18.5, isha: 0.0, ishaMin: 90, margin: 0.0),
        MethodInfo(id: 3, ar: "الهيئة المصرية (19.5° / 17.5°)", en: "Egyptian (19.5° / 17.5°)", fajr: 19.5, isha: 17.5, ishaMin: 0, margin: 0.0),
        MethodInfo(id: 4, ar: "أوروبا / أمريكا (15° / 15°)", en: "ISNA / Europe (15° / 15°)", fajr: 15.0, isha: 15.0, ishaMin: 0, margin: 0.0)
    ]

    let fontsList = ["الخط الافتراضي (Default)", "خط الرباط (Rabat)", "خط أميري (Amiri)", "الخط المغربي (Almaghribi)", "خط حسيني (Hussaini)"]
    let prayerOrder = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]

    @Published var appLang: Int = PrayerEngine.suite.integer(forKey: "app_lang") { didSet { PrayerEngine.suite.set(appLang, forKey: "app_lang"); WidgetCenter.shared.reloadAllTimelines() } }
    @Published var cityIdx: Int = PrayerEngine.suite.integer(forKey: "city_idx") { didSet { PrayerEngine.suite.set(cityIdx, forKey: "city_idx"); refreshAll() } }
    @Published var methodIdx: Int = PrayerEngine.suite.integer(forKey: "method_idx") { didSet { PrayerEngine.suite.set(methodIdx, forKey: "method_idx"); refreshAll() } }
    @Published var dstMode: Int = PrayerEngine.suite.integer(forKey: "dst_mode") { didSet { PrayerEngine.suite.set(dstMode, forKey: "dst_mode"); refreshAll() } }
    @Published var soundNormal: Int = PrayerEngine.suite.integer(forKey: "sound_normal") { didSet { PrayerEngine.suite.set(soundNormal, forKey: "sound_normal"); refreshAll() } }
    @Published var soundFajr: Int = PrayerEngine.suite.object(forKey: "sound_fajr") as? Int ?? 2 { didSet { PrayerEngine.suite.set(soundFajr, forKey: "sound_fajr"); refreshAll() } }
    @Published var themeIdx: Int = PrayerEngine.suite.integer(forKey: "theme_idx") { didSet { PrayerEngine.suite.set(themeIdx, forKey: "theme_idx") } }
    @Published var fontIdx: Int = PrayerEngine.suite.integer(forKey: "font_idx") { didSet { PrayerEngine.suite.set(fontIdx, forKey: "font_idx") } }
    @Published var volume: Float = PrayerEngine.suite.object(forKey: "volume") as? Float ?? 0.8 { didSet { PrayerEngine.suite.set(volume, forKey: "volume"); player?.volume = volume } }
    @Published var widgetShowCity: Bool = PrayerEngine.suite.object(forKey: "widget_show_city") as? Bool ?? true { didSet { PrayerEngine.suite.set(widgetShowCity, forKey: "widget_show_city"); WidgetCenter.shared.reloadAllTimelines() } }

    @Published var enableFajr: Bool = PrayerEngine.suite.object(forKey: "enable_Fajr") as? Bool ?? true { didSet { PrayerEngine.suite.set(enableFajr, forKey: "enable_Fajr"); scheduleNotifications() } }
    @Published var enableDhuhr: Bool = PrayerEngine.suite.object(forKey: "enable_Dhuhr") as? Bool ?? true { didSet { PrayerEngine.suite.set(enableDhuhr, forKey: "enable_Dhuhr"); scheduleNotifications() } }
    @Published var enableAsr: Bool = PrayerEngine.suite.object(forKey: "enable_Asr") as? Bool ?? true { didSet { PrayerEngine.suite.set(enableAsr, forKey: "enable_Asr"); scheduleNotifications() } }
    @Published var enableMaghrib: Bool = PrayerEngine.suite.object(forKey: "enable_Maghrib") as? Bool ?? true { didSet { PrayerEngine.suite.set(enableMaghrib, forKey: "enable_Maghrib"); scheduleNotifications() } }
    @Published var enableIsha: Bool = PrayerEngine.suite.object(forKey: "enable_Isha") as? Bool ?? true { didSet { PrayerEngine.suite.set(enableIsha, forKey: "enable_Isha"); scheduleNotifications() } }
    @Published var enableReminder: Bool = PrayerEngine.suite.object(forKey: "enable_reminder") as? Bool ?? true { didSet { PrayerEngine.suite.set(enableReminder, forKey: "enable_reminder"); scheduleNotifications() } }

    @Published var hexTitles: String = PrayerEngine.suite.string(forKey: "hex_titles") ?? "#00579B" { didSet { PrayerEngine.suite.set(hexTitles, forKey: "hex_titles") } }
    @Published var hexBoxBg: String = PrayerEngine.suite.string(forKey: "hex_box_bg") ?? "#FFFFFF" { didSet { PrayerEngine.suite.set(hexBoxBg, forKey: "hex_box_bg") } }
    @Published var boxOpacity: Double = PrayerEngine.suite.object(forKey: "box_opacity") as? Double ?? 0.35 { didSet { PrayerEngine.suite.set(boxOpacity, forKey: "box_opacity") } }
    @Published var hexCity: String = PrayerEngine.suite.string(forKey: "hex_city") ?? "#00579C" { didSet { PrayerEngine.suite.set(hexCity, forKey: "hex_city") } }
    @Published var hexDate: String = PrayerEngine.suite.string(forKey: "hex_date") ?? "#00695C" { didSet { PrayerEngine.suite.set(hexDate, forKey: "hex_date") } }
    @Published var hexRem: String = PrayerEngine.suite.string(forKey: "hex_rem") ?? "#004D40" { didSet { PrayerEngine.suite.set(hexRem, forKey: "hex_rem") } }
    @Published var hexHours: String = PrayerEngine.suite.string(forKey: "hex_hours") ?? "#1A237E" { didSet { PrayerEngine.suite.set(hexHours, forKey: "hex_hours") } }

    @Published var customBgData: Data? = PrayerEngine.suite.data(forKey: "custom_bg") { didSet { PrayerEngine.suite.set(customBgData, forKey: "custom_bg") } }
    @Published var isPlaying = false
    @Published var timings: [String: String] = [:]

    init() {
        registerBundledFonts()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        refreshAll()
    }

    func colorFromHex(_ hex: String) -> Color {
        var h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if h.count != 6 { h = "00579C" }
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        return Color(red: Double((int >> 16) & 0xFF) / 255.0, green: Double((int >> 8) & 0xFF) / 255.0, blue: Double(int & 0xFF) / 255.0)
    }

    func hexFromColor(_ color: Color) -> String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }

    func prayerName(_ key: String) -> String {
        let map: [String: [String]] = [
            "Fajr": ["الفجر", "Fajr", "Fajr", "Fajr"],
            "Sunrise": ["الشروق", "Lever du soleil", "Sunrise", "Alba"],
            "Dhuhr": ["الظهر", "Dhuhr", "Dhuhr", "Dhuhr"],
            "Asr": ["العصر", "Asr", "Asr", "Asr"],
            "Maghrib": ["المغرب", "Maghrib", "Maghrib", "Maghrib"],
            "Isha": ["العشاء", "Isha", "Isha", "Isha"]
        ]
        return map[key]?[min(max(appLang, 0), 3)] ?? key
    }


    func flagForCountry(_ c: String) -> String {
        if c.contains("Maroc") || c.contains("المغرب") { return "🇲🇦" }
        if c.contains("Alg") || c.contains("الجزائر") { return "🇩🇿" }
        if c.contains("Tunis") || c.contains("تونس") { return "🇹🇳" }
        if c.contains("gypt") || c.contains("مصر") { return "🇪🇬" }
        if c.contains("Arabie") || c.contains("KSA") || c.contains("السعودية") { return "🇸🇦" }
        if c.contains("France") || c.contains("فرنسا") { return "🇫🇷" }
        if c.contains("Ital") || c.contains("إيطاليا") { return "🇮🇹" }
        if c.contains("Espag") || c.contains("إسبانيا") { return "🇪🇸" }
        if c.contains("Belg") || c.contains("بلجيكا") { return "🇧🇪" }
        if c.contains("Allem") || c.contains("ألمانيا") { return "🇩🇪" }
        if c.contains("Royaume") || c.contains("UK") || c.contains("بريطانيا") { return "🇬🇧" }
        return "🌍"
    }
    func currentFlag() -> String {
        let c = cities[min(max(cityIdx, 0), cities.count - 1)]
        return flagForCountry(c.countryEn)
    }
    func boxFillColor(isDark: Bool) -> Color {
        return isDark
            ? Color(red: 18.0/255.0, green: 30.0/255.0, blue: 38.0/255.0).opacity(0.05)
            : Color(red: 250.0/255.0, green: 252.0/255.0, blue: 1.0).opacity(0.05)
    }

    func tr(_ ar: String, _ fr: String, _ en: String, _ it: String) -> String {
        [ar, fr, en, it][min(max(appLang, 0), 3)]
    }

    private func registerBundledFonts() {
        let files = [1: "font_rabat", 2: "font_amiri", 3: "font_almaghribi", 4: "font_hussaini"]
        for (idx, base) in files {
            if let url = Bundle.main.url(forResource: base, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
                if let provider = CGDataProvider(url: url as CFURL), let cgFont = CGFont(provider) {
                    let ctFont = CTFontCreateWithGraphicsFont(cgFont, 18, nil, nil)
                    loadedFontNames[idx] = CTFontCopyPostScriptName(ctFont) as String
                }
            }
        }
    }

    func appFont(size: CGFloat, bold: Bool = true) -> Font {
        if let name = loadedFontNames[fontIdx] { return .custom(name, size: size) }
        return bold ? .system(size: size, weight: .bold) : .system(size: size)
    }

    func refreshAll() {
        let city = cities[min(max(cityIdx, 0), cities.count - 1)]
        let method = methods[min(max(methodIdx, 0), methods.count - 1)]
        timings = computeTimings(date: Date(), city: city, method: method, dstMode: dstMode)
        scheduleNotifications()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func computeTimings(date: Date, city: CityInfo, method: MethodInfo, dstMode: Int) -> [String: String] {
        let cal = Calendar(identifier: .gregorian)
        let cityTz = TimeZone(identifier: city.tzId) ?? .current
        let baseTz = Double(cityTz.secondsFromGMT(for: date)) / 3600.0
        let tz = dstMode == 1 ? baseTz + 1.0 : (dstMode == 2 ? baseTz - 1.0 : baseTz)

        var y = Double(cal.component(.year, from: date))
        var m = Double(cal.component(.month, from: date))
        let d = Double(cal.component(.day, from: date))
        if m <= 2 { y -= 1; m += 12 }
        let a = floor(y / 100.0); let b = 2 - a + floor(a / 4.0)
        let jd = floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + d + b - 1524.5

        func sunPos(_ julian: Double) -> (Double, Double) {
            let days = julian - 2451545.0
            let g = (357.529 + 0.98560028 * days).truncatingRemainder(dividingBy: 360.0) * .pi / 180.0
            let q = (280.459 + 0.98564736 * days).truncatingRemainder(dividingBy: 360.0)
            let l = (q + 1.915 * sin(g) + 0.020 * sin(2 * g)).truncatingRemainder(dividingBy: 360.0) * .pi / 180.0
            let e = (23.439 - 0.00000036 * days) * .pi / 180.0
            let ra = atan2(cos(e) * sin(l), cos(l)) * 180.0 / .pi / 15.0
            return (asin(sin(e) * sin(l)), q / 15.0 - ((ra + 24.0).truncatingRemainder(dividingBy: 24.0)))
        }

        func compTime(_ angle: Double, _ frac: Double, _ morning: Bool) -> Double {
            let (decl, eqt) = sunPos(jd + frac)
            let noon = 12.0 + tz - city.lng / 15.0 - eqt
            let cosVal = (-sin(angle * .pi / 180.0) - sin(decl) * sin(city.lat * .pi / 180.0)) / (cos(decl) * cos(city.lat * .pi / 180.0))
            let t = acos(min(max(cosVal, -1.0), 1.0)) * 180.0 / .pi / 15.0
            return noon + (morning ? -t : t)
        }

        let fajr = compTime(method.fajr, 5.0 / 24.0, true)
        let sunrise = compTime(0.833, 6.0 / 24.0, true)
        let (_, eqtNoon) = sunPos(jd + 0.5)
        let dhuhr = 12.0 + tz - city.lng / 15.0 - eqtNoon + (method.margin / 60.0)
        let (declAsr, _) = sunPos(jd + 15.0 / 24.0)
        let asrAngle = -atan(1.0 / (1.0 + tan(abs(city.lat * .pi / 180.0 - declAsr)))) * 180.0 / .pi
        let asr = compTime(asrAngle, 15.0 / 24.0, false)
        let maghrib = compTime(0.833, 18.0 / 24.0, false) + (method.margin / 60.0)
        let isha = method.ishaMin > 0 ? maghrib + Double(method.ishaMin) / 60.0 : compTime(method.isha, 19.5 / 24.0, false)

        func fmt(_ h: Double) -> String {
            let tot = Int(round(((h + 24.0).truncatingRemainder(dividingBy: 24.0)) * 60.0))
            return String(format: "%02d:%02d", (tot / 60) % 24, tot % 60)
        }
        return ["Fajr": fmt(fajr), "Sunrise": fmt(sunrise), "Dhuhr": fmt(dhuhr), "Asr": fmt(asr), "Maghrib": fmt(maghrib), "Isha": fmt(isha)]
    }

    func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for key in prayerOrder where key != "Sunrise" {
            let isEnabled = (key == "Fajr" && enableFajr) || (key == "Dhuhr" && enableDhuhr) || (key == "Asr" && enableAsr) || (key == "Maghrib" && enableMaghrib) || (key == "Isha" && enableIsha)
            if !isEnabled { continue }
            guard let tStr = timings[key] else { continue }
            let parts = tStr.split(separator: ":").compactMap { Int($0) }
            guard parts.count == 2 else { continue }
            var dc = DateComponents(); dc.hour = parts[0]; dc.minute = parts[1]
            let content = UNMutableNotificationContent()
            content.title = "الله أكبر"
            content.body = "\(tr("حان الآن موعد أذان صلاة", "C'est l'heure de la prière", "Time for prayer", "È l'ora della preghiera")) \(prayerName(key))"
            let fileBase = (key == "Fajr" ? soundFajr : soundNormal) == 1 ? "a1" : ((key == "Fajr" ? soundFajr : soundNormal) == 2 ? "a17" : "a0")
            content.sound = UNNotificationSound(named: UNNotificationSoundName("\(fileBase)_notif.m4a"))
            center.add(UNNotificationRequest(identifier: "athan_\(key)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))

            if enableReminder {
                let totalMin = (parts[0] * 60 + parts[1] - 5 + 1440) % 1440
                var dcRem = DateComponents(); dcRem.hour = totalMin / 60; dcRem.minute = totalMin % 60
                let remContent = UNMutableNotificationContent()
                remContent.title = tr("تنبيه الصلاة", "Rappel de prière", "Prayer Reminder", "Promemoria preghiera")
                remContent.body = "\(tr("تبقى 5 دقائق على صلاة", "5 minutes avant", "5 minutes until", "5 minuti prima di")) \(prayerName(key))"
                remContent.sound = .default
                center.add(UNNotificationRequest(identifier: "rem_\(key)", content: remContent, trigger: UNCalendarNotificationTrigger(dateMatching: dcRem, repeats: true)))
            }
        }
    }

    func playAthan(isFajr: Bool = false) {
        stopAthan()
        let idx = isFajr ? soundFajr : soundNormal
        let customKey = isFajr ? "custom_fajr_file" : "custom_normal_file"
        var audioUrl: URL? = nil
        if idx == 3, let fileName = PrayerEngine.suite.string(forKey: customKey) {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            audioUrl = docs.appendingPathComponent(fileName)
        } else {
            let name = idx == 1 ? "a1" : (idx == 2 ? "a17" : "a0")
            audioUrl = Bundle.main.url(forResource: name, withExtension: "mp3")
        }
        guard let url = audioUrl else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: url); player?.volume = volume; player?.play()
        isPlaying = true
    }

    func stopAthan() { player?.stop(); player = nil; isPlaying = false }

    func hijriDateString() -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .islamicUmmAlQura)
        let locs = ["ar_MA", "fr_FR", "en_US", "it_IT"]
        fmt.locale = Locale(identifier: locs[min(max(appLang, 0), 3)])
        fmt.dateFormat = "EEEE - d MMMM yyyy"
        return fmt.string(from: Date())
    }
}
