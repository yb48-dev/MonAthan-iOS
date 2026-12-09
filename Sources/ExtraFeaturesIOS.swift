import SwiftUI
import CoreLocation

class OneShotLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let lm = CLLocationManager()
    @Published var location: CLLocation? = nil
    @Published var statusText: String = ""
    override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyHundredMeters
        lm.requestWhenInUseAuthorization()
        lm.requestLocation()
    }
    func refresh() { lm.requestLocation() }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.last
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        statusText = error.localizedDescription
    }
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
                        Text("📍 \(String(format: "%.4f°, %.4f°", loc.coordinate.latitude, loc.coordinate.longitude))")
                            .font(.headline)
                        if let near = nearestCity {
                            Text("\(engine.tr("أقرب مدينة:", "Ville la plus proche :", "Nearest city:", "Città più vicina:")) \(engine.appLang == 0 ? near.ar : near.en)")
                                .font(engine.appFont(size: 18))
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
            }
            .padding()
            .navigationTitle(engine.tr("📍 أين أنا (GPS)", "📍 Où suis-je (GPS)", "📍 Where am I (GPS)", "📍 Dove sono (GPS)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }
    }
}

struct WhiteDaysQadaView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var qadaCount: Int = PrayerEngine.suite.integer(forKey: "ios_qada_days")

    var upcomingWhiteDays: [String] {
        let h = Calendar(identifier: .islamicUmmAlQura)
        var res: [String] = []
        for offset in 0..<32 {
            if let dt = Calendar.current.date(byAdding: .day, value: offset, to: Date()) {
                let d = h.component(.day, from: dt)
                if [13, 14, 15].contains(d) {
                    res.append("🌕 \(d) Hijri — \(dt.formatted(date: .abbreviated, time: .omitted))")
                }
            }
        }
        return Array(res.prefix(3))
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    Text(engine.tr("🌕 الأيام البيض القادمة (13-14-15)", "🌕 Prochains Jours Blancs (13-14-15)", "🌕 Upcoming White Days", "🌕 Prossimi Giorni Bianchi"))
                        .font(engine.appFont(size: 18))
                    ForEach(upcomingWhiteDays, id: \.self) { line in
                        Text(line).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }.padding().background(.ultraThinMaterial).cornerRadius(16)

                VStack(spacing: 12) {
                    Text(engine.tr("📿 أيام القضاء الواجبة عليّ", "📿 Mes obligations de jeûne (Qada)", "📿 My Fasting Obligations (Qada)", "📿 Giorni di digiuno (Qada)"))
                        .font(engine.appFont(size: 18))
                    Text("\(qadaCount) \(engine.tr("يوم", "jour(s)", "day(s)", "giorni"))")
                        .font(.system(size: 38, weight: .bold)).foregroundColor(.teal)
                    HStack(spacing: 24) {
                        Button("➖ 1") { if qadaCount > 0 { qadaCount -= 1; PrayerEngine.suite.set(qadaCount, forKey: "ios_qada_days") } }.buttonStyle(.bordered)
                        Button("➕ 1") { qadaCount += 1; PrayerEngine.suite.set(qadaCount, forKey: "ios_qada_days") }.buttonStyle(.borderedProminent)
                    }
                }.padding().background(.ultraThinMaterial).cornerRadius(16)
                Spacer()
            }
            .padding()
            .navigationTitle(engine.tr("🌕 الأيام البيض والقضاء", "🌕 Jours Blancs & Qada", "🌕 White Days & Qada", "🌕 Giorni Bianchi e Qada"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }
    }
}

struct LocalWeatherView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var tempText = "..."
    @State private var windText = "..."

    var city: CityInfo { engine.cities[min(max(engine.cityIdx, 0), engine.cities.count - 1)] }
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    Text("🌤️ \(engine.appLang == 0 ? city.ar : city.en)").font(engine.appFont(size: 24))
                    Text(tempText).font(.system(size: 46, weight: .bold)).foregroundColor(.teal)
                    Text(windText).font(.headline).foregroundColor(.secondary)
                }.padding(24).frame(maxWidth: .infinity).background(.ultraThinMaterial).cornerRadius(18)
                Spacer()
            }
            .padding()
            .navigationTitle(engine.tr("🌤️ حالة الطقس", "🌤️ Météo locale", "🌤️ Local Weather", "🌤️ Meteo locale"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
            .task {
                let urlStr = "https://" + "https://open-meteo.com" + "/v1/forecast?latitude=\(city.lat)&longitude=\(city.lng)&current_weather=true"
                if let u = URL(string: urlStr), let (d, _) = try? await URLSession.shared.data(from: u),
                   let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                   let cw = obj["current_weather"] as? [String: Any] {
                    let t = cw["temperature"] as? Double ?? 0
                    let w = cw["windspeed"] as? Double ?? 0
                    tempText = String(format: "%.1f °C", t)
                    windText = "💨 \(Int(w)) km/h"
                } else { tempText = "-- °C" }
            }
        }
    }
}
