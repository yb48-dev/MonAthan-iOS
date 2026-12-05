import SwiftUI
import CoreLocation

class CompassManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let lm = CLLocationManager()
    @Published var heading: Double = 0
    override init() {
        super.init(); lm.delegate = self; lm.requestWhenInUseAuthorization(); lm.startUpdatingHeading()
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.magneticHeading
    }
}

struct ContentView: View {
    @StateObject var engine = PrayerEngine.shared
    @State var now = Date()
    @State var showSettings = false
    @State var showTools = false
    @State var showVolume = false
    @State var activeTool = 0
    @State var tasbih = UserDefaults.standard.integer(forKey: "tasbih")
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: engine.themeIdx == 3 ? [.black, Color(red: 0.08, green: 0.12, blue: 0.22)]
                    : (engine.themeIdx == 2 ? [Color(red: 0.7, green: 0.95, blue: 0.88), .white]
                    : [Color(red: 0.7, green: 0.9, blue: 0.99), .white]),
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()

            if engine.themeIdx == 0, let uiImg = UIImage(named: "hassan2.png") {
                Image(uiImage: uiImg)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 240)
                    .clipped()
                    .opacity(0.45)
                    .ignoresSafeArea()
            }

            VStack(spacing: 14) {
                HStack(spacing: 16) {
                    Spacer()
                    Button { showTools = true } label: { Image(systemName: "safari.fill").font(.title2).foregroundColor(.blue) }
                    Image(systemName: engine.isPlaying ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.title2).foregroundColor(engine.isPlaying ? .orange : .teal)
                        .onTapGesture {
                            if engine.isPlaying { engine.stopAthan() }
                            else { DispatchQueue.main.asyncAfter(deadline: .now() + 5) { engine.playAthan() } }
                        }
                        .onLongPressGesture(minimumDuration: 2.0) { showVolume = true }
                    Button { showSettings = true } label: { Image(systemName: "gearshape.fill").font(.title2).foregroundColor(.gray) }
                    Button { engine.stopAthan(); exit(0) } label: { Image(systemName: "power").font(.title2).foregroundColor(.red) }
                }.padding(.horizontal)

                Text(engine.cities[engine.cityIdx].ar).font(.largeTitle.bold()).foregroundColor(engine.themeIdx == 3 ? .cyan : Color(red: 0.0, green: 0.34, blue: 0.6))
                Text(engine.hijriDateArabic()).font(.headline).foregroundColor(.teal)

                Text(nextPrayerText()).font(.title3.bold()).multilineTextAlignment(.center).padding()
                    .frame(maxWidth: .infinity).background(.ultraThinMaterial).cornerRadius(16)

                VStack(spacing: 12) {
                    ForEach(engine.prayerOrder, id: \.self) { key in
                        Text("\(engine.arabicNames[key] ?? key) : \(engine.timings[key] ?? "--:--")").font(.title2.bold())
                    }
                }.padding().frame(maxWidth: .infinity, maxHeight: .infinity).background(.ultraThinMaterial).cornerRadius(16)
            }.padding()
        }
        .onReceive(timer) { now = $0 }
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .confirmationDialog("أدوات إضافية", isPresented: $showTools) {
            Button("اتجاه القبلة") { activeTool = 1 }
            Button("التقويم الشهري") { activeTool = 2 }
            Button("السبحة الإلكترونية") { activeTool = 3 }
        }
        .sheet(isPresented: Binding(get: { activeTool > 0 }, set: { if !$0 { activeTool = 0 } })) {
            if activeTool == 1 { QiblaView(city: engine.cities[engine.cityIdx]) }
            else if activeTool == 2 { MonthlyView(engine: engine) }
            else { TasbihView(count: $tasbih) }
        }
        .alert("ضبط الصوت", isPresented: $showVolume) {
            Button("موافق", role: .cancel) {}
        } message: { Text("مستوى الصوت: \(Int(engine.volume * 100))%") }
    }

    func nextPrayerText() -> String {
        let cal = Calendar.current
        var bestName = ""; var bestTime = ""; var minDiff = TimeInterval.greatestFiniteMagnitude
        for key in engine.prayerOrder {
            guard let t = engine.timings[key] else { continue }
            let p = t.split(separator: ":").compactMap { Int($0) }
            guard p.count == 2, var target = cal.date(bySettingHour: p[0], minute: p[1], second: 0, of: now) else { continue }
            if target <= now { target = cal.date(byAdding: .day, value: 1, to: target)! }
            let diff = target.timeIntervalSince(now)
            if diff < minDiff { minDiff = diff; bestName = engine.arabicNames[key] ?? key; bestTime = t }
        }
        let s = Int(minDiff)
        return "توقيت صلاة \(bestName) : \(bestTime)\nتبقى : \(s/3600)h \((s%3600)/60)m \(s%60)s"
    }
}

struct SettingsView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var selectedCountry: String = ""
    var countries: [String] {
        var list: [String] = []
        for c in engine.cities where !list.contains(c.countryAr) { list.append(c.countryAr) }
        return list
    }
    var body: some View {
        NavigationView {
            Form {
                Picker("1. الدولة", selection: $selectedCountry) {
                    ForEach(countries, id: \.self) { Text($0).tag($0) }
                }
                .onAppear { selectedCountry = engine.cities[engine.cityIdx].countryAr }
                .onChange(of: selectedCountry) { newC in
                    if let first = engine.cities.first(where: { $0.countryAr == newC }) { engine.cityIdx = first.id }
                }
                Picker("المدينة", selection: $engine.cityIdx) {
                    ForEach(engine.cities.filter { $0.countryAr == selectedCountry }) { Text($0.ar).tag($0.id) }
                }
                Picker("2. طريقة الحساب", selection: $engine.methodIdx) { ForEach(engine.methods) { Text($0.ar).tag($0.id) } }
                Picker("3. التوقيت الصيفي", selection: $engine.dstMode) {
                    Text("تلقائي (حسب المدينة)").tag(0); Text("إضافة ساعة (+1h)").tag(1); Text("إنقاص ساعة (-1h)").tag(2)
                }
                Picker("4. صوت الأذان العادي", selection: $engine.soundNormal) {
                    Text("a0.mp3").tag(0); Text("a1.mp3").tag(1); Text("a17.mp3").tag(2)
                }
                Picker("صوت أذان الفجر", selection: $engine.soundFajr) {
                    Text("a0.mp3").tag(0); Text("a1.mp3").tag(1); Text("a17.mp3").tag(2)
                }
                Section(header: Text("5. تفعيل الأذان لكل صلاة")) {
                    Toggle("أذان الفجر", isOn: $engine.enableFajr)
                    Toggle("أذان الظهر", isOn: $engine.enableDhuhr)
                    Toggle("أذان العصر", isOn: $engine.enableAsr)
                    Toggle("أذان المغرب", isOn: $engine.enableMaghrib)
                    Toggle("أذان العشاء", isOn: $engine.enableIsha)
                    Toggle("تذكير قبل الصلاة بـ 5 دقائق", isOn: $engine.enableReminder)
                }
                Picker("6. المظهر والألوان", selection: $engine.themeIdx) {
                    Text("المسجد + أزرق سماوي").tag(0)
                    Text("أزرق سماوي نقي").tag(1)
                    Text("أخضر زمردي").tag(2)
                    Text("ليلي داكن").tag(3)
                }
                Slider(value: $engine.volume, in: 0...1) { Text("مستوى الصوت") }
            }
            .navigationTitle("إعدادات الأذان")
            .toolbar { Button("تم") { dismiss() } }
        }
    }
}

struct QiblaView: View {
    let city: CityInfo
    @StateObject var compass = CompassManager()
    var qiblaAngle: Double {
        let lat1 = city.lat * .pi / 180, lon1 = city.lng * .pi / 180
        let lat2 = 21.4225 * .pi / 180, lon2 = 39.8262 * .pi / 180
        let y = sin(lon2 - lon1) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(lon2 - lon1)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }
    var body: some View {
        VStack(spacing: 24) {
            Text("اتجاه القبلة - \(city.ar)").font(.title.bold())
            Image(systemName: "arrow.up.circle.fill").resizable().frame(width: 120, height: 120).foregroundColor(.teal)
                .rotationEffect(.degrees(qiblaAngle - compass.heading))
            Text("زاوية القبلة: \(Int(qiblaAngle))°").font(.title2)
        }.padding()
    }
}

struct MonthlyView: View {
    @ObservedObject var engine: PrayerEngine
    var body: some View {
        List(1...30, id: \.self) { day in
            let d = Calendar.current.date(byAdding: .day, value: day - 1, to: Date())!
            let h = engine.computeTimings(date: d, city: engine.cities[engine.cityIdx], method: engine.methods[engine.methodIdx], dstMode: engine.dstMode)
            Text("يوم \(day): الفجر \(h["Fajr"]!) | الظهر \(h["Dhuhr"]!) | العصر \(h["Asr"]!) | المغرب \(h["Maghrib"]!) | العشاء \(h["Isha"]!)").font(.caption)
        }
    }
}

struct TasbihView: View {
    @Binding var count: Int
    var body: some View {
        VStack(spacing: 24) {
            Text("السبحة الإلكترونية").font(.title.bold())
            Text("\(count)").font(.system(size: 64, weight: .bold)).foregroundColor(.teal)
            Button("سبحان الله (+1)") { count += 1; UserDefaults.standard.set(count, forKey: "tasbih") }.buttonStyle(.borderedProminent).font(.title2)
            Button("تصفير") { count = 0; UserDefaults.standard.set(0, forKey: "tasbih") }.foregroundColor(.red)
        }.padding()
    }
}
