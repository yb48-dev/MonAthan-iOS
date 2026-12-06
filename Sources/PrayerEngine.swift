import Foundation
import SwiftUI
import CoreText
import AVFoundation
import UserNotifications
import WidgetKit

struct CityInfo: Identifiable {
    let id: Int; let countryAr: String; let ar: String; let lat: Double; let lng: Double; let tzId: String
}
struct MethodInfo: Identifiable {
    let id: Int; let ar: String; let fajr: Double; let isha: Double; let ishaMin: Int; let margin: Double
}

class PrayerEngine: ObservableObject {
    static let shared = PrayerEngine()
    var player: AVAudioPlayer?
    private var loadedFontNames: [Int: String] = [:]

    let cities = [
        CityInfo(id: 0, countryAr: "المغرب", ar: "المنصورية", lat: 33.6835, lng: -7.2919, tzId: "Africa/Casablanca"),
        CityInfo(id: 1, countryAr: "المغرب", ar: "الدار البيضاء", lat: 33.5731, lng: -7.5898, tzId: "Africa/Casablanca"),
        CityInfo(id: 2, countryAr: "المغرب", ar: "المحمدية", lat: 33.6861, lng: -7.3830, tzId: "Africa/Casablanca"),
        CityInfo(id: 3, countryAr: "المغرب", ar: "الرباط", lat: 34.0209, lng: -6.8416, tzId: "Africa/Casablanca"),
        CityInfo(id: 4, countryAr: "المغرب", ar: "مراكش", lat: 31.6295, lng: -7.9811, tzId: "Africa/Casablanca"),
        CityInfo(id: 5, countryAr: "المغرب", ar: "فاس", lat: 34.0181, lng: -5.0078, tzId: "Africa/Casablanca"),
        CityInfo(id: 6, countryAr: "المغرب", ar: "طنجة", lat: 35.7595, lng: -5.8340, tzId: "Africa/Casablanca"),
        CityInfo(id: 7, countryAr: "المغرب", ar: "أكادير", lat: 30.4278, lng: -9.5981, tzId: "Africa/Casablanca"),
        CityInfo(id: 8, countryAr: "المغرب", ar: "مكناس", lat: 33.8935, lng: -5.5473, tzId: "Africa/Casablanca"),
        CityInfo(id: 9, countryAr: "المغرب", ar: "وجدة", lat: 34.6814, lng: -1.9086, tzId: "Africa/Casablanca"),
        CityInfo(id: 10, countryAr: "المغرب", ar: "العيون", lat: 27.1253, lng: -13.1625, tzId: "Africa/Casablanca"),
        CityInfo(id: 11, countryAr: "الجزائر", ar: "الجزائر العاصمة", lat: 36.7538, lng: 3.0588, tzId: "Africa/Algiers"),
        CityInfo(id: 12, countryAr: "الجزائر", ar: "وهران", lat: 35.6971, lng: -0.6308, tzId: "Africa/Algiers"),
        CityInfo(id: 13, countryAr: "تونس", ar: "تونس العاصمة", lat: 36.8065, lng: 10.1815, tzId: "Africa/Tunis"),
        CityInfo(id: 14, countryAr: "ليبيا", ar: "طرابلس", lat: 32.8872, lng: 13.1913, tzId: "Africa/Tripoli"),
        CityInfo(id: 15, countryAr: "مصر", ar: "القاهرة", lat: 30.0444, lng: 31.2357, tzId: "Africa/Cairo"),
        CityInfo(id: 16, countryAr: "مصر", ar: "الإسكندرية", lat: 31.2001, lng: 29.9187, tzId: "Africa/Cairo"),
        CityInfo(id: 17, countryAr: "الأردن", ar: "عمّان", lat: 31.9454, lng: 35.9284, tzId: "Asia/Amman"),
        CityInfo(id: 18, countryAr: "فلسطين", ar: "القدس", lat: 31.7683, lng: 35.2137, tzId: "Asia/Jerusalem"),
        CityInfo(id: 19, countryAr: "سوريا", ar: "دمشق", lat: 33.5138, lng: 36.2765, tzId: "Asia/Damascus"),
        CityInfo(id: 20, countryAr: "لبنان", ar: "بيروت", lat: 33.8938, lng: 35.5018, tzId: "Asia/Beirut"),
        CityInfo(id: 21, countryAr: "السعودية", ar: "مكة المكرمة", lat: 21.4225, lng: 39.8262, tzId: "Asia/Riyadh"),
        CityInfo(id: 22, countryAr: "السعودية", ar: "المدينة المنورة", lat: 24.5247, lng: 39.5692, tzId: "Asia/Riyadh"),
        CityInfo(id: 23, countryAr: "السعودية", ar: "الرياض", lat: 24.7136, lng: 46.6753, tzId: "Asia/Riyadh"),
        CityInfo(id: 24, countryAr: "الإمارات", ar: "دبي", lat: 25.2048, lng: 55.2708, tzId: "Asia/Dubai"),
        CityInfo(id: 25, countryAr: "الإمارات", ar: "أبوظبي", lat: 24.4539, lng: 54.3773, tzId: "Asia/Dubai"),
        CityInfo(id: 26, countryAr: "قطر", ar: "الدوحة", lat: 25.2854, lng: 51.5310, tzId: "Asia/Qatar"),
        CityInfo(id: 27, countryAr: "الكويت", ar: "مدينة الكويت", lat: 29.3759, lng: 47.9774, tzId: "Asia/Kuwait"),
        CityInfo(id: 28, countryAr: "فرنسا", ar: "باريس", lat: 48.8566, lng: 2.3522, tzId: "Europe/Paris"),
        CityInfo(id: 29, countryAr: "فرنسا", ar: "ليون", lat: 45.7640, lng: 4.8357, tzId: "Europe/Paris"),
        CityInfo(id: 30, countryAr: "فرنسا", ar: "مرسيليا", lat: 43.2965, lng: 5.3698, tzId: "Europe/Paris"),
        CityInfo(id: 31, countryAr: "إيطاليا", ar: "روما", lat: 41.9028, lng: 12.4964, tzId: "Europe/Rome"),
        CityInfo(id: 32, countryAr: "إيطاليا", ar: "ميلانو", lat: 45.4642, lng: 9.1900, tzId: "Europe/Rome"),
        CityInfo(id: 33, countryAr: "إيطاليا", ar: "تورينو", lat: 45.0703, lng: 7.6869, tzId: "Europe/Rome"),
        CityInfo(id: 34, countryAr: "إيطاليا", ar: "بارما", lat: 44.8015, lng: 10.3279, tzId: "Europe/Rome"),
        CityInfo(id: 35, countryAr: "إيطاليا", ar: "كوليكيو", lat: 44.7533, lng: 10.2144, tzId: "Europe/Rome"),
        CityInfo(id: 36, countryAr: "إسبانيا", ar: "مدريد", lat: 40.4168, lng: -3.7038, tzId: "Europe/Madrid"),
        CityInfo(id: 37, countryAr: "إسبانيا", ar: "برشلونة", lat: 41.3874, lng: 2.1686, tzId: "Europe/Madrid"),
        CityInfo(id: 38, countryAr: "بلجيكا", ar: "بروكسل", lat: 50.8503, lng: 4.3517, tzId: "Europe/Brussels"),
        CityInfo(id: 39, countryAr: "بلجيكا", ar: "أنتويرب", lat: 51.2194, lng: 4.4025, tzId: "Europe/Brussels"),
        CityInfo(id: 40, countryAr: "ألمانيا", ar: "برلين", lat: 52.5200, lng: 13.4050, tzId: "Europe/Berlin"),
        CityInfo(id: 41, countryAr: "ألمانيا", ar: "فرانكفورت", lat: 50.1109, lng: 8.6821, tzId: "Europe/Berlin"),
        CityInfo(id: 42, countryAr: "هولندا", ar: "أمستردام", lat: 52.3676, lng: 4.9041, tzId: "Europe/Amsterdam"),
        CityInfo(id: 43, countryAr: "بريطانيا", ar: "لندن", lat: 51.5072, lng: -0.1276, tzId: "Europe/London")
    ]

    let methods = [
        MethodInfo(id: 0, ar: "وزارة الأوقاف المغرب (19° / 17°)", fajr: 19.0, isha: 17.0, ishaMin: 0, margin: 5.0),
        MethodInfo(id: 1, ar: "رابطة العالم الإسلامي (18° / 17°)", fajr: 18.0, isha: 17.0, ishaMin: 0, margin: 0.0),
        MethodInfo(id: 2, ar: "أم القرى مكة (18.5° / 90m)", fajr: 18.5, isha: 0.0, ishaMin: 90, margin: 0.0),
        MethodInfo(id: 3, ar: "الهيئة المصرية العامة (19.5° / 17.5°)", fajr: 19.5, isha: 17.5, ishaMin: 0, margin: 0.0),
        MethodInfo(id: 4, ar: "أمريكا الشمالية / أوروبا (15° / 15°)", fajr: 15.0, isha: 15.0, ishaMin: 0, margin: 0.0)
    ]

    let fontsList = [
        "الخط الافتراضي (عريض)",
        "خط الرباط (Rabat)",
        "خط أميري (Amiri)",
        "الخط المغربي (Almaghribi)",
        "خط حسيني نستعليق (Hussaini)"
    ]

    let prayerOrder = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    let arabicNames = ["Fajr": "الفجر", "Sunrise": "الشروق", "Dhuhr": "الظهر", "Asr": "العصر", "Maghrib": "المغرب", "Isha": "العشاء"]

    @Published var cityIdx: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "city_idx") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(cityIdx, forKey: "city_idx"); refreshAll() } }
    @Published var methodIdx: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "method_idx") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(methodIdx, forKey: "method_idx"); refreshAll() } }
    @Published var dstMode: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "dst_mode") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(dstMode, forKey: "dst_mode"); refreshAll() } }
    @Published var soundNormal: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "sound_normal") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(soundNormal, forKey: "sound_normal"); refreshAll() } }
    @Published var soundFajr: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "sound_fajr") as? Int ?? 2 { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(soundFajr, forKey: "sound_fajr"); refreshAll() } }
    @Published var themeIdx: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "theme_idx") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(themeIdx, forKey: "theme_idx") } }
    @Published var fontIdx: Int = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "font_idx") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(fontIdx, forKey: "font_idx") } }
    @Published var volume: Float = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "volume") as? Float ?? 0.8 { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(volume, forKey: "volume"); player?.volume = volume } }
    @Published var enableFajr: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "enable_Fajr") as? Bool ?? true { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(enableFajr, forKey: "enable_Fajr"); scheduleNotifications() } }
    @Published var enableDhuhr: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "enable_Dhuhr") as? Bool ?? true { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(enableDhuhr, forKey: "enable_Dhuhr"); scheduleNotifications() } }
    @Published var enableAsr: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "enable_Asr") as? Bool ?? true { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(enableAsr, forKey: "enable_Asr"); scheduleNotifications() } }
    @Published var enableMaghrib: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "enable_Maghrib") as? Bool ?? true { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(enableMaghrib, forKey: "enable_Maghrib"); scheduleNotifications() } }
    @Published var enableIsha: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "enable_Isha") as? Bool ?? true { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(enableIsha, forKey: "enable_Isha"); scheduleNotifications() } }
    @Published var enableReminder: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "enable_reminder") as? Bool ?? true { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(enableReminder, forKey: "enable_reminder"); scheduleNotifications() } }
    @Published var useCustomTextColor: Bool = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).bool(forKey: "use_custom_txt_color") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(useCustomTextColor, forKey: "use_custom_txt_color") } }
    @Published var textColorR: Double = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "txt_r") as? Double ?? 0.05 { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(textColorR, forKey: "txt_r") } }
    @Published var textColorG: Double = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "txt_g") as? Double ?? 0.28 { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(textColorG, forKey: "txt_g") } }
    @Published var textColorB: Double = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).object(forKey: "txt_b") as? Double ?? 0.63 { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(textColorB, forKey: "txt_b") } }
    @Published var customBgData: Data? = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).data(forKey: "custom_bg") { didSet { (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).set(customBgData, forKey: "custom_bg") } }
    @Published var isPlaying = false
    @Published var timings: [String: String] = [:]

    init() {
        registerBundledFonts()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        refreshAll()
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

    var activeCustomColor: Color {
        Color(red: textColorR, green: textColorG, blue: textColorB)
    }

    func setCustomColor(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a) {
            textColorR = Double(r); textColorG = Double(g); textColorB = Double(b)
        }
    }

    func appFont(size: CGFloat, bold: Bool = true) -> Font {
        if let name = loadedFontNames[fontIdx] {
            return .custom(name, size: size)
        }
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
            content.body = "حان الآن موعد أذان صلاة \(arabicNames[key] ?? key)"
            let fileBase = (key == "Fajr" ? soundFajr : soundNormal) == 1 ? "a1" : ((key == "Fajr" ? soundFajr : soundNormal) == 2 ? "a17" : "a0")
            content.sound = UNNotificationSound(named: UNNotificationSoundName("\(fileBase)_notif.m4a"))
            center.add(UNNotificationRequest(identifier: "athan_\(key)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))

            if enableReminder {
                let totalMin = (parts[0] * 60 + parts[1] - 5 + 1440) % 1440
                var dcRem = DateComponents(); dcRem.hour = totalMin / 60; dcRem.minute = totalMin % 60
                let remContent = UNMutableNotificationContent()
                remContent.title = "تنبيه الصلاة"
                remContent.body = "تبقى 5 دقائق على صلاة \(arabicNames[key] ?? key)"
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
        if idx == 3, let fileName = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).string(forKey: customKey) {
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

    func hijriDateArabic() -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .islamicUmmAlQura)
        fmt.locale = Locale(identifier: "ar_MA")
        fmt.dateFormat = "EEEE - d MMMM yyyy"
        return fmt.string(from: Date())
    }
}
