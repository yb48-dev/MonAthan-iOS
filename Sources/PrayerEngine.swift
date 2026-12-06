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
        CityInfo(id: 11, countryAr: "الجزائر", countryEn: "Algérie / Algeria", ar: "الجزائر العاصمة", en: "Alger / Algiers", lat: 36.7538, lng: 3.0588, tzId: "Africa/Algiers"),
        CityInfo(id: 12, countryAr: "الجزائر", countryEn: "Algérie / Algeria", ar: "وهران", en: "Oran", lat: 35.6971, lng: -0.6308, tzId: "Africa/Algiers"),
        CityInfo(id: 13, countryAr: "تونس", countryEn: "Tunisie / Tunisia", ar: "تونس العاصمة", en: "Tunis", lat: 36.8065, lng: 10.1815, tzId: "Africa/Tunis"),
        CityInfo(id: 14, countryAr: "ليبيا", countryEn: "Libye / Libya", ar: "طرابلس", en: "Tripoli", lat: 32.8872, lng: 13.1913, tzId: "Africa/Tripoli"),
        CityInfo(id: 15, countryAr: "مصر", countryEn: "Égypte / Egypt", ar: "القاهرة", en: "Le Caire / Cairo", lat: 30.0444, lng: 31.2357, tzId: "Africa/Cairo"),
        CityInfo(id: 16, countryAr: "مصر", countryEn: "Égypte / Egypt", ar: "الإسكندرية", en: "Alexandrie", lat: 31.2001, lng: 29.9187, tzId: "Africa/Cairo"),
        CityInfo(id: 17, countryAr: "الأردن", countryEn: "Jordanie / Jordan", ar: "عمّان", en: "Amman", lat: 31.9454, lng: 35.9284, tzId: "Asia/Amman"),
        CityInfo(id: 18, countryAr: "فلسطين", countryEn: "Palestine", ar: "القدس", en: "Al-Quds / Jerusalem", lat: 31.7683, lng: 35.2137, tzId: "Asia/Jerusalem"),
        CityInfo(id: 19, countryAr: "سوريا", countryEn: "Syrie / Syria", ar: "دمشق", en: "Damas / Damascus", lat: 33.5138, lng: 36.2765, tzId: "Asia/Damascus"),
        CityInfo(id: 20, countryAr: "لبنان", countryEn: "Liban / Lebanon", ar: "بيروت", en: "Beyrouth / Beirut", lat: 33.8938, lng: 35.5018, tzId: "Asia/Beirut"),
        CityInfo(id: 21, countryAr: "السعودية", countryEn: "Arabie Saoudite / KSA", ar: "مكة المكرمة", en: "La Mecque / Makkah", lat: 21.4225, lng: 39.8262, tzId: "Asia/Riyadh"),
        CityInfo(id: 22, countryAr: "السعودية", countryEn: "Arabie Saoudite / KSA", ar: "المدينة المنورة", en: "Médine / Madinah", lat: 24.5247, lng: 39.5692, tzId: "Asia/Riyadh"),
        CityInfo(id: 23, countryAr: "السعودية", countryEn: "Arabie Saoudite / KSA", ar: "الرياض", en: "Riyad / Riyadh", lat: 24.7136, lng: 46.6753, tzId: "Asia/Riyadh"),
        CityInfo(id: 24, countryAr: "الإمارات", countryEn: "Émirats / UAE", ar: "دبي", en: "Dubaï / Dubai", lat: 25.2048, lng: 55.2708, tzId: "Asia/Dubai"),
        CityInfo(id: 25, countryAr: "الإمارات", countryEn: "Émirats / UAE", ar: "أبوظبي", en: "Abou Dabi / Abu Dhabi", lat: 24.4539, lng: 54.3773, tzId: "Asia/Dubai"),
        CityInfo(id: 26, countryAr: "قطر", countryEn: "Qatar", ar: "الدوحة", en: "Doha", lat: 25.2854, lng: 51.5310, tzId: "Asia/Qatar"),
        CityInfo(id: 27, countryAr: "الكويت", countryEn: "Koweït / Kuwait", ar: "مدينة الكويت", en: "Koweït / Kuwait", lat: 29.3759, lng: 47.9774, tzId: "Asia/Kuwait"),
        CityInfo(id: 28, countryAr: "فرنسا", countryEn: "France", ar: "باريس", en: "Paris", lat: 48.8566, lng: 2.3522, tzId: "Europe/Paris"),
        CityInfo(id: 29, countryAr: "فرنسا", countryEn: "France", ar: "ليون", en: "Lyon", lat: 45.7640, lng: 4.8357, tzId: "Europe/Paris"),
        CityInfo(id: 30, countryAr: "فرنسا", countryEn: "France", ar: "مرسيليا", en: "Marseille", lat: 43.2965, lng: 5.3698, tzId: "Europe/Paris"),
        CityInfo(id: 31, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "روما", en: "Roma / Rome", lat: 41.9028, lng: 12.4964, tzId: "Europe/Rome"),
        CityInfo(id: 32, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "ميلانو", en: "Milano / Milan", lat: 45.4642, lng: 9.1900, tzId: "Europe/Rome"),
        CityInfo(id: 33, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "تورينو", en: "Torino / Turin", lat: 45.0703, lng: 7.6869, tzId: "Europe/Rome"),
        CityInfo(id: 34, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "بارما", en: "Parma", lat: 44.8015, lng: 10.3279, tzId: "Europe/Rome"),
        CityInfo(id: 35, countryAr: "إيطاليا", countryEn: "Italie / Italy", ar: "كوليكيو", en: "Collecchio", lat: 44.7533, lng: 10.2144, tzId: "Europe/Rome"),
        CityInfo(id: 36, countryAr: "إسبانيا", countryEn: "Espagne / Spain", ar: "مدريد", en: "Madrid", lat: 40.4168, lng: -3.7038, tzId: "Europe/Madrid"),
        CityInfo(id: 37, countryAr: "إسبانيا", countryEn: "Espagne / Spain", ar: "برشلونة", en: "Barcelone / Barcelona", lat: 41.3874, lng: 2.1686, tzId: "Europe/Madrid"),
        CityInfo(id: 38, countryAr: "بلجيكا", countryEn: "Belgique / Belgium", ar: "بروكسل", en: "Bruxelles / Brussels", lat: 50.8503, lng: 4.3517, tzId: "Europe/Brussels"),
        CityInfo(id: 39, countryAr: "بلجيكا", countryEn: "Belgique / Belgium", ar: "أنتويرب", en: "Anvers / Antwerp", lat: 51.2194, lng: 4.4025, tzId: "Europe/Brussels"),
        CityInfo(id: 40, countryAr: "ألمانيا", countryEn: "Allemagne / Germany", ar: "برلين", en: "Berlin", lat: 52.5200, lng: 13.4050, tzId: "Europe/Berlin"),
        CityInfo(id: 41, countryAr: "ألمانيا", countryEn: "Allemagne / Germany", ar: "فرانكفورت", en: "Francfort / Frankfurt", lat: 50.1109, lng: 8.6821, tzId: "Europe/Berlin"),
        CityInfo(id: 42, countryAr: "هولندا", countryEn: "Pays-Bas / Netherlands", ar: "أمستردام", en: "Amsterdam", lat: 52.3676, lng: 4.9041, tzId: "Europe/Amsterdam"),
        CityInfo(id: 43, countryAr: "بريطانيا", countryEn: "Royaume-Uni / UK", ar: "لندن", en: "Londres / London", lat: 51.5072, lng: -0.1276, tzId: "Europe/London")
    ]

    let methods = [
        MethodInfo(id: 0, ar: "وزارة الأوقاف المغرب (19° / 17°)", en: "Maroc Habous (19° / 17°)", fajr: 19.0, isha: 17.0, ishaMin: 0, margin: 5.0),
        MethodInfo(id: 1, ar: "رابطة العالم الإسلامي (18° / 17°)", en: "Ligue Islamique / MWL (18° / 17°)", fajr: 18.0, isha: 17.0, ishaMin: 0, margin: 0.0),
        MethodInfo(id: 2, ar: "أم القرى مكة (18.5° / 90m)", en: "Umm Al-Qura Makkah (18.5° / 90m)", fajr: 18.5, isha: 0.0, ishaMin: 90, margin: 0.0),
        MethodInfo(id: 3, ar: "الهيئة المصرية العامة (19.5° / 17.5°)", en: "Autorité Égyptienne (19.5° / 17.5°)", fajr: 19.5, isha: 17.5, ishaMin: 0, margin: 0.0),
        MethodInfo(id: 4, ar: "أمريكا الشمالية / أوروبا (15° / 15°)", en: "ISNA / Europe (15° / 15°)", fajr: 15.0, isha: 15.0, ishaMin: 0, margin: 0.0)
    ]

    let fontsList = [
        "الخط الافتراضي (Default)",
        "خط الرباط (Rabat)",
        "خط أميري (Amiri)",
        "الخط المغربي (Almaghribi)",
        "خط حسيني نستعليق (Hussaini)"
    ]

    let prayerOrder = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]

    // 0: العربية, 1: Français, 2: English, 3: Italiano
    @Published var appLang: Int = suite.integer(forKey: "app_lang") { didSet { suite.set(appLang, forKey: "app_lang"); WidgetCenter.shared.reloadAllTimelines() } }
    @Published var cityIdx: Int = suite.integer(forKey: "city_idx") { didSet { suite.set(cityIdx, forKey: "city_idx"); refreshAll() } }
    @Published var methodIdx: Int = suite.integer(forKey: "method_idx") { didSet { suite.set(methodIdx, forKey: "method_idx"); refreshAll() } }
    @Published var dstMode: Int = suite.integer(forKey: "dst_mode") { didSet { suite.set(dstMode, forKey: "dst_mode"); refreshAll() } }
    @Published var soundNormal: Int = suite.integer(forKey: "sound_normal") { didSet { suite.set(soundNormal, forKey: "sound_normal"); refreshAll() } }
    @Published var soundFajr: Int = suite.object(forKey: "sound_fajr") as? Int ?? 2 { didSet { suite.set(soundFajr, forKey: "sound_fajr"); refreshAll() } }
    @Published var themeIdx: Int = suite.integer(forKey: "theme_idx") { didSet { suite.set(themeIdx, forKey: "theme_idx") } }
    @Published var fontIdx: Int = suite.integer(forKey: "font_idx") { didSet { suite.set(fontIdx, forKey: "font_idx") } }
    @Published var volume: Float = suite.object(forKey: "volume") as? Float ?? 0.8 { didSet { suite.set(volume, forKey: "volume"); player?.volume = volume } }
    @Published var widgetShowCity: Bool = suite.object(forKey: "widget_show_city") as? Bool ?? true { didSet { suite.set(widgetShowCity, forKey: "widget_show_city"); WidgetCenter.shared.reloadAllTimelines() } }

    @Published var enableFajr: Bool = suite.object(forKey: "enable_Fajr") as? Bool ?? true { didSet { suite.set(enableFajr, forKey: "enable_Fajr"); scheduleNotifications() } }
    @Published var enableDhuhr: Bool = suite.object(forKey: "enable_Dhuhr") as? Bool ?? true { didSet { suite.set(enableDhuhr, forKey: "enable_Dhuhr"); scheduleNotifications() } }
    @Published var enableAsr: Bool = suite.object(forKey: "enable_Asr") as? Bool ?? true { didSet { suite.set(enableAsr, forKey: "enable_Asr"); scheduleNotifications() } }
    @Published var enableMaghrib: Bool = suite.object(forKey: "enable_Maghrib") as? Bool ?? true { didSet { suite.set(enableMaghrib, forKey: "enable_Maghrib"); scheduleNotifications() } }
    @Published var enableIsha: Bool = suite.object(forKey: "enable_Isha") as? Bool ?? true { didSet { suite.set(enableIsha, forKey: "enable_Isha"); scheduleNotifications() } }
    @Published var enableReminder: Bool = suite.object(forKey: "enable_reminder") as? Bool ?? true { didSet { suite.set(enableReminder, forKey: "enable_reminder"); scheduleNotifications() } }

    @Published var hexCity: String = suite.string(forKey: "hex_city") ?? "#00579C" { didSet { suite.set(hexCity, forKey: "hex_city") } }
    @Published var hexDate: String = suite.string(forKey: "hex_date") ?? "#00695C" { didSet { suite.set(hexDate, forKey: "hex_date") } }
    @Published var hexRem: String = suite.string(forKey: "hex_rem") ?? "#004D40" { didSet { suite.set(hexRem, forKey: "hex_rem") } }
    @Published var hexHours: String = suite.string(forKey: "hex_hours") ?? "#1A237E" { didSet { suite.set(hexHours, forKey: "hex_hours") } }

    @Published var customBgData: Data? = suite.data(forKey: "custom_bg") { didSet { suite.set(customBgData, forKey: "custom_bg") } }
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
