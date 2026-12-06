import WidgetKit
import SwiftUI
import CoreText

struct PrayerEntry: TimelineEntry {
    let date: Date
    let city: String
    let prayersLine1: String
    let prayersLine2: String
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), city: "المنصورية", prayersLine1: "الفجر 05:30 • الظهر 12:30 • العصر 15:30", prayersLine2: "المغرب 18:10 • العشاء 19:30")
    }
    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> ()) {
        completion(buildEntry())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> ()) {
        let entry = buildEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
    private func buildEntry() -> PrayerEntry {
        let engine = PrayerEngine.shared
        let defaults = UserDefaults(suiteName: "group.com.exemple.MonAthan") ?? .standard
        let cIdx = defaults.integer(forKey: "city_idx")
        let mIdx = defaults.integer(forKey: "method_idx")
        let dst = defaults.integer(forKey: "dst_mode")
        let city = engine.cities[min(max(cIdx, 0), engine.cities.count - 1)]
        let method = engine.methods[min(max(mIdx, 0), engine.methods.count - 1)]
        let h = engine.computeTimings(date: Date(), city: city, method: method, dstMode: dst)
        let l1 = "الفجر \(h["Fajr"] ?? "--")  •  الظهر \(h["Dhuhr"] ?? "--")  •  العصر \(h["Asr"] ?? "--")"
        let l2 = "المغرب \(h["Maghrib"] ?? "--")  •  العشاء \(h["Isha"] ?? "--")"
        return PrayerEntry(date: Date(), city: city.ar, prayersLine1: l1, prayersLine2: l2)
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
        LinearGradient(colors: [Color(red: 0.0, green: 0.34, blue: 0.6), Color(red: 0.0, green: 0.3, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("\(entry.city) • مواقيت الصلاة")
                .font(wFont(19))
                .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.3))
            Text(entry.prayersLine1)
                .font(wFont(15))
                .foregroundColor(.white)
            Text(entry.prayersLine2)
                .font(wFont(15))
                .foregroundColor(.white)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { bgGradient }
    }
}

@main
struct MonAthanWidget: Widget {
    let kind: String = "MonAthanWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            MonAthanWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("تنبه للأذان")
        .description("عرض مواقيت الصلاة على الشاشة الرئيسية")
        .supportedFamilies([.systemMedium])
    }
}
