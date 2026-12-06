import WidgetKit
import SwiftUI
import CoreText
import AppIntents

struct ToggleCityIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "خيارات الويدجت"
    static var description = IntentDescription("إظهار أو إخفاء اسم المدينة")

    @Parameter(title: "إظهار اسم المدينة (Avec ville)", default: true)
    var showCity: Bool
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let city: String
    let showCity: Bool
    let remPrefix: String
    let nextPrayerDate: Date
    let items: [(name: String, time: String)]
    let nextIndex: Int
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), city: "المنصورية", showCity: true, remPrefix: "تبقى",
                    nextPrayerDate: Date().addingTimeInterval(3600),
                    items: [("الفجر", "05:30"), ("الظهر", "12:30"), ("العصر", "15:30"), ("المغرب", "18:10"), ("العشاء", "19:30")], nextIndex: 2)
    }

    func snapshot(for configuration: ToggleCityIntent, in context: Context) async -> PrayerEntry {
        buildEntry(for: Date(), showCity: configuration.showCity)
    }

    func timeline(for configuration: ToggleCityIntent, in context: Context) async -> Timeline<PrayerEntry> {
        var entries: [PrayerEntry] = []
        let now = Date()
        for step in 0..<6 {
            let t = Calendar.current.date(byAdding: .hour, value: step * 3, to: now)!
            entries.append(buildEntry(for: t, showCity: configuration.showCity))
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func buildEntry(for refDate: Date, showCity: Bool) -> PrayerEntry {
        let engine = PrayerEngine.shared
        let defaults = UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard
        let cIdx = defaults.integer(forKey: "city_idx")
        let mIdx = defaults.integer(forKey: "method_idx")
        let dst = defaults.integer(forKey: "dst_mode")
        let lang = defaults.integer(forKey: "app_lang")

        let city = engine.cities[min(max(cIdx, 0), engine.cities.count - 1)]
        let method = engine.methods[min(max(mIdx, 0), engine.methods.count - 1)]
        let h = engine.computeTimings(date: refDate, city: city, method: method, dstMode: dst)

        let keys = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
        let labels = lang == 0 ? ["الفجر", "الظهر", "العصر", "المغرب", "العشاء"] : ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
        var list: [(String, String)] = []
        for i in 0..<keys.count { list.append((labels[i], h[keys[i]] ?? "--:--")) }

        let cal = Calendar.current
        var nextIdx = 0
        var nextDate = cal.date(byAdding: .hour, value: 1, to: refDate)!
        var minDiff = TimeInterval.greatestFiniteMagnitude
        for i in 0..<keys.count {
            guard let tStr = h[keys[i]] else { continue }
            let p = tStr.split(separator: ":").compactMap { Int($0) }
            guard p.count == 2, var target = cal.date(bySettingHour: p[0], minute: p[1], second: 0, of: refDate) else { continue }
            if target <= refDate { target = cal.date(byAdding: .day, value: 1, to: target)! }
            let diff = target.timeIntervalSince(refDate)
            if diff < minDiff { minDiff = diff; nextIdx = i; nextDate = target }
        }
        let remPrefix = ["تبقى", "Reste", "In", "Tra"][min(max(lang, 0), 3)]
        return PrayerEntry(date: refDate, city: lang == 0 ? city.ar : city.en, showCity: showCity,
                           remPrefix: remPrefix, nextPrayerDate: nextDate,
                           items: list, nextIndex: nextIdx)
    }
}

struct MonAthanWidgetEntryView: View {
    var entry: Provider.Entry

    func wFont(_ size: CGFloat) -> Font {
        let idx = (UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard).integer(forKey: "font_idx")
        let files = [1: "font_rabat", 2: "font_amiri", 3: "font_almaghribi", 4: "font_hussaini"]
        if let base = files[idx], let url = Bundle.main.url(forResource: base, withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            if let provider = CGDataProvider(url: url as CFURL), let cgFont = CGFont(provider) {
                let ctFont = CTFontCreateWithGraphicsFont(cgFont, size, nil, nil)
                return .custom(CTFontCopyPostScriptName(ctFont) as String, size: size)
            }
        }
        if let url = Bundle.main.url(forResource: "font_rabat", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            if let provider = CGDataProvider(url: url as CFURL), let cgFont = CGFont(provider) {
                let ctFont = CTFontCreateWithGraphicsFont(cgFont, size, nil, nil)
                return .custom(CTFontCopyPostScriptName(ctFont) as String, size: size)
            }
        }
        return .system(size: size, weight: .bold)
    }

    var body: some View {
        VStack(spacing: 6) {
            // 1ère ligne parfaitement centrée (Ville • تبقى Temps restant)
            HStack(spacing: 6) {
                Spacer()
                if entry.showCity {
                    Text(entry.city)
                        .font(wFont(16))
                        .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.3))
                    Text("•")
                        .foregroundColor(.white.opacity(0.6))
                }
                Text(entry.remPrefix)
                    .font(wFont(14))
                    .foregroundColor(.white)
                Text(entry.nextPrayerDate, style: .timer)
                    .font(.system(size: 13, weight: .bold))
                    .monospacedDigit()
                    .fixedSize()
                    .foregroundColor(.white)
                Spacer()
            }
            .environment(\.layoutDirection, .rightToLeft)

            // Soleil / Croissant aligné au-dessus de la prochaine prière
            HStack(spacing: 4) {
                ForEach((0..<5).reversed(), id: \.self) { idx in
                    VStack(spacing: 2) {
                        if idx == entry.nextIndex {
                            Image(systemName: entry.nextIndex >= 3 ? "moon.stars.fill" : "sun.max.fill")
                                .font(.system(size: 15)).foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.25))
                        } else {
                            Circle().fill(Color.white.opacity(0.28)).frame(width: 5, height: 5).padding(.vertical, 5)
                        }
                    }.frame(maxWidth: .infinity)
                }
            }

            // 5 prières sur une seule ligne
            HStack(spacing: 4) {
                ForEach((0..<entry.items.count).reversed(), id: \.self) { idx in
                    let isNext = (idx == entry.nextIndex)
                    VStack(spacing: 2) {
                        Text(entry.items[idx].name).font(wFont(12)).lineLimit(1).minimumScaleFactor(0.75)
                            .foregroundColor(isNext ? Color(red: 1.0, green: 0.84, blue: 0.3) : .white.opacity(0.9))
                        Text(entry.items[idx].time).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.75)
                            .foregroundColor(isNext ? Color(red: 1.0, green: 0.84, blue: 0.3) : .white)
                    }.padding(.vertical, 4).frame(maxWidth: .infinity).background(isNext ? Color.white.opacity(0.18) : Color.clear).cornerRadius(8)
                }
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 6).frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.0, green: 0.34, blue: 0.6), Color(red: 0.0, green: 0.3, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

@main
struct MonAthanWidget: Widget {
    let kind: String = "MonAthanWidget"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ToggleCityIntent.self, provider: Provider()) { entry in
            MonAthanWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("تنبه للأذان")
        .description("عرض مواقيت الصلاة والوقت المتبقي")
        .supportedFamilies([.systemMedium])
    }
}
