import SwiftUI
import UniformTypeIdentifiers

struct SurahEntry: Identifiable, Codable {
    let n: Int; let ar: String; let en: String; let p: Int
    var id: Int { n }
}

struct QuranPayload: Codable {
    let surahs: [SurahEntry]
    let pages: [String]
}

struct QuranReaderView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var payload: QuranPayload? = nil
    @State private var searchText = ""
    @State private var currentPage: Int? = nil
    @State private var fontSize: CGFloat = 21
    @State private var imgScale: CGFloat = 1.0
    @State private var useImgFolder = false
    @State private var folderURL: URL? = nil
    @State private var showFolderPicker = false
    @State private var bookmarkPage = PrayerEngine.suite.integer(forKey: "ios_quran_bookmark")

    var filteredSurahs: [SurahEntry] {
        guard let list = payload?.surahs else { return [] }
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty { return list }
        let q = searchText.lowercased()
        return list.filter { $0.ar.contains(q) || $0.en.lowercased().contains(q) || "\($0.n)" == q || "\($0.p)" == q }
    }

    func loadPageImage(_ page1Based: Int) -> UIImage? {
        guard useImgFolder, let dir = folderURL else { return nil }
        let access = dir.startAccessingSecurityScopedResource()
        defer { if access { dir.stopAccessingSecurityScopedResource() } }
        let p3 = String(format: "%03d", page1Based)
        for name in ["\(page1Based).png", "\(page1Based).jpg", "\(p3).png", "\(p3).jpg", "page\(p3).png", "page\(p3).jpg"] {
            let fileURL = dir.appendingPathComponent(name)
            if let data = try? Data(contentsOf: fileURL), let img = UIImage(data: data) { return img }
        }
        return nil
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 8) {
                if let pg = currentPage, let data = payload, pg >= 0, pg < data.pages.count {
                    let s = data.surahs.last(where: { $0.p <= pg + 1 }) ?? data.surahs[0]
                    HStack {
                        Button("🔙") { currentPage = nil; imgScale = 1.0 }
                        Spacer()
                        Text("❁ \(s.ar) • \(s.en) ❁").font(engine.appFont(size: 16)).lineLimit(1)
                        Spacer()
                        Button("🖼️") { showFolderPicker = true }
                        Button("🔍-") { if useImgFolder { imgScale = max(1.0, imgScale - 0.25) } else { fontSize = max(15, fontSize - 2) } }
                        Button("🔍+") { if useImgFolder { imgScale = min(2.8, imgScale + 0.25) } else { fontSize = min(34, fontSize + 2) } }
                    }.padding(.horizontal)

                    if let uiImg = loadPageImage(pg + 1) {
                        ScrollView([.horizontal, .vertical]) {
                            Image(uiImage: uiImg).resizable().scaledToFit()
                                .frame(width: UIScreen.main.bounds.width * 0.92 * imgScale)
                                .padding(8).background(Color(red: 1.0, green: 0.992, blue: 0.968)).cornerRadius(12)
                        }
                    } else {
                        ScrollView {
                            Text(data.pages[pg]).font(engine.appFont(size: fontSize)).multilineTextAlignment(.center).lineSpacing(8).padding()
                        }.foregroundColor(Color(red: 1.0, green: 0.96, blue: 0.85)).background(Color.black).cornerRadius(14).padding(.horizontal)
                    }

                    HStack {
                        Button("⏮️") { if pg > 0 { currentPage = pg - 1; saveBookmark(pg) } }.font(.title2)
                        Spacer()
                        Text("\(engine.tr("صفحة", "Page", "Page", "Pagina")) \(pg + 1) / \(data.pages.count)").font(engine.appFont(size: 15))
                        Spacer()
                        Button("⏭️") { if pg < data.pages.count - 1 { currentPage = pg + 1; saveBookmark(pg + 2) } }.font(.title2)
                    }.padding(.horizontal, 24).padding(.bottom, 8)
                } else {
                    HStack {
                        TextField(engine.tr("🔎 بحث عن سورة...", "🔎 Rechercher sourate...", "🔎 Search Surah...", "🔎 Cerca Sura..."), text: $searchText).textFieldStyle(.roundedBorder)
                        Button("🖼️") { showFolderPicker = true }
                    }.padding(.horizontal)

                    let saved = max(1, bookmarkPage)
                    Button("🔖 \(engine.tr("متابعة القراءة", "Reprendre la lecture", "Resume reading", "Riprendi")) (\(saved) / 604)") { currentPage = saved - 1 }.buttonStyle(.bordered)

                    List(filteredSurahs) { s in
                        Button { currentPage = max(0, s.p - 1); saveBookmark(s.p) } label: {
                            HStack {
                                Text("\(s.n). \(s.ar)").font(engine.appFont(size: 18))
                                Spacer()
                                Text("\(s.en) • p.\(s.p)").font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }.listStyle(.plain).scrollContentBackground(.hidden).background(Color.black).foregroundColor(.white)
                }
            }
            .navigationTitle(engine.tr("المصحف الشريف", "Le Saint Coran", "The Holy Quran", "Il Sacro Corano"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
            .onAppear {
                if payload == nil, let url = Bundle.main.url(forResource: "quran_pages", withExtension: "json"), let d = try? Data(contentsOf: url) {
                    payload = try? JSONDecoder().decode(QuranPayload.self, from: d)
                }
            }
            .fileImporter(isPresented: $showFolderPicker, allowedContentTypes: [.folder]) { res in
                if case .success(let u) = res { folderURL = u; useImgFolder = true }
            }
        }
    }

    private func saveBookmark(_ p1: Int) { bookmarkPage = p1; PrayerEngine.suite.set(p1, forKey: "ios_quran_bookmark") }
}

struct DouaaView: View {
    @ObservedObject var engine: PrayerEngine
    @State private var extraDouaas: [(String, String)] = []
    @State private var showFileImport = false
    @Environment(\.dismiss) var dismiss
    var targetDate: Date = Date()
    var onOpenAdhkar: () -> Void
    @State private var showAll = false
    @State private var seed = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1

    var occasionDouaas: [(String, String)] {
        let h = Calendar(identifier: .islamicUmmAlQura)
        let m = h.component(.month, from: targetDate); let d = h.component(.day, from: targetDate)
        if m == 9 && d == 27 { return [("اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي", "Douaa de Laylat al-Qadr")] }
        if m == 9 { return [("ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الأَجْرُ إِنْ شَاءَ اللَّهُ", "Douaa rupture du jeûne (Ramadan)")] }
        if m == 12 && d == 9 { return [("لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", "Douaa Jour d'Arafat")] }
        if Calendar.current.component(.weekday, from: targetDate) == 6 { return [("اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ", "Invocations du Vendredi")] }
        return []
    }

    let baseDouaas: [(String, String)] = [
        ("رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", "Seigneur ! Accorde-nous belle part ici-bas et dans l'au-delà."),
        ("اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى", "Ô Allah, je Te demande la guidée, la piété et la chasteté."),
        ("اللَّهُمَّ اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ", "Ô Allah, pardonne-moi ainsi qu'à mes parents et aux croyants."),
        ("اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا", "Ô Allah, je Te demande un savoir utile et une subsistance licite."),
        ("يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ", "Ô Vivant, Ô Subsistant, améliore toute ma situation."),
        ("اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي", "Ô Allah, Tu es Pardonneur, alors pardonne-moi.")
    ]

    var displayed: [(String, String)] {
        let all = occasionDouaas + extraDouaas + baseDouaas
        return showAll ? all : (0..<4).map { all[(seed * 4 + $0) % all.count] }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 10) {
                HStack {
                    Button("🔄 \(engine.tr("أخرى", "Autres", "More", "Altri"))") { seed += 1; showAll = false }.buttonStyle(.bordered)
                    Button("📚 \(engine.tr("الكل", "Tout", "All", "Tutti"))") { showAll = true }.buttonStyle(.bordered)
                    Button("📁") { showFileImport = true }.buttonStyle(.bordered)
                    Button("📿 \(engine.tr("الأذكار", "Adhkar", "Adhkar", "Adhkar"))") { dismiss(); onOpenAdhkar() }.buttonStyle(.borderedProminent)
                }
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(Array(displayed.enumerated()), id: \.offset) { _, item in
                            VStack(alignment: .trailing, spacing: 6) {
                                Text("🤲 \(item.0)").font(engine.appFont(size: 18)).frame(maxWidth: .infinity, alignment: .trailing)
                                if engine.appLang != 0 { Text(item.1).font(.subheadline).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading) }
                            }.padding(12).background(Color.teal.opacity(0.12)).cornerRadius(12)
                        }
                    }.padding()
                }
            }
            .fileImporter(isPresented: $showFileImport, allowedContentTypes: [.plainText]) { res in
                if case .success(let u) = res, u.startAccessingSecurityScopedResource() {
                    defer { u.stopAccessingSecurityScopedResource() }
                    if let s = try? String(contentsOf: u) {
                        extraDouaas = s.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.map { ($0, "") }
                    }
                }
            }
            .navigationTitle(engine.tr("🤲 أدعية مختارة", "🤲 Invocations (Douaa)", "🤲 Supplications", "🤲 Suppliche"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }
    }
}

struct AdhkarView: View {
    let afterSalat: [(String, Int)] = [
        ("أَسْتَغْفِرُ اللَّهَ (ثلاثاً) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", 3),
        ("سُبْحَانَ اللَّهِ", 33),
        ("الْحَمْدُ لِلَّهِ", 33),
        ("اللَّهُ أَكْبَرُ", 33),
        ("لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", 1),
        ("قِرَاءَةُ آيَةِ الْكُرْسِيِّ وَالْمُعَوِّذَاتِ", 1)
    ]
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    var onOpenDouaa: () -> Void
    @State private var tab = 0
    @State private var counts: [Int: Int] = [:]

    let morning: [(String, Int)] = [
        ("أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", 1),
        ("اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ", 1),
        ("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", 100),
        ("أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", 100)
    ]
    let evening: [(String, Int)] = [
        ("أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", 1),
        ("اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ", 1),
        ("أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", 3),
        ("بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", 3)
    ]

    var body: some View {
        NavigationView {
            VStack(spacing: 10) {
                                Picker("", selection: $tab) {
                    Text(engine.tr("🌅 الصباح", "🌅 Matin", "🌅 Morning", "🌅 Mattina")).tag(0)
                    Text(engine.tr("🌇 المساء", "🌇 Soir", "🌇 Evening", "🌇 Sera")).tag(1)
                    Text(engine.tr("🕌 بعد الصلاة", "🕌 Après Salat", "🕌 After Salat", "🕌 Dopo Salat")).tag(2)
                }.pickerStyle(.segmented).padding(.horizontal)

                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(Array((tab == 0 ? morning : (tab == 1 ? evening : afterSalat)).enumerated()), id: \.offset) { idx, item in
                            let key = tab * 100 + idx
                            let cur = counts[key] ?? 0
                            Button { if cur < item.1 { counts[key] = cur + 1 } } label: {
                                VStack(alignment: .trailing, spacing: 6) {
                                    Text(item.0).font(engine.appFont(size: 17)).foregroundColor(.primary).frame(maxWidth: .infinity, alignment: .trailing)
                                    Text("\(cur) / \(item.1)").font(.caption.bold()).foregroundColor(cur >= item.1 ? .green : .teal)
                                }.padding(12).background(Color.teal.opacity(0.1)).cornerRadius(12)
                            }
                        }
                    }.padding()
                }
                Button("🤲 \(engine.tr("أدعية مختارة", "Invocations (Douaa)", "Supplications", "Suppliche"))") { dismiss(); onOpenDouaa() }.buttonStyle(.borderedProminent).padding(.bottom, 8)
            }
            .navigationTitle(engine.tr("📿 أذكار الصباح والمساء", "📿 Adhkar Matin & Soir", "📿 Adhkar", "📿 Adhkar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }
    }
}

struct HijriDualCalendarView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    var onOpenDouaaForDate: (Date) -> Void
    @State private var monthOffset = 0
    @State private var selectedDate = Date()

    var displayedMonth: Date { Calendar.current.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date() }


    @ViewBuilder
    func monthGridView() -> some View {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: displayedMonth))!
        let range = cal.range(of: .day, in: .month, for: start)!
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(Array(range), id: \.self) { day in
                let dt = cal.date(byAdding: .day, value: day - 1, to: start)!
                let hDay = Calendar(identifier: .islamicUmmAlQura).component(.day, from: dt)
                let ev = islamicEvent(dt)
                Button { selectedDate = dt } label: {
                    VStack(spacing: 2) {
                        Text("\(day)").font(.subheadline.bold())
                        Text("\(hDay)").font(.caption2.bold()).foregroundColor(.orange)
                        if ev != nil { Circle().fill(Color.green).frame(width: 5, height: 5) }
                    }.frame(maxWidth: .infinity).padding(.vertical, 6)
                    .background(cal.isDate(dt, inSameDayAs: selectedDate) ? Color.teal.opacity(0.25) : Color.clear).cornerRadius(8)
                }
            }
        }.padding(.horizontal)
    }

    func islamicEvent(_ date: Date) -> String? {
        let h = Calendar(identifier: .islamicUmmAlQura)
        let m = h.component(.month, from: date); let d = h.component(.day, from: date)
        switch (m, d) {
        case (1, 1): return "☪️ Nouvel An Hégirien"
        case (1, 10): return "☪️ Achoura"
        case (3, 12): return "🕌 Mawlid Nabawi"
        case (7, 27): return "✨ Isra & Mi'raj"
        case (9, 1): return "🌙 Début Ramadan"
        case (9, 27): return "🌙 Laylat al-Qadr"
        case (10, 1): return "🎉 Aïd al-Fitr"
        case (12, 9): return "🕋 Jour d'Arafat"
        case (12, 10): return "🐑 Aïd al-Adha"
        default: return [13, 14, 15].contains(d) ? "🌕 Jour Blanc" : nil
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                HStack {
                    Button("◀") { monthOffset -= 1 }.buttonStyle(.bordered)
                    Spacer()
                    Text(displayedMonth.formatted(.dateTime.month(.wide).year())).font(engine.appFont(size: 18))
                    Spacer()
                    Button("▶") { monthOffset += 1 }.buttonStyle(.bordered)
                }.padding(.horizontal)

                monthGridView()

                if let ev = islamicEvent(selectedDate) { Text(ev).font(engine.appFont(size: 16)).foregroundColor(.green) }
                Button("🤲 \(engine.tr("أدعية المناسبة", "Douaa du jour", "Day's Douaa", "Douaa del giorno"))") {
                    dismiss(); onOpenDouaaForDate(selectedDate)
                }.buttonStyle(.borderedProminent)
                Spacer()
            }
            .navigationTitle(engine.tr("🗓️ التقويم الهجري والميلادي", "🗓️ Calendrier Hégirien & Grégorien", "🗓️ Hijri & Gregorian", "🗓️ Calendario Egira"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }.presentationDetents([.height(470)])
    }
}

struct Names99View: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var selectedName = "الرَّحْمَنُ"
    @State private var nameTasbih = 0

    let names: [(String, String)] = [
        ("1. الرَّحْمَنُ", "Le Tout Miséricordieux • The Most Gracious"),
        ("2. الرَّحِيمُ", "Le Très Miséricordieux • The Most Merciful"),
        ("3. الْمَلِكُ", "Le Souverain • The King and Owner"),
        ("4. الْقُدُّوسُ", "Le Pur / Le Saint • The Absolutely Pure"),
        ("5. السَّلَامُ", "La Paix • The Source of Peace"),
        ("6. الْمُؤْمِنُ", "Le Fidèle • The Giver of Faith"),
        ("7. الْمُهَيْمِنُ", "Le Vigilant • The Guardian"),
        ("8. الْعَزِيزُ", "Le Tout-Puissant • The All Mighty"),
        ("9. الْجَبَّارُ", "Le Contraignant • The Compeller"),
        ("10. الْمُتَكَبِّرُ", "Le Superbe • The Supreme"),
        ("11. الْخَالِقُ", "Le Créateur • The Creator"),
        ("12. الْبَارِئُ", "Le Producteur • The Evolver"),
        ("13. الْمُصَوِّرُ", "Le Façonneur • The Fashioner"),
        ("14. الْغَفَّارُ", "Le Grand Pardonneur • The All-Forgiving"),
        ("15. الْقَهَّارُ", "Le Dominateur Suprême • The Subduer"),
        ("16. الْوَهَّابُ", "Le Donateur • The Supreme Bestower"),
        ("17. الرَّزَّاقُ", "Le Pourvoyeur • The Provider"),
        ("18. الْفَتَّاحُ", "L'Ouvreur • The Opener"),
        ("19. الْعَلِيمُ", "L'Omniscient • The All-Knowing"),
        ("20. الْحَكِيمُ", "Le Sage • The All-Wise")
    ]

    var body: some View {
        NavigationView {
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    Text("📿 يَا \(selectedName)").font(engine.appFont(size: 18)).foregroundColor(.teal)
                    Spacer()
                    Text("\(nameTasbih)").font(.title2.bold())
                    Button("+1") { nameTasbih += 1 }.buttonStyle(.borderedProminent)
                    Button("↺") { nameTasbih = 0 }.buttonStyle(.bordered)
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Color.teal.opacity(0.20)).cornerRadius(12).padding(.horizontal)

                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(names.enumerated()), id: \.offset) { _, item in
                            Button {
                                let clean = item.0.components(separatedBy: ". ").last ?? item.0
                                if selectedName != clean { selectedName = clean; nameTasbih = 0 }
                                nameTasbih += 1
                            } label: {
                                VStack(alignment: .trailing, spacing: 3) {
                                    Text(item.0).font(engine.appFont(size: 18)).foregroundColor(.teal).frame(maxWidth: .infinity, alignment: .trailing)
                                    Text(item.1).font(.caption).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Color.teal.opacity(0.20)).cornerRadius(10)
                            }
                        }
                    }.padding(.horizontal)
                }
            }
            .navigationTitle(engine.tr("✨ أسماء الله الحسنى", "✨ Les 99 Noms d'Allah", "✨ 99 Names of Allah", "✨ 99 Nomi di Allah"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
        }.presentationDetents([.height(410)])
    }
}

struct ProverbsView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var batch = 0
    @State private var customItems: [(String, String)] = []
    @State private var showFileImport = false

    let baseProverbs: [(String, String)] = [
        ("اللي بغا العسل يصبر لقريص النحل", "Qui veut le miel doit supporter la piqûre des abeilles."),
        ("القناعة كنز لا يفنى", "Le contentement est un trésor inépuisable."),
        ("يد وحدة ما كتصفقش", "Une seule main n'applaudit pas."),
        ("اللي زرع الريح يحصد العاصفة", "Qui sème le vent récolte la tempête."),
        ("الصبر مفتاح الفرج", "La patience est la clé de la délivrance."),
        ("قطرة بقطرة كيحمل الواد", "Goutte après goutte, la rivière déborde."),
        ("اللي فات مات", "Ce qui est passé est révolu."),
        ("دير الخير وانساه", "Fais le bien et oublie-le."),
        ("الجار قبل الدار", "Choisis le voisin avant la maison."),
        ("كثرة الهم كتضحك", "Trop de soucis finit par faire rire.")
    ]

    var shownFive: [(String, String)] {
        let all = customItems + baseProverbs
        return (0..<5).map { all[(batch * 5 + $0) % all.count] }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 8) {
                HStack {
                    Button("🔄 \(engine.tr("تجديد (5)", "Renouveler (5)", "Refresh (5)", "Rinnova (5)"))") { batch += 1 }.buttonStyle(.borderedProminent)
                    Button("📁 \(engine.tr("ملف", "Fichier", "File", "File"))") { showFileImport = true }.buttonStyle(.bordered)
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(shownFive.enumerated()), id: \.offset) { _, p in
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("📜 \(p.0)").font(engine.appFont(size: 17)).frame(maxWidth: .infinity, alignment: .trailing)
                                if !p.1.isEmpty { Text(p.1).font(.caption).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading) }
                            }.padding(10).background(.ultraThinMaterial).cornerRadius(10)
                        }
                    }.padding(.horizontal)
                }
            }
            .navigationTitle(engine.tr("📜 حكم وأمثال مغربية", "📜 Proverbes marocains", "📜 Moroccan Proverbs", "📜 Proverbi marocchini"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } } }
            .fileImporter(isPresented: $showFileImport, allowedContentTypes: [.plainText]) { res in
                if case .success(let u) = res, u.startAccessingSecurityScopedResource() {
                    defer { u.stopAccessingSecurityScopedResource() }
                    if let s = try? String(contentsOf: u) {
                        customItems = s.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.map { line in
                            let parts = line.components(separatedBy: "|")
                            return (parts[0].trimmingCharacters(in: .whitespaces), parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : "")
                        }
                    }
                }
            }
        }.presentationDetents([.medium])
    }
}

struct AhadithSheetView: View {
    @ObservedObject var engine: PrayerEngine
    @Environment(\.dismiss) var dismiss
    @State private var extra: [String] = []
    @State private var showFileImport = false

    let base: [String] = [
        "« إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى » (متفق عليه)",
        "« خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ » (رواه البخاري)",
        "« مَنْ صَامَ رَمَضَانَ إِيمَانًا وَاحْتِسَابًا غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ » (متفق عليه)",
        "« أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ » (متفق عليه)"
    ]

    var body: some View {
        NavigationView {
            List(extra + base, id: \.self) { line in Text(line).font(engine.appFont(size: 17)).padding(.vertical, 4) }
                .navigationTitle(engine.tr("🕌 أحاديث نبوية", "🕌 Ahadith", "🕌 Ahadith", "🕌 Ahadith"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) { Button("📁") { showFileImport = true } }
                    ToolbarItem(placement: .navigationBarTrailing) { Button("✕") { dismiss() } }
                }
                .fileImporter(isPresented: $showFileImport, allowedContentTypes: [.plainText]) { res in
                    if case .success(let u) = res, u.startAccessingSecurityScopedResource() {
                        defer { u.stopAccessingSecurityScopedResource() }
                        if let s = try? String(contentsOf: u) { extra = s.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
                    }
                }
        }.presentationDetents([.medium])
    }
}
