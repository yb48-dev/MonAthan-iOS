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
    @StateObject var weather = WeatherService.shared
    @State var now = Date()
    @State var showSettings = false
    @State var showTools = false
    @State var showVolume = false
    @State var activeTool = 0
    @State var douaaDate = Date()
    @State var tasbih = PrayerEngine.suite.integer(forKey: "tasbih")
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
                Image(uiImage: uiImg).resizable().scaledToFill().frame(height: 250).clipped().opacity(0.6).ignoresSafeArea()
            } else if engine.themeIdx == 4, let data = engine.customBgData, let uiImg = UIImage(data: data) {
                Image(uiImage: uiImg).resizable().scaledToFill().ignoresSafeArea()
            }

            VStack(spacing: 12) {
                HStack(spacing: 18) {
                    Button { showTools = true } label: {
                        Image(systemName: "line.3.horizontal").font(.title2).foregroundColor(Color(red: 0.0, green: 0.41, blue: 0.36))
                    }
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
                }
                .padding(.horizontal, 12)
                .environment(\.layoutDirection, .leftToRight)

                Text("\(engine.appLang == 0 ? engine.cities[engine.cityIdx].ar : engine.cities[engine.cityIdx].en)  \(engine.currentFlag())")
                    .font(engine.appFont(size: 32))
                    .foregroundColor(engine.colorFromHex(engine.hexCity))

                Button { activeTool = 13 } label: {
                    Text("\(weather.icon)  \(weather.desc)  \(weather.formatTemp(weather.tempC))")
                        .font(engine.appFont(size: 16))
                        .foregroundColor(engine.colorFromHex(engine.hexDate))
                        .padding(.horizontal, 14).padding(.vertical, 5)
                        .background(engine.boxFillColor(isDark: isDark))
                        .cornerRadius(12)
                }

                Text(engine.hijriDateString())
                    .font(engine.appFont(size: 18))
                    .foregroundColor(engine.colorFromHex(engine.hexDate))

                Text(nextPrayerText())
                    .font(engine.appFont(size: 20))
                    .multilineTextAlignment(.center)
                    .foregroundColor(engine.colorFromHex(engine.hexRem))
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(engine.boxFillColor(isDark: isDark))
                    .cornerRadius(16)

                VStack(spacing: 10) {
                    ForEach(engine.prayerOrder, id: \.self) { key in
                        Text("\(engine.prayerName(key)) : \(engine.timings[key] ?? "--:--")")
                            .font(engine.appFont(size: 23))
                            .foregroundColor(engine.colorFromHex(engine.hexHours))
                    }
                }
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(engine.boxFillColor(isDark: isDark))
                .cornerRadius(16)
            }
            .padding()
        }
        .environment(\.layoutDirection, engine.appLang == 0 ? .rightToLeft : .leftToRight)
        .task { let c = engine.cities[engine.cityIdx]; await weather.load(lat: c.lat, lng: c.lng) }
        .onChange(of: engine.cityIdx) { _ in Task { let c = engine.cities[engine.cityIdx]; await weather.load(lat: c.lat, lng: c.lng) } }
        .onReceive(timer) { now = $0 }
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .overlay {
            if showTools {
                ZStack {
                    Color.black.opacity(0.35).ignoresSafeArea().onTapGesture { showTools = false }
                    VStack(spacing: 10) {
                        HStack {
                            Text(engine.tr("القائمة الرئيسية", "Menu principal", "Main Menu", "Menu principale"))
                                .font(engine.appFont(size: 20))
                                .foregroundColor(engine.colorFromHex(engine.hexTitles))
                            Spacer()
                            Button("✕") { showTools = false }.font(.title3.bold())
                        }.padding(.bottom, 4)

                        ScrollView {
                            VStack(spacing: 8) {
                                menuRow("📖", engine.tr("القرآن الكريم (114 سورة)", "Le Saint Coran (114 sourates)", "The Holy Quran (114 Surahs)", "Il Sacro Corano")) { activeTool = 4 }
                                menuRow("📿", engine.tr("أذكار الصباح والمساء", "Adhkar Matin & Soir", "Morning & Evening Adhkar", "Adhkar Mattina e Sera")) { activeTool = 5 }
                                menuRow("🤲", engine.tr("أدعية مختارة (4 يومياً)", "Invocations / Douaa", "Supplications / Douaa", "Suppliche / Douaa")) { douaaDate = Date(); activeTool = 6 }
                                menuRow("🕌", engine.tr("أحاديث نبوية حسب المناسبة", "Ahadith selon l'événement", "Ahadith by Occasion", "Ahadith per occasione")) { activeTool = 7 }
                                menuRow("📿", engine.tr("السبحة الإلكترونية", "Compteur Tasbih", "Tasbih Counter", "Contatore Tasbih")) { activeTool = 3 }
                                menuRow("✨", engine.tr("أسماء الله الحسنى (99)", "Les 99 Noms d'Allah", "99 Names of Allah", "I 99 Nomi di Allah")) { activeTool = 8 }
                                menuRow("🧭", engine.tr("اتجاه القبلة", "Boussole Qibla", "Qibla Compass", "Bussola Qibla")) { activeTool = 1 }
                                menuRow("🕌", engine.tr("أقرب المساجد", "Mosquées proches", "Nearby Mosques", "Moschee vicine")) {
                                    showTools = false
                                    if let u = URL(string: "http://" + "https://apple.com" + "/?q=Mosque") { UIApplication.shared.open(u) }
                                }
                                menuRow("📍", engine.tr("أين أنا (GPS)", "Où suis-je (GPS)", "Where am I (GPS)", "Dove sono (GPS)")) { activeTool = 11 }
                                menuRow("📅", engine.tr("التقويم الشهري", "Calendrier mensuel", "Monthly Timetable", "Calendario mensile")) { activeTool = 2 }
                                menuRow("🗓️", engine.tr("التقويم الهجري والميلادي", "Calendrier Hégirien & Grégorien", "Hijri & Gregorian Calendar", "Calendario Egira")) { activeTool = 9 }
                                menuRow("🌕", engine.tr("الأيام البيض والقضاء", "Jours Blancs & Qada", "White Days & Qada", "Giorni Bianchi e Qada")) { activeTool = 12 }
                                menuRow("🌤️", engine.tr("حالة الطقس", "Météo locale", "Local Weather", "Meteo locale")) { activeTool = 13 }
                                menuRow("📜", engine.tr("حكم وأمثال مغربية", "Proverbes marocains", "Moroccan Proverbs", "Proverbi marocchini")) { activeTool = 10 }
                            }
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: 360, maxHeight: 540)
                    .background(engine.boxFillColor(isDark: isDark))
                    .background(.ultraThinMaterial)
                    .cornerRadius(22)
                    .padding()
                }
            }
        }
        .sheet(isPresented: Binding(get: { activeTool > 0 }, set: { if !$0 { activeTool = 0 } })) {
            toolSheetView()
        }
        .sheet(isPresented: $showVolume) {
            VStack(spacing: 20) {
                Text("Volume : \(Int(engine.volume * 100))%").font(engine.appFont(size: 20))
                Slider(value: $engine.volume, in: 0...1).padding()
                Button("OK") { showVolume = false }.buttonStyle(.borderedProminent)
            }.padding().presentationDetents([.height(220)])
        }
    }


    @ViewBuilder
    func toolSheetView() -> some View {
        switch activeTool {
        case 1: QiblaView(engine: engine)
        case 2: MonthlyView(engine: engine)
        case 3: TasbihView(engine: engine, count: $tasbih)
        case 4: QuranReaderView(engine: engine)
        case 5: AdhkarView(engine: engine) { douaaDate = Date(); activeTool = 6 }
        case 6: DouaaView(engine: engine, targetDate: douaaDate) { activeTool = 5 }
        case 7:
            ExtraListSheetView(engine: engine, title: engine.tr("🕌  أحاديث نبوية", "🕌  Ahadith", "🕌  Ahadith", "🕌  Ahadith"), entries: [
                "« إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى » (متفق عليه)",
                "« خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ » (رواه البخاري)",
                "« مَنْ صَامَ رَمَضَانَ إِيمَانًا وَاحْتِسَابًا غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ » (متفق عليه)",
                "« أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ » (متفق عليه)"
            ])
        case 8:
            ExtraListSheetView(engine: engine, title: engine.tr("✨  أسماء الله الحسنى", "✨  99 Noms d'Allah", "✨  99 Names of Allah", "✨  99 Nomi di Allah"), entries: [
                "الرَّحْمَنُ • الرَّحِيمُ • الْمَلِكُ • الْقُدُّوسُ • السَّلَامُ",
                "الْمُؤْمِنُ • الْمُهَيْمِنُ • الْعَزِيزُ • الْجَبَّارُ • الْمُتَكَبِّرُ",
                "الْخَالِقُ • الْبَارِئُ • الْمُصَوِّرُ • الْغَفَّارُ • الْقَهَّارُ",
                "الْوَهَّابُ • الرَّزَّاقُ • الْفَتَّاحُ • الْعَلِيمُ • السَّمِيعُ • الْبَصِيرُ",
                "اللَّطِيفُ • الْخَبِيرُ • الْحَلِيمُ • الْعَظِيمُ • الْغَفُورُ • الشَّكُورُ",
                "الْحَفِيظُ • الْكَرِيمُ • الرَّقِيبُ • الْمُجِيبُ • الْوَاسِعُ • الْحَكِيمُ • الْوَدُودُ"
            ])
        case 9:
            HijriDualCalendarView(engine: engine) { pickedDate in douaaDate = pickedDate; activeTool = 6 }
        case 11: WhereAmIGpsView(engine: engine)
        case 12: WhiteDaysQadaView(engine: engine)
        case 13: LocalWeatherView(engine: engine)
        default:
            ExtraListSheetView(engine: engine, title: engine.tr("📜  حكم وأمثال مغربية", "📜  Proverbes marocains", "📜  Moroccan Proverbs", "📜  Proverbi marocchini"), entries: [
                "اللي بغا العسل يصبر لقريص النحل — Qui veut le miel supporte la piqûre des abeilles.",
                "القناعة كنز لا يفنى — Le contentement est un trésor inépuisable.",
                "يد وحدة ما كتصفقش — Une seule main n'applaudit pas.",
                "اللي زرع الريح يحصد العاصفة — Qui sème le vent récolte la tempête.",
                "الصبر مفتاح الفرج — La patience est la clé de la délivrance."
            ])
        }
    }


    @ViewBuilder
    func menuRow(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button {
            showTools = false
            action()
        } label: {
            HStack(spacing: 12) {
                if engine.appLang == 0 {
                    Spacer()
                    Text(label).font(engine.appFont(size: 16)).foregroundColor(engine.colorFromHex(engine.hexTitles)).multilineTextAlignment(.trailing)
                    Text(icon).font(.title3)
                } else {
                    Text(icon).font(.title3)
                    Text(label).font(engine.appFont(size: 16)).foregroundColor(engine.colorFromHex(engine.hexTitles)).multilineTextAlignment(.leading)
                    Spacer()
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(engine.boxFillColor(isDark: isDark))
            .cornerRadius(12)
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
            if diff < minDiff { minDiff = diff; bestName = engine.prayerName(key); bestTime = t }
        }
        let s = Int(minDiff)
        let prefix = engine.tr("توقيت صلاة", "Prière", "Next prayer", "Prossima preghiera")
        let rem = engine.tr("تبقى", "Reste", "Remaining", "Mancano")
        return "\(prefix) \(bestName) : \(bestTime)\n\(rem) : \(s/3600)h \((s%3600)/60)m \(s%60)s"
    }
}


struct TransparentChoicePopup: View {
    @ObservedObject var engine: PrayerEngine
    let title: String
    let options: [(id: Int, label: String)]
    let selectedId: Int
    let onSelect: (Int) -> Void
    let onClose: () -> Void

    var body: some View {
        let isAr = (engine.appLang == 0)
        let isDark = engine.themeIdx == 3 || engine.themeIdx == 4
        ZStack {
            Color.black.opacity(0.38).ignoresSafeArea().onTapGesture { onClose() }
            VStack(spacing: 10) {
                HStack {
                    if isAr { Spacer() }
                    Text(title)
                        .font(engine.appFont(size: 19))
                        .foregroundColor(engine.colorFromHex(engine.hexTitles))
                    if !isAr { Spacer() }
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(options, id: \.id) { opt in
                            Button {
                                onSelect(opt.id)
                                onClose()
                            } label: {
                                HStack {
                                    if isAr { Spacer() }
                                    Text(opt.label)
                                        .font(engine.appFont(size: 16))
                                        .foregroundColor(opt.id == selectedId ? .teal : .primary)
                                        .multilineTextAlignment(isAr ? .trailing : .leading)
                                    if !isAr { Spacer() }
                                }
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(opt.id == selectedId ? Color.teal.opacity(0.24) : engine.boxFillColor(isDark: isDark))
                                .cornerRadius(10)
                            }
                        }
                    }
                }
                Button(engine.tr("إغلاق", "Fermer", "Close", "Chiudi")) { onClose() }
                    .font(engine.appFont(size: 16)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 10).background(Color.teal).cornerRadius(10)
            }
            .padding(18)
            .frame(maxWidth: 350, maxHeight: 460)
            .background(engine.boxFillColor(isDark: isDark))
            .background(.ultraThinMaterial)
            .cornerRadius(20)
            .padding()
        }
    }
}

struct SettingsView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var pickingAudioForFajr = false
    @State private var showFileImporter = false
    @State private var activePopup: String? = nil

    var isAr: Bool { engine.appLang == 0 }
    var isDark: Bool { engine.themeIdx == 3 || engine.themeIdx == 4 }

    var countryList: [String] {
        var list: [String] = []
        for c in engine.cities {
            let n = isAr ? c.countryAr : c.countryEn
            if !list.contains(n) { list.append(n) }
        }
        return list
    }

    func titleLine(_ text: String) -> some View {
        Text(text)
            .font(engine.appFont(size: 17))
            .foregroundColor(engine.colorFromHex(engine.hexTitles))
            .frame(maxWidth: .infinity, alignment: isAr ? .trailing : .leading)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(engine.boxFillColor(isDark: isDark))
            .cornerRadius(10)
    }

    func valueBox(_ valueText: String, popupKey: String) -> some View {
        Button { activePopup = popupKey } label: {
            HStack {
                if isAr { Text("▼").font(.caption).foregroundColor(.teal); Spacer() }
                Text(valueText)
                    .font(engine.appFont(size: 16))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(isAr ? .trailing : .leading)
                if !isAr { Spacer(); Text("▼").font(.caption).foregroundColor(.teal) }
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(Color.teal.opacity(isDark ? 0.32 : 0.20))
            .cornerRadius(10)
        }
    }

    func moaadineName(_ id: Int) -> String {
        switch id {
        case 0: return engine.tr("أذان مكة (الحرم)", "Athan Makkah", "Athan Makkah", "Athan Makkah")
        case 1: return engine.tr("أذان المدينة النبوية", "Athan Madinah", "Athan Madinah", "Athan Madinah")
        case 2: return engine.tr("أذان الفجر — عبد الباسط", "Athan Fajr (Abdul Basit)", "Athan Fajr (Abdul Basit)", "Athan Fajr")
        default: return engine.tr("ملف صوتي MP3", "Fichier MP3", "Custom MP3", "File MP3")
        }
    }

    func dstLabel(_ d: Int) -> String { d == 0 ? "Auto (0)" : (d > 0 ? "+\(d)h" : "\(d)h") }

    var body: some View {
        let curCity = engine.cities[min(max(engine.cityIdx, 0), engine.cities.count - 1)]
        let curCountry = isAr ? curCity.countryAr : curCity.countryEn
        let curMethod = engine.methods[min(max(engine.methodIdx, 0), engine.methods.count - 1)]

        ZStack {
            LinearGradient(
                colors: engine.themeIdx == 3 ? [Color(red: 0.05, green: 0.07, blue: 0.09), Color(red: 0.1, green: 0.14, blue: 0.18)]
                    : (engine.themeIdx == 2 ? [Color(red: 0.7, green: 0.87, blue: 0.86), Color(red: 0.88, green: 0.95, blue: 0.95)]
                    : [Color(red: 0.7, green: 0.9, blue: 0.99), Color(red: 0.88, green: 0.96, blue: 1.0), .white]),
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()

            VStack(spacing: 8) {
                HStack {
                    if isAr {
                        Button(engine.tr("إغلاق", "Fermer", "Close", "Chiudi")) { dismiss() }.font(engine.appFont(size: 16))
                        Spacer()
                        Text(engine.tr("إعدادات الأذان", "Paramètres", "Settings", "Impostazioni")).font(engine.appFont(size: 20)).foregroundColor(engine.colorFromHex(engine.hexTitles))
                    } else {
                        Text(engine.tr("إعدادات الأذان", "Paramètres", "Settings", "Impostazioni")).font(engine.appFont(size: 20)).foregroundColor(engine.colorFromHex(engine.hexTitles))
                        Spacer()
                        Button(engine.tr("إغلاق", "Fermer", "Close", "Chiudi")) { dismiss() }.font(engine.appFont(size: 16))
                    }
                }.padding(.horizontal).padding(.top, 10)

                ScrollView {
                    VStack(alignment: isAr ? .trailing : .leading, spacing: 10) {
                        titleLine(engine.tr("1. لغة التطبيق", "1. Langue", "1. Language", "1. Lingua"))
                        valueBox(["🇲🇦 العربية", "🇫🇷 Français", "🇬🇧 English", "🇮🇹 Italiano"][min(max(engine.appLang, 0), 3)], popupKey: "lang")

                        titleLine(engine.tr("2. الدولة والمدينة", "2. Pays et Ville", "2. Country & City", "2. Paese e Città"))
                        valueBox("\(engine.flagForCountry(curCountry))  \(curCountry)", popupKey: "country")
                        valueBox(isAr ? curCity.ar : curCity.en, popupKey: "city")

                        titleLine(engine.tr("3. الحساب والتوقيت", "3. Calcul et Heure d'été", "3. Method & DST", "3. Metodo e Ora legale"))
                        valueBox(isAr ? curMethod.ar : curMethod.en, popupKey: "method")
                        valueBox("\(engine.tr("التوقيت الصيفي:", "Heure d'été :", "DST:", "Ora legale:")) \(dstLabel(engine.dstMode))", popupKey: "dst")

                        titleLine(engine.tr("4. أصوات المؤذنين", "4. Choix du Moaadine", "4. Muezzin Sounds", "4. Voci Muezzin"))
                        valueBox("\(engine.tr("العادي:", "Normal :", "Normal:", "Normale:")) \(moaadineName(engine.soundNormal))", popupKey: "sndN")
                        Button(engine.tr("📁 اختيار ملف MP3 (العادي)", "📁 Choisir MP3 (Normal)", "📁 Pick MP3 (Normal)", "📁 Scegli MP3")) { pickingAudioForFajr = false; showFileImporter = true }
                        valueBox("\(engine.tr("الفجر:", "Fajr :", "Fajr:", "Fajr:")) \(moaadineName(engine.soundFajr))", popupKey: "sndF")
                        Button(engine.tr("📁 اختيار ملف MP3 (الفجر)", "📁 Choisir MP3 (Fajr)", "📁 Pick MP3 (Fajr)", "📁 Scegli MP3 Fajr")) { pickingAudioForFajr = true; showFileImporter = true }

                        titleLine(engine.tr("5. تفعيل الأذان لكل صلاة", "5. Activer / Désactiver", "5. Enable / Disable", "5. Attiva / Disattiva"))
                        VStack(spacing: 8) {
                            Toggle(engine.prayerName("Fajr"), isOn: $engine.enableFajr)
                            Toggle(engine.prayerName("Dhuhr"), isOn: $engine.enableDhuhr)
                            Toggle(engine.prayerName("Asr"), isOn: $engine.enableAsr)
                            Toggle(engine.prayerName("Maghrib"), isOn: $engine.enableMaghrib)
                            Toggle(engine.prayerName("Isha"), isOn: $engine.enableIsha)
                            Toggle(engine.tr("تذكير قبل 5 دقائق", "Rappel 5 min", "5 min reminder", "Promemoria 5 min"), isOn: $engine.enableReminder)
                        }.padding(12).background(engine.boxFillColor(isDark: isDark)).cornerRadius(12)

                        titleLine(engine.tr("6. المظهر والخط والألوان", "6. Thème, Police et Couleurs", "6. Theme, Font & Colors", "6. Tema, Carattere e Colori"))
                        valueBox(["Hassan II + Bleu", "Bleu ciel", "Vert", "Sombre", "Photo"][min(max(engine.themeIdx, 0), 4)], popupKey: "theme")
                        PhotosPicker(engine.tr("🖼️ اختيار صورة خلفية", "🖼️ Photo de fond", "🖼️ Background Photo", "🖼️ Foto sfondo"), selection: $selectedPhoto, matching: .images)
                            .onChange(of: selectedPhoto) { item in Task { if let data = try? await item?.loadTransferable(type: Data.self) { engine.customBgData = data; engine.themeIdx = 4 } } }
                        valueBox(engine.fontsList[min(max(engine.fontIdx, 0), engine.fontsList.count - 1)], popupKey: "font")

                        VStack(spacing: 10) {
                            ColorPicker(engine.tr("لون العناوين", "Couleur des titres", "Titles Color", "Colore titoli"), selection: Binding(get: { engine.colorFromHex(engine.hexTitles) }, set: { engine.hexTitles = engine.hexFromColor($0) }), supportsOpacity: false)
                            ColorPicker(engine.tr("لون خلفية الصناديق", "Couleur des boîtes", "Boxes Color", "Colore riquadri"), selection: Binding(get: { engine.colorFromHex(engine.hexBoxBg) }, set: { engine.hexBoxBg = engine.hexFromColor($0) }), supportsOpacity: false)
                            HStack { Text(engine.tr("شفافية الصناديق", "Transparence boîtes", "Opacity", "Trasparenza")); Slider(value: $engine.boxOpacity, in: 0.15...0.90) }
                            ColorPicker(engine.tr("لون اسم المدينة", "Couleur : Ville", "Color: City", "Colore: Città"), selection: Binding(get: { engine.colorFromHex(engine.hexCity) }, set: { engine.hexCity = engine.hexFromColor($0) }), supportsOpacity: false)
                            ColorPicker(engine.tr("لون التاريخ", "Couleur : Date", "Color: Date", "Colore: Data"), selection: Binding(get: { engine.colorFromHex(engine.hexDate) }, set: { engine.hexDate = engine.hexFromColor($0) }), supportsOpacity: false)
                            ColorPicker(engine.tr("لون الوقت المتبقي", "Couleur : Compte à rebours", "Color: Countdown", "Colore: Conto"), selection: Binding(get: { engine.colorFromHex(engine.hexRem) }, set: { engine.hexRem = engine.hexFromColor($0) }), supportsOpacity: false)
                            ColorPicker(engine.tr("لون مواقيت الصلاة", "Couleur : Horaires", "Color: Prayer Times", "Colore: Orari"), selection: Binding(get: { engine.colorFromHex(engine.hexHours) }, set: { engine.hexHours = engine.hexFromColor($0) }), supportsOpacity: false)
                            Button { engine.widgetShowCity.toggle() } label: {
                                HStack {
                                    if isAr { Image(systemName: engine.widgetShowCity ? "checkmark.circle.fill" : "circle").font(.title2).foregroundColor(engine.widgetShowCity ? .teal : .gray); Spacer() }
                                    Text(engine.tr("إظهار اسم المدينة في الويدجت", "Afficher le nom de la ville dans le Widget", "Show city name in Widget", "Mostra città nel Widget")).foregroundColor(.primary)
                                    if !isAr { Spacer(); Image(systemName: engine.widgetShowCity ? "checkmark.circle.fill" : "circle").font(.title2).foregroundColor(engine.widgetShowCity ? .teal : .gray) }
                                }
                            }
                            Slider(value: $engine.volume, in: 0...1) { Text("Volume") }
                        }.padding(12).background(engine.boxFillColor(isDark: isDark)).cornerRadius(12)

                        Button { engine.refreshAll(); dismiss() } label: {
                            Text(engine.tr("💾  حفظ التغييرات", "💾  Enregistrer les modifications", "💾  Save Changes", "💾  Salva modifiche"))
                                .font(engine.appFont(size: 18)).foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 14).background(Color.teal).cornerRadius(14)
                        }
                        Text(isAr ? "يوسف بشرى  \(engine.currentFlag())" : "Youssef Bouchra  \(engine.currentFlag())").font(engine.appFont(size: 14)).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .center)
                    }.padding(.horizontal, 22).padding(.vertical, 10)
                }.font(engine.appFont(size: 16, bold: false))
            }

            if let key = activePopup {
                popupOverlay(for: key, curCountry: curCountry)
            }
        }
        .preferredColorScheme(engine.themeIdx == 3 ? .dark : .light)
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.audio]) { res in
            if case .success(let url) = res, url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                let destName = pickingAudioForFajr ? "custom_fajr.mp3" : "custom_normal.mp3"
                let destUrl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(destName)
                try? FileManager.default.removeItem(at: destUrl)
                try? FileManager.default.copyItem(at: url, to: destUrl)
                PrayerEngine.suite.set(destName, forKey: pickingAudioForFajr ? "custom_fajr_file" : "custom_normal_file")
                if pickingAudioForFajr { engine.soundFajr = 3 } else { engine.soundNormal = 3 }
            }
        }
    }

    @ViewBuilder
    func popupOverlay(for key: String, curCountry: String) -> some View {
        switch key {
        case "lang":
            TransparentChoicePopup(engine: engine, title: engine.tr("1. لغة التطبيق", "1. Langue", "1. Language", "1. Lingua"),
                options: [(0, "🇲🇦 العربية"), (1, "🇫🇷 Français"), (2, "🇬🇧 English"), (3, "🇮🇹 Italiano")], selectedId: engine.appLang,
                onSelect: { engine.appLang = $0 }, onClose: { activePopup = nil })
        case "country":
            TransparentChoicePopup(engine: engine, title: engine.tr("الدولة", "Pays", "Country", "Paese"),
                options: countryList.enumerated().map { ($0.offset, "\(engine.flagForCountry($0.element))  \($0.element)") },
                selectedId: countryList.firstIndex(of: curCountry) ?? 0,
                onSelect: { idx in
                    if let first = engine.cities.first(where: { (isAr ? $0.countryAr : $0.countryEn) == countryList[idx] }) { engine.cityIdx = first.id }
                }, onClose: { activePopup = nil })
        case "city":
            TransparentChoicePopup(engine: engine, title: engine.tr("المدينة", "Ville", "City", "Città"),
                options: engine.cities.filter { (isAr ? $0.countryAr : $0.countryEn) == curCountry }.map { ($0.id, isAr ? $0.ar : $0.en) },
                selectedId: engine.cityIdx, onSelect: { engine.cityIdx = $0 }, onClose: { activePopup = nil })
        case "method":
            TransparentChoicePopup(engine: engine, title: engine.tr("طريقة الحساب", "Méthode", "Method", "Metodo"),
                options: engine.methods.map { ($0.id, isAr ? $0.ar : $0.en) }, selectedId: engine.methodIdx,
                onSelect: { engine.methodIdx = $0 }, onClose: { activePopup = nil })
        case "dst":
            TransparentChoicePopup(engine: engine, title: engine.tr("التوقيت الصيفي", "Heure d'été", "DST", "Ora legale"),
                options: (-4...4).map { ($0, dstLabel($0)) }, selectedId: engine.dstMode,
                onSelect: { engine.dstMode = $0 }, onClose: { activePopup = nil })
        case "sndN", "sndF":
            TransparentChoicePopup(engine: engine, title: engine.tr("اختيار المؤذن", "Choix du Moaadine", "Muezzin", "Muezzin"),
                options: (0...3).map { ($0, moaadineName($0)) }, selectedId: (key == "sndN") ? engine.soundNormal : engine.soundFajr,
                onSelect: { if key == "sndN" { engine.soundNormal = $0 } else { engine.soundFajr = $0 } }, onClose: { activePopup = nil })
        case "theme":
            TransparentChoicePopup(engine: engine, title: engine.tr("المظهر", "Thème", "Theme", "Tema"),
                options: ["Hassan II + Bleu", "Bleu ciel", "Vert", "Sombre", "Photo"].enumerated().map { ($0.offset, $0.element) },
                selectedId: engine.themeIdx, onSelect: { engine.themeIdx = $0 }, onClose: { activePopup = nil })
        default:
            TransparentChoicePopup(engine: engine, title: engine.tr("نوع الخط", "Police", "Font", "Carattere"),
                options: engine.fontsList.enumerated().map { ($0.offset, $0.element) }, selectedId: engine.fontIdx,
                onSelect: { engine.fontIdx = $0 }, onClose: { activePopup = nil })
        }
    }
}
struct QiblaView: View {
    @ObservedObject var engine: PrayerEngine
    @StateObject var compass = CompassManager()

    var qiblaAngle: Double {
        let city = engine.cities[engine.cityIdx]
        let lat1 = city.lat * .pi / 180, lon1 = city.lng * .pi / 180
        let lat2 = 21.4225 * .pi / 180, lon2 = 39.8262 * .pi / 180
        let y = sin(lon2 - lon1) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(lon2 - lon1)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    var isAligned: Bool {
        abs((qiblaAngle - compass.heading + 540).truncatingRemainder(dividingBy: 360) - 180) < 5.0
    }

    var body: some View {
        VStack(spacing: 22) {
            Text("\(engine.tr("اتجاه القبلة", "Boussole Qibla", "Qibla Compass", "Bussola Qibla")) - \(engine.appLang == 0 ? engine.cities[engine.cityIdx].ar : engine.cities[engine.cityIdx].en)")
                .font(.title2.bold())
            ZStack {
                ZStack {
                    Circle().stroke(isAligned ? Color.green : Color.teal, lineWidth: 5).frame(width: 260, height: 260)
                    ForEach(0..<36, id: \.self) { tick in
                        Rectangle()
                            .fill(tick % 9 == 0 ? Color.red : Color.gray.opacity(0.6))
                            .frame(width: tick % 9 == 0 ? 3 : 1.5, height: tick % 9 == 0 ? 14 : 8)
                            .offset(y: -120)
                            .rotationEffect(.degrees(Double(tick) * 10))
                    }
                    Text("N").font(.headline.bold()).foregroundColor(.red).offset(y: -98)
                    Text("S").font(.headline.bold()).offset(y: 98)
                    Text("E").font(.headline.bold()).offset(x: 98)
                    Text("W").font(.headline.bold()).offset(x: -98)
                    VStack(spacing: 0) {
                        Image(systemName: "kaaba.fill").font(.title3).foregroundColor(.orange)
                        Image(systemName: "location.north.fill").resizable().frame(width: 28, height: 75).foregroundColor(isAligned ? .green : .orange)
                        Rectangle().fill(Color.gray.opacity(0.4)).frame(width: 4, height: 55)
                    }.rotationEffect(.degrees(qiblaAngle))
                }.rotationEffect(.degrees(-compass.heading))
                Circle().fill(Color.primary).frame(width: 14, height: 14)
            }
            Text("Qibla: \(Int(qiblaAngle))°  |  Cap: \(Int(compass.heading))°").font(.headline)
            if isAligned {
                Text(engine.tr("✅ متجه نحو القبلة تماماً", "✅ Aligné vers la Qibla", "✅ Aligned with Qibla", "✅ Allineato")).font(.headline.bold()).foregroundColor(.green)
            }
        }.padding()
    }
}

struct MonthlyView: View {
    @ObservedObject var engine: PrayerEngine
    var body: some View {
        VStack(spacing: 0) {
            Text(engine.tr("التقويم الشهري", "Calendrier mensuel", "Monthly Timetable", "Calendario mensile")).font(.headline.bold()).padding(.vertical, 10)
            HStack(spacing: 2) {
                Text(engine.tr("اليوم", "Jour", "Day", "Giorno")).frame(width: 34)
                Text(engine.prayerName("Fajr")).frame(maxWidth: .infinity)
                Text(engine.prayerName("Dhuhr")).frame(maxWidth: .infinity)
                Text(engine.prayerName("Asr")).frame(maxWidth: .infinity)
                Text(engine.prayerName("Maghrib")).frame(maxWidth: .infinity)
                Text(engine.prayerName("Isha")).frame(maxWidth: .infinity)
            }.font(.system(size: 11, weight: .bold)).foregroundColor(.white).padding(.vertical, 8).padding(.horizontal, 6).background(Color(red: 0.0, green: 0.34, blue: 0.6))
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(1...30, id: \.self) { day in
                        let d = Calendar.current.date(byAdding: .day, value: day - 1, to: Date())!
                        let h = engine.computeTimings(date: d, city: engine.cities[engine.cityIdx], method: engine.methods[engine.methodIdx], dstMode: engine.dstMode)
                        HStack(spacing: 2) {
                            Text("\(day)").bold().frame(width: 34)
                            Text(h["Fajr"] ?? "--").frame(maxWidth: .infinity)
                            Text(h["Dhuhr"] ?? "--").frame(maxWidth: .infinity)
                            Text(h["Asr"] ?? "--").frame(maxWidth: .infinity)
                            Text(h["Maghrib"] ?? "--").frame(maxWidth: .infinity)
                            Text(h["Isha"] ?? "--").frame(maxWidth: .infinity)
                        }.font(.system(size: 11, design: .monospaced)).padding(.vertical, 7).padding(.horizontal, 6).background(day % 2 == 0 ? Color.teal.opacity(0.08) : Color.clear)
                    }
                }
            }
        }
    }
}

struct TasbihView: View {
    @ObservedObject var engine: PrayerEngine
    @Binding var count: Int
    var body: some View {
        VStack(spacing: 24) {
            Text(engine.tr("السبحة الإلكترونية", "Compteur Tasbih", "Tasbih Counter", "Contatore Tasbih")).font(.title.bold())
            Text("\(count)").font(.system(size: 64, weight: .bold)).foregroundColor(.teal)
            Button("سبحان الله (+1)") { count += 1; PrayerEngine.suite.set(count, forKey: "tasbih") }.buttonStyle(.borderedProminent).font(.title2)
            Button(engine.tr("تصفير", "Réinitialiser", "Reset", "Azzera")) { count = 0; PrayerEngine.suite.set(0, forKey: "tasbih") }.foregroundColor(.red)
        }.padding()
    }
}
