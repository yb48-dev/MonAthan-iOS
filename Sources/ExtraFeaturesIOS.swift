import SwiftUI
import CoreLocation

class OneShotLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let lm = CLLocationManager()
    @Published var location: CLLocation? = nil
    override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyHundredMeters
        lm.requestWhenInUseAuthorization()
        lm.requestLocation()
    }
    func refresh() { lm.requestLocation() }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { location = locations.last }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

struct WhereAmIGpsView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @StateObject private var gps = OneShotLocationManager()
    @State private var appliedMsg = ""

    var nearestCity: CityInfo? {
        guard let loc = gps.location else { return nil }
        return engine.cities.min(by: {
            loc.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lng)) <
            loc.distance(from: CLLocation(latitude: $1.lat, longitude: $1.lng))
        })
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                if let loc = gps.location {
                    VStack(spacing: 8) {
                        Text("📍 \(String(format: "%.4f°, %.4f°", loc.coordinate.latitude, loc.coordinate.longitude))").font(.headline)
                        if let near = nearestCity {
                            Text("\(engine.tr("أقرب مدينة:", "Ville la plus proche :", "Nearest city:", "Città più vicina:")) \(engine.appLang == 0 ? near.ar : near.en)").font(engine.appFont(size: 18))
                            Button("✅ \(engine.tr("اعتماد هذه المدينة", "Appliquer cette ville", "Apply this city", "Applica città"))") {
                                engine.cityIdx = near.id
                                appliedMsg = engine.tr("تم تحديث المدينة بنجاح", "Ville mise à jour !", "City updated!", "Città aggiornata!")
                            }.buttonStyle(.borderedProminent)
                        }
                    }.padding().background(.ultraThinMaterial).cornerRadius(16)
                } else {
                    ProgressView(engine.tr("جاري تحديد موقعك...", "Détection GPS en cours...", "Detecting GPS...", "Rilevamento GPS..."))
                }
                if !appliedMsg.isEmpty { Text(appliedMsg).foregroundColor(.green).bold() }
                Button("🔄 \(engine.tr("تحديث الموقع", "Actualiser GPS", "Refresh GPS", "Aggiorna GPS"))") { gps.refresh() }.buttonStyle(.bordered)
                Spacer()
            }.padding()
            .navigationTitle(engine.tr("📍 أين أنا (GPS)", "📍 Où suis-je (GPS)", "📍 Where am I (GPS)", "📍 Dove sono (GPS)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }.presentationDetents([.height(330)])
    }
}

struct NearbyMosquesView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @StateObject private var gps = OneShotLocationManager()

    var body: some View {
        let c = engine.cities[min(max(engine.cityIdx, 0), engine.cities.count - 1)]
        let lat = gps.location?.coordinate.latitude ?? c.lat
        let lng = gps.location?.coordinate.longitude ?? c.lng
        NavigationView {
            VStack(spacing: 14) {
                Text("🕌 \(engine.appLang == 0 ? c.ar : c.en)")
                    .font(engine.appFont(size: 20))
                Text(String(format: "📍 %.4f°, %.4f°", lat, lng))
                    .font(.caption).foregroundColor(.secondary)

                Button("🗺️ \(engine.tr("فتح في خرائط Apple", "Ouvrir dans Apple Plans", "Open in Apple Maps", "Apri in Apple Mappe"))") {
                    let s = "https://" + "https://apple.com" + "/?q=Mosque&sll=\(lat),\(lng)"
                    if let u = URL(string: s) { UIApplication.shared.open(u) }
                }
                .font(engine.appFont(size: 16)).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 12).background(Color.teal).cornerRadius(12)

                Button("📍 \(engine.tr("فتح في خرائط Google", "Ouvrir dans Google Maps", "Open in Google Maps", "Apri in Google Maps"))") {
                    let s = "https://" + "https://google.com" + "/maps/search/Mosque/@\(lat),\(lng),15z"
                    if let u = URL(string: s) { UIApplication.shared.open(u) }
                }
                .font(engine.appFont(size: 15)).padding(.vertical, 10).frame(maxWidth: .infinity)
                .background(.ultraThinMaterial).cornerRadius(12)
                Spacer()
            }
            .padding()
            .navigationTitle(engine.tr("🕌 أقرب المساجد", "🕌 Mosquées proches", "🕌 Nearby Mosques", "🕌 Moschee vicine"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }.presentationDetents([.height(320)])
    }
}

struct WhiteDaysQadaView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var fastDays: Int = PrayerEngine.suite.integer(forKey: "ios_qada_days")
    @State private var qadaFajr: Int = PrayerEngine.suite.integer(forKey: "ios_qada_Fajr")
    @State private var qadaDhuhr: Int = PrayerEngine.suite.integer(forKey: "ios_qada_Dhuhr")
    @State private var qadaAsr: Int = PrayerEngine.suite.integer(forKey: "ios_qada_Asr")
    @State private var qadaMaghrib: Int = PrayerEngine.suite.integer(forKey: "ios_qada_Maghrib")
    @State private var qadaIsha: Int = PrayerEngine.suite.integer(forKey: "ios_qada_Isha")

    var upcomingWhiteDays: [String] {
        let h = Calendar(identifier: .islamicUmmAlQura)
        var res: [String] = []
        for offset in 0..<32 {
            if let dt = Calendar.current.date(byAdding: .day, value: offset, to: Date()) {
                let d = h.component(.day, from: dt)
                if [13, 14, 15].contains(d) { res.append("🌕 \(d) Hijri — \(dt.formatted(date: .abbreviated, time: .omitted))") }
            }
        }
        return Array(res.prefix(3))
    }

    @ViewBuilder
    func counterRow(_ label: String, value: Binding<Int>, key: String) -> some View {
        HStack {
            Text(label).font(engine.appFont(size: 16))
            Spacer()
            Button("➖") { if value.wrappedValue > 0 { value.wrappedValue -= 1; PrayerEngine.suite.set(value.wrappedValue, forKey: key) } }
                .buttonStyle(.bordered)
            Text("\(value.wrappedValue)").font(.headline.bold()).frame(minWidth: 34)
            Button("➕") { value.wrappedValue += 1; PrayerEngine.suite.set(value.wrappedValue, forKey: key) }
                .buttonStyle(.borderedProminent)
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    VStack(spacing: 6) {
                        Text(engine.tr("🌕 الأيام البيض القادمة", "🌕 Prochains Jours Blancs", "🌕 Upcoming White Days", "🌕 Giorni Bianchi")).font(engine.appFont(size: 17))
                        ForEach(upcomingWhiteDays, id: \.self) { line in Text(line).font(.caption).frame(maxWidth: .infinity, alignment: .leading) }
                    }.padding(10).background(.ultraThinMaterial).cornerRadius(12)

                    VStack(spacing: 10) {
                        Text(engine.tr("📿 قضاء الصيام والصلوات الخمس", "📿 Jeûne & 5 Prières à rattraper", "📿 Fasting & 5 Prayers Qada", "📿 Digiuno e 5 Preghiere")).font(engine.appFont(size: 17))
                        counterRow(engine.tr("🌙 أيام الصيام", "🌙 Jeûne (jours)", "🌙 Fasting days", "🌙 Digiuno"), value: $fastDays, key: "ios_qada_days")
                        counterRow(engine.prayerName("Fajr"), value: $qadaFajr, key: "ios_qada_Fajr")
                        counterRow(engine.prayerName("Dhuhr"), value: $qadaDhuhr, key: "ios_qada_Dhuhr")
                        counterRow(engine.prayerName("Asr"), value: $qadaAsr, key: "ios_qada_Asr")
                        counterRow(engine.prayerName("Maghrib"), value: $qadaMaghrib, key: "ios_qada_Maghrib")
                        counterRow(engine.prayerName("Isha"), value: $qadaIsha, key: "ios_qada_Isha")
                    }.padding(12).background(.ultraThinMaterial).cornerRadius(14)
                }.padding()
            }
            .navigationTitle(engine.tr("🌕 الأيام البيض والقضاء", "🌕 Jours Blancs & Qada", "🌕 White Days & Qada", "🌕 Giorni Bianchi e Qada"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }.presentationDetents([.medium, .large])
    }
}

class WeatherService: ObservableObject {
    static let shared = WeatherService()
    @Published var icon = "☀️"
    @Published var desc = "Clear"
    @Published var tempC: Double = 14.0
    @Published var isFahrenheit = false
    @Published var hourly: [(String, String, Double)] = []
    @Published var daily: [(String, String, Double, Double)] = []

    func formatTemp(_ c: Double) -> String {
        let v = isFahrenheit ? (c * 9.0 / 5.0 + 32.0) : c
        let sign = v > 0 ? "+" : ""
        return "\(sign)\(Int(v.rounded()))°\(isFahrenheit ? "F" : "C")"
    }

    func wmoInfo(_ code: Int) -> (String, String) {
        switch code {
        case 0: return ("☀️", "Clear")
        case 1, 2: return ("⛅", "Partly cloudy")
        case 3: return ("☁️", "Cloudy")
        case 45, 48: return ("🌫️", "Fog")
        case 51...67, 80...82: return ("🌧️", "Rain")
        case 71...77: return ("❄️", "Snow")
        case 95...99: return ("⛈️", "Storm")
        default: return ("🌤️", "Fair")
        }
    }

    func load(lat: Double, lng: Double) async {
        let p1 = "https://"
        let p2 = "api.open-meteo"
        let p3 = ".com/v1/forecast?latitude=\(lat)&longitude=\(lng)&current_weather=true&hourly=temperature_2m,weathercode&daily=weathercode,temperature_2m_max,temperature_2m_min&timezone=auto"
        guard let u = URL(string: p1 + p2 + p3), let (d, _) = try? await URLSession.shared.data(from: u),
              let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
        await MainActor.run {
            if let cw = obj["current_weather"] as? [String: Any] {
                self.tempC = cw["temperature"] as? Double ?? 14.0
                let info = self.wmoInfo(cw["weathercode"] as? Int ?? 0)
                self.icon = info.0; self.desc = info.1
            }
            if let h = obj["hourly"] as? [String: Any], let times = h["time"] as? [String],
               let temps = h["temperature_2m"] as? [Double], let codes = h["weathercode"] as? [Int] {
                var list: [(String, String, Double)] = []
                for idx in 0..<min(24, times.count) {
                    list.append((String(times[idx].suffix(5)), self.wmoInfo(codes[idx]).0, temps[idx]))
                }
                self.hourly = list
            }
            if let dy = obj["daily"] as? [String: Any], let dates = dy["time"] as? [String],
               let maxs = dy["temperature_2m_max"] as? [Double], let mins = dy["temperature_2m_min"] as? [Double],
               let codes = dy["weathercode"] as? [Int] {
                var dlist: [(String, String, Double, Double)] = []
                let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
                let outDf = DateFormatter(); outDf.dateFormat = "EEE dd/MM"
                for i in 0..<min(7, dates.count) {
                    let lbl = df.date(from: dates[i]).map { outDf.string(from: $0) } ?? String(dates[i].suffix(5))
                    dlist.append((lbl, self.wmoInfo(codes[i]).0, mins[i], maxs[i]))
                }
                self.daily = dlist
            }
        }
    }
}

struct LocalWeatherView: View {
    @ObservedObject var engine: PrayerEngine
    @StateObject private var ws = WeatherService.shared
    @StateObject private var gps = OneShotLocationManager()
    @Environment(\.dismiss) var dismiss
    @State private var showCityPicker = false

    var city: CityInfo { engine.cities[min(max(engine.cityIdx, 0), engine.cities.count - 1)] }

    var body: some View {
        let cityName = engine.appLang == 0 ? city.ar : city.en
        let isDark = engine.themeIdx == 3 || engine.themeIdx == 4
        VStack(spacing: 14) {
            Text(engine.tr("الطقس في \(cityName) الآن", "Le temps à \(cityName) maintenant", "Weather in \(cityName) now", "Meteo a \(cityName) ora"))
                .font(engine.appFont(size: 20))
                .foregroundColor(engine.colorFromHex(engine.hexTitles))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
                .background(engine.boxFillColor(isDark: isDark))
                .cornerRadius(12)

            Text(ws.icon)
                .font(.system(size: 72))

            Text("\(ws.desc)  \(ws.formatTemp(ws.tempC))")
                .font(engine.appFont(size: 23))
                .foregroundColor(.teal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(ws.hourly.enumerated()), id: \.offset) { _, h in
                        VStack(spacing: 4) {
                            Text(h.0).font(.caption2)
                            Text(h.1).font(.title3)
                            Text(ws.formatTemp(h.2)).font(.caption.bold())
                        }
                        .padding(8)
                        .background(engine.boxFillColor(isDark: isDark))
                        .cornerRadius(10)
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(ws.daily.enumerated()), id: \.offset) { _, d in
                        VStack(spacing: 5) {
                            Text(d.0).font(.caption2.bold())
                            Text(d.1).font(.title3)
                            Text(ws.formatTemp(d.3)).font(.caption.bold()).foregroundColor(.orange)
                            Text(ws.formatTemp(d.2)).font(.caption2).foregroundColor(.secondary)
                        }
                        .frame(width: 64)
                        .padding(.vertical, 10)
                        .background(engine.boxFillColor(isDark: isDark))
                        .cornerRadius(12)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(ws.isFahrenheit ? "°F → °C" : "°C → °F") { ws.isFahrenheit.toggle() }
                    .font(engine.appFont(size: 14)).padding(.vertical, 10).frame(maxWidth: .infinity)
                    .background(engine.boxFillColor(isDark: isDark)).cornerRadius(10)

                Button("📍 GPS") {
                    gps.refresh()
                    if let loc = gps.location, let near = engine.cities.min(by: {
                        loc.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lng)) <
                        loc.distance(from: CLLocation(latitude: $1.lat, longitude: $1.lng))
                    }) {
                        engine.cityIdx = near.id
                        Task { await ws.load(lat: near.lat, lng: near.lng) }
                    }
                }
                .font(engine.appFont(size: 14)).padding(.vertical, 10).frame(maxWidth: .infinity)
                .background(engine.boxFillColor(isDark: isDark)).cornerRadius(10)

                Button("🌍 \(engine.tr("البلد والمدينة", "Pays et Ville", "Country & City", "Paese e Città"))") { showCityPicker.toggle() }
                    .font(engine.appFont(size: 14)).padding(.vertical, 10).frame(maxWidth: .infinity)
                    .background(engine.boxFillColor(isDark: isDark)).cornerRadius(10)
            }

            if showCityPicker {
                Picker("", selection: $engine.cityIdx) {
                    ForEach(engine.cities) { c in
                        Text("\(engine.flagForCountry(c.countryEn))  \(engine.appLang == 0 ? c.ar : c.en)").tag(c.id)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity)
                .padding(8)
                .background(engine.boxFillColor(isDark: isDark))
                .cornerRadius(10)
                .onChange(of: engine.cityIdx) { _ in Task { await ws.load(lat: city.lat, lng: city.lng) } }
            }

            Spacer()
            Button(engine.tr("إغلاق", "Fermer", "Close", "Chiudi")) { dismiss() }
                .font(engine.appFont(size: 17)).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 12).background(Color.teal).cornerRadius(12)
        }
        .padding()
        .task { await ws.load(lat: city.lat, lng: city.lng) }
    }
}
