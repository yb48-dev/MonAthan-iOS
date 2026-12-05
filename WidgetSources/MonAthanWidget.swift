import WidgetKit
import SwiftUI

struct PrayerEntry: TimelineEntry {
    let date: Date; let header: String; let prayers: String
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: Date(), header: "المنصورية • مواقيت اليوم", prayers: "الفجر 05:30 | الظهر 12:30 | العصر 15:30")
    }
    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> ()) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> ()) {
        let engine = PrayerEngine.shared
        let city = engine.cities[min(max(engine.cityIdx, 0), engine.cities.count - 1)]
        let h = engine.timings
        let line = "الفجر \(h["Fajr"] ?? "--") | الظهر \(h["Dhuhr"] ?? "--") | العصر \(h["Asr"] ?? "--")\nالمغرب \(h["Maghrib"] ?? "--") | العشاء \(h["Isha"] ?? "--")"
        let entry = PrayerEntry(date: Date(), header: "\(city.ar) • مواقيت اليوم", prayers: line)
        completion(Timeline(entries: [entry], policy: .after(Calendar.current.date(byAdding: .minute, value: 30, to: Date())!)))
    }
}

struct MonAthanWidgetEntryView: View {
    var entry: Provider.Entry
    var body: some View {
        VStack(spacing: 6) {
            Text(entry.header).font(.headline).foregroundColor(.yellow)
            Text(entry.prayers).font(.caption.bold()).foregroundColor(.white).multilineTextAlignment(.center)
        }
        .padding().frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Color(red: 0.0, green: 0.34, blue: 0.6), Color(red: 0.0, green: 0.3, blue: 0.25)], startPoint: .top, endPoint: .bottom))
    }
}

@main
struct MonAthanWidget: Widget {
    let kind: String = "MonAthanWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in MonAthanWidgetEntryView(entry: entry) }
            .configurationDisplayName("تنبه للأذان")
            .description("عرض مواقيت الصلاة على الشاشة الرئيسية")
            .supportedFamilies([.systemMedium])
    }
}
