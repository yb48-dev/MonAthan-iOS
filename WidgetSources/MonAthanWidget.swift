import WidgetKit
import SwiftUI
import CoreText
import AppIntents

struct MonAthanWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "خيارات عرض الويدجت"
    static var description = IntentDescription("إظهار أو إخفاء اسم المدينة في الويدجت")

    @Parameter(title: "إظهار اسم المدينة", default: true)
    var showCity: Bool
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let city: String
    let showCity: Bool
    let items: [(name: String, time: String)]
    let nextIndex: Int
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(
            date: Date(),
            city: "المنصورية",
            showCity: true,
            items: [("الفجر", "05:30"), ("الظهر", "12:30"), ("العصر", "15:30"), ("المغرب", "18:10"), ("العشاء", "19:30")],
            nextIndex: 2
        )
    }

    func snapshot(for configuration: MonAthanWidgetIntent, in context: Context) async -> PrayerEntry {
        buildEntry(showCity: configuration.showCity)
    }

    func timeline(for configuration: MonAthanWidgetIntent, in context: Context) async -> Timeline<PrayerEntry> {
        let entry = buildEntry(showCity: configuration.showCity)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }

    private func buildEntry(showCity: Bool) -> PrayerEntry {
        let engine = PrayerEngine.shared
        let defaults = UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard
        let cIdx = defaults.integer(forKey: "city_idx")
        let mIdx = defaults.integer(forKey: "method_idx")
        let dst = defaults.integer(forKey: "dst_mode")
        let city = engine.cities[min(max(cIdx, 0), engine.cities.count - 1)]
        let method = engine.methods[min(max(mIdx, 0), engine.methods.count - 1)]
        let now = Date()
        let h = engine.computeTimings(date: now, city: city, method: method, dstMode: dst)

        let keys = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
        let labels = ["الفجر", "الظهر", "العصر", "المغرب", "العشاء"]
        var list: [(String, String)] = []
        for i in 0..<keys.count {
            list.append((labels[i], h[keys[i]] ?? "--:--"))
        }

        let cal = Calendar.current
        var nextIdx = 0
        var minDiff = TimeInterval.greatestFiniteMagnitude
        for i in 0..<keys.count {
            guard let tStr = h[keys[i]] else { continue }
            let p = tStr.split(separator: ":").compactMap { Int($0) }
            guard p.count == 2, var target = cal.date(bySettingHour: p[0], minute: p[1], second: 0, of: now) else { continue }
            if target <= now { target = cal.date(byAdding: .day, value: 1, to: target)! }
            let diff = target.timeIntervalSince(now)
            if diff < minDiff {
                minDiff = diff
                nextIdx = i
            }
        }
        return PrayerEntry(date: now, city: city.ar, showCity: showCity, items: list, nextIndex: nextIdx)
    }
}

struct MonAthanWidgetEntryView: View {
    var entry: Provider.Entry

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
        if let name = Self.widgetFontName {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: .bold)
    }

    var bgGradient: LinearGradient {
        LinearGradient(
            colors: [Color(red: 0.0, green: 0.34, blue: 0.6), Color(red: 0.0, green: 0.3, blue: 0.25)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        VStack(spacing: entry.showCity ? 6 : 10) {
            if entry.showCity {
                Text("\(entry.city) • مواقيت الصلاة")
                    .font(wFont(17))
                    .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.3))
            }

            HStack(spacing: 4) {
                ForEach((0..<5).reversed(), id: \.self) { idx in
                    VStack(spacing: 2) {
                        if idx == entry.nextIndex {
                            Image(systemName: entry.nextIndex >= 3 ? "moon.stars.fill" : "sun.max.fill")
                                .font(.system(size: 16))
                                .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.25))
                                .shadow(color: .orange.opacity(0.8), radius: 4)
                        } else {
                            Circle()
                                .fill(Color.white.opacity(0.28))
                                .frame(width: 5, height: 5)
                                .padding(.vertical, 5)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 2)

            HStack(spacing: 4) {
                ForEach((0..<entry.items.count).reversed(), id: \.self) { idx in
                    let isNext = (idx == entry.nextIndex)
                    VStack(spacing: 2) {
                        Text(entry.items[idx].name)
                            .font(wFont(12))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundColor(isNext ? Color(red: 1.0, green: 0.84, blue: 0.3) : .white.opacity(0.9))
                        Text(entry.items[idx].time)
                            .font(.system(size: 12, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundColor(isNext ? Color(red: 1.0, green: 0.84, blue: 0.3) : .white)
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity)
                    .background(isNext ? Color.white.opacity(0.18) : Color.clear)
                    .cornerRadius(8)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { bgGradient }
    }
}

@main
struct MonAthanWidget: Widget {
    let kind: String = "MonAthanWidget"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: MonAthanWidgetIntent.self, provider: Provider()) { entry in
            MonAthanWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("تنبه للأذان")
        .description("عرض مواقيت الصلاة على الشاشة الرئيسية")
        .supportedFamilies([.systemMedium])
    }
}
