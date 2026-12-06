import SwiftUI
import CoreLocation
import PhotosUI
import UniformTypeIdentifiers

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

    var isDark: Bool { engine.themeIdx == 3 || engine.themeIdx == 4 }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: engine.themeIdx == 3 ? [Color(red: 0.05, green: 0.07, blue: 0.09), Color(red: 0.1, green: 0.14, blue: 0.18)]
                    : (engine.themeIdx == 2 ? [Color(red: 0.7, green: 0.87, blue: 0.86), Color(red: 0.88, green: 0.95, blue: 0.95)]
                    : [Color(red: 0.7, green: 0.9, blue: 0.99), Color(red: 0.88, green: 0.96, blue: 1.0), .white]),
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()

            if engine.themeIdx == 0, let uiImg = UIImage(named: "hassan2.png") {
                Image(uiImage: uiImg)
                    .resizable().scaledToFill().frame(height: 250).clipped().opacity(0.6).ignoresSafeArea()
            } else if engine.themeIdx == 4, let data = engine.customBgData, let uiImg = UIImage(data: data) {
                Image(uiImage: uiImg)
                    .resizable().scaledToFill().ignoresSafeArea()
            }

            VStack(spacing: 12) {
                HStack(spacing: 18) {
                    Spacer()
                    Button { showTools = true } label: {
                        Image(systemName: "safari.fill").font(.title2).foregroundColor(Color(red: 0.01, green: 0.53, blue: 0.82))
                    }
                    Image(systemName: engine.isPlaying ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.title2).foregroundColor(engine.isPlaying ? .orange : Color(red: 0.0, green: 0.41, blue: 0.36))
                        .onTapGesture {
                            if engine.isPlaying { engine.stopAthan() }
                            else { DispatchQueue.main.asyncAfter(deadline: .now() + 5) { engine.playAthan() } }
                        }
                        .onLongPressGesture(minimumDuration: 2.0) { showVolume = true }
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill").font(.title2).foregroundColor(Color(red: 0.27, green: 0.35, blue: 0.39))
                    }
                    Button { engine.stopAthan(); exit(0) } label: {
                        Image(systemName: "power").font(.title2).foregroundColor(Color(red: 0.83, green: 0.18, blue: 0.18))
                    }
                }.padding(.horizontal, 4)

                Text(engine.cities[engine.cityIdx].ar)
                    .font(engine.appFont(size: 32))
                    .foregroundColor(engine.useCustomTextColor ? engine.activeCustomColor : (isDark ? Color(red: 0.31, green: 0.76, blue: 0.97) : Color(red: 0.0, green: 0.34, blue: 0.61)))

                Text(engine.hijriDateArabic())
                    .font(engine.appFont(size: 18))
                    .foregroundColor(engine.useCustomTextColor ? engine.activeCustomColor : (isDark ? Color(red: 0.5, green: 0.8, blue: 0.77) : Color(red: 0.0, green: 0.41, blue: 0.36)))

                Text(nextPrayerText())
                    .font(engine.appFont(size: 20))
                    .multilineTextAlignment(.center)
                    .foregroundColor(engine.useCustomTextColor ? engine.activeCustomColor : (isDark ? Color(red: 0.88, green: 0.95, blue: 0.95) : Color(red: 0.0, green: 0.3, blue: 0.25)))
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(isDark ? Color.black.opacity(0.22) : Color.white.opacity(0.15))
                    .cornerRadius(16)
                    

                VStack(spacing: 10) {
                    ForEach(engine.prayerOrder, id: \.self) { key in
                        Text("\(engine.arabicNames[key] ?? key) : \(engine.timings[key] ?? "--:--")")
                            .font(engine.appFont(size: 23))
                            .foregroundColor(engine.useCustomTextColor ? engine.activeCustomColor : (isDark ? .white : Color(red: 0.1, green: 0.14, blue: 0.49)))
                    }
                }
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(isDark ? Color.black.opacity(0.22) : Color.white.opacity(0.15))
                .cornerRadius(16)
                
            }
            .padding()
        }
        .onReceive(timer) { now = $0 }
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .confirmationDialog("أدوات إضافية", isPresented: $showTools) {
            Button("1. اتجاه القبلة (Boussole Qibla)") { activeTool = 1 }
            Button("2. التقويم الشهري (Calendrier du mois)") { activeTool = 2 }
            Button("3. السبحة الإلكترونية (Compteur Tasbih)") { activeTool = 3 }
        }
        .sheet(isPresented: Binding(get: { activeTool > 0 }, set: { if !$0 { activeTool = 0 } })) {
            if activeTool == 1 { QiblaView(city: engine.cities[engine.cityIdx]) }
            else if activeTool == 2 { MonthlyView(engine: engine) }
            else { TasbihView(count: $tasbih) }
        }
        .sheet(isPresented: $showVolume) {
            VStack(spacing: 20) {
                Text("مستوى صوت الأذان : \(Int(engine.volume * 100))%").font(engine.appFont(size: 20))
                Slider(value: $engine.volume, in: 0...1).padding()
                Button("موافق") { showVolume = false }.buttonStyle(.borderedProminent)
            }.padding().presentationDetents([.height(220)])
        }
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
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var pickingAudioForFajr = false
    @State private var showFileImporter = false

    var countries: [String] {
        var list: [String] = []
        for c in engine.cities where !list.contains(c.countryAr) { list.append(c.countryAr) }
        return list
    }

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: engine.themeIdx == 3 ? [Color(red: 0.05, green: 0.07, blue: 0.09), Color(red: 0.1, green: 0.14, blue: 0.18)]
                        : (engine.themeIdx == 2 ? [Color(red: 0.7, green: 0.87, blue: 0.86), Color(red: 0.88, green: 0.95, blue: 0.95)]
                        : [Color(red: 0.7, green: 0.9, blue: 0.99), Color(red: 0.88, green: 0.96, blue: 1.0), .white]),
                    startPoint: .top, endPoint: .bottom
                ).ignoresSafeArea()

                Form {
                    Section(header: Text("1. اختيار الدولة والمدينة").font(engine.appFont(size: 16))) {
                    Picker("الدولة", selection: $selectedCountry) {
                        ForEach(countries, id: \.self) { Text($0).tag($0) }
                    }
                    .onAppear { selectedCountry = engine.cities[engine.cityIdx].countryAr }
                    .onChange(of: selectedCountry) { newC in
                        if let first = engine.cities.first(where: { $0.countryAr == newC }) { engine.cityIdx = first.id }
                    }
                    Picker("المدينة", selection: $engine.cityIdx) {
                        ForEach(engine.cities.filter { $0.countryAr == selectedCountry }) { Text($0.ar).tag($0.id) }
                    }
                }

                Section(header: Text("2. طريقة الحساب والتوقيت").font(engine.appFont(size: 16))) {
                    Picker("طريقة الحساب", selection: $engine.methodIdx) { ForEach(engine.methods) { Text($0.ar).tag($0.id) } }
                    Picker("التوقيت الصيفي", selection: $engine.dstMode) {
                        Text("تلقائي (حسب المدينة)").tag(0); Text("إضافة ساعة (+1h)").tag(1); Text("إنقاص ساعة (-1h)").tag(2)
                    }
                }

                Section(header: Text("3. أصوات الأذان").font(engine.appFont(size: 16))) {
                    Picker("صوت الصلوات العادية", selection: $engine.soundNormal) {
                        Text("أذان افتراضي (a0)").tag(0); Text("أذان 1 (a1)").tag(1); Text("أذان 17 (a17)").tag(2); Text("ملف مخصص من الهاتف").tag(3)
                    }
                    Button("اختر ملف MP3 من الهاتف (العادي)") { pickingAudioForFajr = false; showFileImporter = true }
                    Picker("صوت أذان الفجر", selection: $engine.soundFajr) {
                        Text("أذان افتراضي (a0)").tag(0); Text("أذان 1 (a1)").tag(1); Text("أذان 17 (a17)").tag(2); Text("ملف مخصص من الهاتف").tag(3)
                    }
                    Button("اختر ملف MP3 من الهاتف (الفجر)") { pickingAudioForFajr = true; showFileImporter = true }
                }

                Section(header: Text("4. تفعيل الأذان لكل صلاة").font(engine.appFont(size: 16))) {
                    Toggle("أذان الفجر", isOn: $engine.enableFajr)
                    Toggle("أذان الظهر", isOn: $engine.enableDhuhr)
                    Toggle("أذان العصر", isOn: $engine.enableAsr)
                    Toggle("أذان المغرب", isOn: $engine.enableMaghrib)
                    Toggle("أذان العشاء", isOn: $engine.enableIsha)
                    Toggle("تذكير قبل الصلاة بـ 5 دقائق", isOn: $engine.enableReminder)
                }

                Section(header: Text("5. الخلفية ونوع الخط").font(engine.appFont(size: 16))) {
                    Picker("المظهر والألوان", selection: $engine.themeIdx) {
                        Text("أزرق سماوي + مسجد الحسن الثاني").tag(0)
                        Text("أزرق سماوي نقي").tag(1)
                        Text("أخضر زمردي").tag(2)
                        Text("ليلي داكن").tag(3)
                        Text("صورة خلفية مخصصة").tag(4)
                    }
                    PhotosPicker("اختر صورة خلفية من الصور", selection: $selectedPhoto, matching: .images)
                        .onChange(of: selectedPhoto) { item in
                            Task {
                                if let data = try? await item?.loadTransferable(type: Data.self) {
                                    engine.customBgData = data; engine.themeIdx = 4
                                }
                            }
                        }
                    Picker("نوع الخط (Police)", selection: $engine.fontIdx) {
                        ForEach(0..<engine.fontsList.count, id: \.self) { idx in Text(engine.fontsList[idx]).tag(idx) }
                    }
                    Toggle("تخصيص لون الخط", isOn: $engine.useCustomTextColor)
                    if engine.useCustomTextColor {
                        ColorPicker("اختر لون الخط", selection: Binding(
                            get: { engine.activeCustomColor },
                            set: { engine.setCustomColor($0) }
                        ), supportsOpacity: false)
                    }
                    Slider(value: $engine.volume, in: 0...1) { Text("الصوت") }
                }
            }
            .font(engine.appFont(size: 16, bold: false))
                }
                .scrollContentBackground(.hidden)
                .listRowBackground(engine.themeIdx == 3 ? Color.black.opacity(0.25) : Color.white.opacity(0.22))
            .preferredColorScheme(engine.themeIdx == 3 ? .dark : .light)
            .navigationTitle("إعدادات الأذان")
            .toolbar { Button("حفظ والعودة") { dismiss() } }
            .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.audio]) { res in
                if case .success(let url) = res, url.startAccessingSecurityScopedResource() {
                    defer { url.stopAccessingSecurityScopedResource() }
                    let destName = pickingAudioForFajr ? "custom_fajr.mp3" : "custom_normal.mp3"
                    let destUrl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(destName)
                    try? FileManager.default.removeItem(at: destUrl)
                    try? FileManager.default.copyItem(at: url, to: destUrl)
                    UserDefaults.standard.set(destName, forKey: pickingAudioForFajr ? "custom_fajr_file" : "custom_normal_file")
                    if pickingAudioForFajr { engine.soundFajr = 3 } else { engine.soundNormal = 3 }
                }
            }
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
