import WidgetKit
import SwiftUI
import CoreText

struct PrayerEntry: TimelineEntry {
    let date: Date
    let city: String
    let nextPrayerName: String
    let nextPrayerDate: Date
    let items: [(name: String, time: String)]
    let nextIndex: Int
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), city: "المنصورية", nextPrayerName: "العصر",
                    nextPrayerDate: Date().addingTimeInterval(3600),
                    items: [("الفجر", "05:30"), ("الظهر", "12:30"), ("العصر", "15:30"), ("المغرب", "18:10"), ("العشاء", "19:30")], nextIndex: 2)
    }
    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> ()) { completion(buildEntry(for: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> ()) {
        var entries: [PrayerEntry] = []
        let now = Date()
        for step in 0..<6 {
            let t = Calendar.current.date(byAdding: .hour, value: step * 3, to: now)!
            entries.append(buildEntry(for: t))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func buildEntry(for refDate: Date) -> PrayerEntry {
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
        return PrayerEntry(date: refDate, city: lang == 0 ? city.ar : city.en,
                           nextPrayerName: labels[nextIdx], nextPrayerDate: nextDate,
                           items: list, nextIndex: nextIdx)
    }
}

struct MonAthanWidgetEntryView: View {
    var entry: Provider.Entry
    var showCity: Bool

    static let widgetFontName: String? = {
        for base in ["font_rabat", "font_amiri"] {
            if let url = Bundle.main.url(forResource: base, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
                if let provider = CGDataProvider(url: url as CFURL), let cgFont = CGFont(provider) {
                    let ctFont = CTFontCreateWithGraphicsFont(cgFont, 18, nil, nil)
                    return CTFontCopyPostScriptName(ctFont) as String
                }
            }
        }
        return nil
    }()

    func wFont(_ size: CGFloat) -> Font {
        if let name = Self.widgetFontName { return .custom(name, size: size) }
        return .system(size: size, weight: .bold)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Text(entry.nextPrayerName).font(wFont(14))
                    Text(entry.nextPrayerDate, style: .timer).font(.system(size: 13, weight: .bold)).monospacedDigit()
                }.foregroundColor(.white)
                Spacer()
                if showCity {
                    Text(entry.city).font(wFont(16)).foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.3))
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, 4)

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

struct MonAthanWidgetWithCity: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MonAthanWidgetCity", provider: Provider()) { entry in MonAthanWidgetEntryView(entry: entry, showCity: true) }
            .configurationDisplayName("مواقيت الصلاة (مع المدينة)").description("عرض المواقيت والوقت المتبقي واسم المدينة يميناً").supportedFamilies([.systemMedium])
    }
}

struct MonAthanWidgetNoCity: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MonAthanWidgetNoCity", provider: Provider()) { entry in MonAthanWidgetEntryView(entry: entry, showCity: false) }
            .configurationDisplayName("مواقيت الصلاة (بدون المدينة)").description("عرض المواقيت والوقت المتبقي فقط").supportedFamilies([.systemMedium])
    }
}

@main
struct MonAthanWidgets: WidgetBundle {
    var body: some Widget {
        MonAthanWidgetWithCity()
        MonAthanWidgetNoCity()
    }
}
