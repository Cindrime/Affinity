// Widget di Allusive per la schermata Home dell'iPhone.
//
// «Daily» (proposta F7; 7/12/2026 con il primo indizio): serie, stato del Daily di oggi e il
// PRIMO indizio dell'enigma del giorno (il più vago, non svela la parola). Tocco → affinity://daily.
// «Detective» (7/12/2026): le copertine di 3 casi. Tocco su una copertina → affinity://caso/caso-N.
//
// Dentro un widget non si fa lo swipe: i due widget si mettono in pila (Smart Stack).
// I dati arrivano dall'app nel gruppo condiviso (home_widget). Se il gruppo non c'è (succede con
// l'.ipa installata con Sideloadly: anteprima piena, widget vuoto sulla Home, 7/12/2026) il widget
// chiede da solo al server il Daily (una volta al giorno) e i casi (ogni 12 ore): niente timer,
// una richiesta piccola solo quando iOS rinnova la linea temporale.
// Le copertine sono file (nel gruppo o nella cache del widget), ridotte qui al momento del disegno.
import ImageIO
import SwiftUI
import UIKit
import WidgetKit

private let gruppoBase = "group.com.affinityla.affinity"

// Chi installa il file .ipa (AltStore, Sideloadly…) a volte rinomina il gruppo
// aggiungendo un codice: lo si legge dal profilo dentro il widget, come fa l'app.
private let gruppo: String = {
    guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
          let dati = try? Data(contentsOf: url),
          let testo = String(data: dati, encoding: .isoLatin1),
          let chiave = testo.range(of: "application-groups</key>"),
          let fine = testo.range(of: "</array>", range: chiave.upperBound..<testo.endIndex)
    else { return gruppoBase }
    for pezzo in testo[chiave.upperBound..<fine.lowerBound].components(separatedBy: "<string>").dropFirst() {
        let g = (pezzo.components(separatedBy: "</string>").first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if g.hasPrefix(gruppoBase) { return g }
    }
    return gruppoBase
}()
private let linkDaily = URL(string: "affinity://daily")!
private let linkDetective = URL(string: "affinity://detective")!

private func linkCaso(_ id: String) -> URL {
    URL(string: "affinity://caso/\(id)") ?? linkDetective
}

// MARK: - Server (ripiego quando il gruppo condiviso non è leggibile)

private let server = "https://affinity.sascau1607.workers.dev"
/// La memoria propria del widget (non quella condivisa): qui tiene l'ultimo Daily e i casi scaricati.
private let memoriaWidget = UserDefaults.standard

private func scarica(_ percorso: String, _ fine: @escaping (Data?) -> Void) {
    guard let url = URL(string: server + percorso) else { return fine(nil) }
    var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
    r.setValue("AllusiveWidget", forHTTPHeaderField: "x-client")
    URLSession.shared.dataTask(with: r) { dati, risposta, _ in
        let ok = (risposta as? HTTPURLResponse)?.statusCode == 200
        fine(ok ? dati : nil)
    }.resume()
}

private func cartellaCache() -> URL? {
    guard let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
    let c = base.appendingPathComponent("widget_casi")
    try? FileManager.default.createDirectory(at: c, withIntermediateDirectories: true)
    return c
}

// MARK: - Lingue (le 6 del gioco; quella scelta nell'app, se no quella del telefono)

private let lingueGioco = ["it", "en", "es", "pt", "fr", "de"]

private func linguaAttuale() -> String {
    if let l = UserDefaults(suiteName: gruppo)?.string(forKey: "lingua"), lingueGioco.contains(l) { return l }
    let tel = String((Locale.preferredLanguages.first ?? "en").prefix(2))
    return lingueGioco.contains(tel) ? tel : "en"
}

private let testi: [String: [String]] = [
    //                it                                   en                          es                            pt                              fr                              de
    "daGiocare":    ["Da giocare oggi",                    "Play today",               "Para jugar hoy",             "Para jogar hoje",              "À jouer aujourd’hui",          "Heute spielen"],
    "fatto":        ["Fatto ✓ Torna domani",               "Done ✓ Back tomorrow",     "Hecho ✓ Vuelve mañana",      "Feito ✓ Volte amanhã",         "Fait ✓ Reviens demain",        "Erledigt ✓ Bis morgen"],
    "tocca":        ["Tocca per giocare",                  "Tap to play",              "Toca para jugar",            "Toque para jogar",             "Touche pour jouer",            "Tippen zum Spielen"],
    "iniziaSerie":  ["Inizia una serie",                   "Start a streak",           "Empieza una racha",          "Comece uma sequência",         "Lance une série",              "Starte eine Serie"],
    "giorno":       ["giorno",                             "day",                      "día",                        "dia",                          "jour",                         "Tag"],
    "giorni":       ["giorni",                             "days",                     "días",                       "dias",                         "jours",                        "Tage"],
    "primoIndizio": ["Primo indizio",                      "First clue",               "Primera pista",              "Primeira pista",               "Premier indice",               "Erster Hinweis"],
    "detective":    ["Detective",                          "Detective",                "Detective",                  "Detetive",                     "Détective",                    "Detektiv"],
    "inCorso":      ["In corso",                           "In progress",              "En curso",                   "Em andamento",                 "En cours",                     "Läuft"],
    "nuovo":        ["Nuovo",                              "New",                      "Nuevo",                      "Novo",                         "Nouveau",                      "Neu"],
    "apri":         ["Tocca per aprire il Detective",      "Tap to open Detective",    "Toca para abrir Detective",  "Toque para abrir o Detetive",  "Touche pour ouvrir Détective", "Tippen, um Detektiv zu öffnen"],
    "nomeDaily":    ["Daily di Allusive",                  "Allusive Daily",           "Daily de Allusive",          "Daily do Allusive",            "Daily d’Allusive",             "Allusive Daily"],
    "descDaily":    ["Il Daily di oggi, il primo indizio e la tua serie.", "Today’s Daily, its first clue and your streak.", "El Daily de hoy, su primera pista y tu racha.", "O Daily de hoje, a primeira pista e sua sequência.", "Le Daily du jour, son premier indice et ta série.", "Das heutige Daily, der erste Hinweis und deine Serie."],
    "nomeDet":      ["Detective di Allusive",              "Allusive Detective",       "Detective de Allusive",      "Detetive do Allusive",         "Détective d’Allusive",         "Allusive Detektiv"],
    "descDet":      ["Le copertine dei casi. Tocca un caso per aprirlo.", "Case covers. Tap a case to open it.", "Las portadas de los casos. Toca uno para abrirlo.", "As capas dos casos. Toque em um para abri-lo.", "Les couvertures des affaires. Touche-en une pour l’ouvrir.", "Die Cover der Fälle. Tippe auf einen, um ihn zu öffnen."],
]

private func t(_ chiave: String, _ lingua: String) -> String {
    let i = lingueGioco.firstIndex(of: lingua) ?? 1
    return testi[chiave]?[i] ?? chiave
}

// MARK: - Colori

private let inchiostro = Color(red: 0x09 / 255, green: 0x09 / 255, blue: 0x1A / 255)
private let notte = Color(red: 0x1C / 255, green: 0x15 / 255, blue: 0x3A / 255)
private let oro = Color(red: 0xE9 / 255, green: 0xC8 / 255, blue: 0x8D / 255)
private let oroChiaro = Color(red: 0xFF / 255, green: 0xF0 / 255, blue: 0xC7 / 255)
private let viola = Color(red: 0xA2 / 255, green: 0x8B / 255, blue: 0xFF / 255)

private extension View {
    // iOS 17 vuole lo sfondo dichiarato con containerBackground; prima bastava un background.
    @ViewBuilder func sfondoWidget() -> some View {
        let sfondo = LinearGradient(colors: [notte, inchiostro], startPoint: .topLeading, endPoint: .bottomTrailing)
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) { sfondo }
        } else {
            self.padding(16).background(sfondo)
        }
    }
}

// MARK: - Widget «Daily»

struct StatoDaily: TimelineEntry {
    let date: Date
    let fatto: Bool      // Daily di oggi già giocato
    let serie: Int       // serie viva (0 se persa o mai iniziata)
    let tema: String
    let indizio: String  // primo indizio del Daily di oggi ("" se non è di oggi o manca)
    let lingua: String
    let conDati: Bool    // false se il gruppo condiviso non è leggibile

    static let esempio = StatoDaily(date: Date(), fatto: false, serie: 7, tema: "🚀 Settimana dello spazio",
                                    indizio: "Ha le lancette ma non le mani", lingua: "it", conDati: true)
}

private func giorno(_ d: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}

private func leggiDaily(per data: Date) -> StatoDaily {
    let lingua = linguaAttuale()
    guard let d = UserDefaults(suiteName: gruppo), d.object(forKey: "serie") != nil else {
        return StatoDaily(date: data, fatto: false, serie: 0, tema: "", indizio: "", lingua: lingua, conDati: false)
    }
    let serie = d.integer(forKey: "serie")
    let scudi = d.integer(forKey: "scudi")
    let ultima = d.string(forKey: "ultimaDaily") ?? ""
    let tema = d.string(forKey: "tema") ?? ""
    let oggi = giorno(data)
    // l'indizio vale solo per il giorno del suo Daily: a mezzanotte sparisce (il nuovo lo porta l'app)
    let indizio = d.string(forKey: "giornoIndizio") == oggi ? (d.string(forKey: "indizio") ?? "") : ""
    if ultima == oggi {
        return StatoDaily(date: data, fatto: true, serie: serie, tema: tema, indizio: indizio, lingua: lingua, conDati: true)
    }
    // stessa regola dell'app: ogni scudo copre un giorno saltato
    var viva = 0
    let f = DateFormatter()
    f.calendar = Calendar(identifier: .gregorian)
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone.current
    f.dateFormat = "yyyy-MM-dd"
    if serie > 0, let u = f.date(from: ultima), let o = f.date(from: oggi) {
        let giorni = Calendar.current.dateComponents([.day], from: u, to: o).day ?? 99
        if giorni >= 1 && giorni - 1 <= scudi { viva = serie }
    }
    return StatoDaily(date: data, fatto: false, serie: viva, tema: tema, indizio: indizio, lingua: lingua, conDati: true)
}

/// Il primo indizio del Daily di oggi preso dal server, nella [lingua] (dalla memoria del widget se già preso oggi).
private func indizioDalServer(lingua: String, oggi: String, _ fine: @escaping (String) -> Void) {
    if let m = memoriaWidget.dictionary(forKey: "rete.daily"), m["giorno"] as? String == oggi,
       m["lingua"] as? String == lingua, let i = m["indizio"] as? String, !i.isEmpty {
        return fine(i)
    }
    scarica("/api/daily") { dati in
        guard let dati = dati,
              let j = try? JSONSerialization.jsonObject(with: dati) as? [String: Any],
              let e = j["enigma"] as? [String: Any]
        else { return fine("") }
        var indizi = (e["lingue"] as? [String: Any])?[lingua] as? [String: Any]
        if indizi == nil && ((e["lingua"] as? String) ?? "it") == lingua { indizi = e }
        // se manca la lingua del giocatore, meglio nessun indizio che uno in un'altra lingua
        let primo = ((indizi?["indizi"] as? [Any])?.first as? String ?? "")
            .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        // il giorno del server (ora di Roma) deve essere quello del telefono, altrimenti è il Daily di ieri/domani
        let giornoServer = j["giorno"] as? String ?? oggi
        guard giornoServer == oggi, !primo.isEmpty else { return fine("") }
        memoriaWidget.set(["giorno": oggi, "lingua": lingua, "indizio": primo], forKey: "rete.daily")
        fine(primo)
    }
}

struct FornitoreDaily: TimelineProvider {
    func placeholder(in context: Context) -> StatoDaily { .esempio }

    func getSnapshot(in context: Context, completion: @escaping (StatoDaily) -> Void) {
        completion(context.isPreview ? .esempio : leggiDaily(per: Date()))
    }

    // Due momenti soli: adesso e la prossima mezzanotte. Poi iOS chiede una nuova
    // linea temporale; l'app la rinnova solo quando cambia qualcosa.
    func getTimeline(in context: Context, completion: @escaping (Timeline<StatoDaily>) -> Void) {
        let ora = Date()
        let mezzanotte = Calendar.current.startOfDay(for: ora.addingTimeInterval(86_400)).addingTimeInterval(5)
        let s = leggiDaily(per: ora)
        if s.fatto || !s.indizio.isEmpty {
            return completion(Timeline(entries: [s, leggiDaily(per: mezzanotte)], policy: .after(mezzanotte)))
        }
        // l'app non ha lasciato l'indizio di oggi (gruppo condiviso non leggibile o app non aperta): lo si chiede al server
        indizioDalServer(lingua: s.lingua, oggi: giorno(ora)) { i in
            let conIndizio = StatoDaily(date: ora, fatto: s.fatto, serie: s.serie, tema: s.tema, indizio: i, lingua: s.lingua, conDati: s.conDati)
            // senza rete si riprova tra due ore, altrimenti alla prossima mezzanotte
            let poi = i.isEmpty ? min(mezzanotte, ora.addingTimeInterval(7_200)) : mezzanotte
            completion(Timeline(entries: [conIndizio, leggiDaily(per: mezzanotte)], policy: .after(poi)))
        }
    }
}

struct VistaDaily: View {
    @Environment(\.widgetFamily) var famiglia
    let s: StatoDaily

    private var piccolo: Bool { famiglia == .systemSmall }
    // l'indizio si mostra finché il Daily è da giocare: dopo non serve più
    private var conIndizio: Bool { !s.fatto && !s.indizio.isEmpty }

    private var stato: String {
        if !s.conDati { return t("tocca", s.lingua) }
        return t(s.fatto ? "fatto" : "daGiocare", s.lingua)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text("ALLUSIVE").font(.system(size: 10, weight: .semibold)).tracking(1.5).foregroundColor(viola)
                Spacer(minLength: 0)
                if s.fatto { Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundColor(oro) }
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Daily").font(.system(size: conIndizio && piccolo ? 19 : (piccolo ? 24 : 26), weight: .bold, design: .serif))
                    .foregroundColor(oroChiaro)
                if !piccolo && !s.tema.isEmpty {
                    Text(s.tema).font(.system(size: 12)).foregroundColor(oroChiaro.opacity(0.75)).lineLimit(1)
                }
            }
            if conIndizio {
                if !piccolo {
                    Text(t("primoIndizio", s.lingua).uppercased()).font(.system(size: 9, weight: .semibold)).tracking(1.2)
                        .foregroundColor(oro.opacity(0.8)).padding(.top, 2)
                }
                Text("“\(s.indizio)”")
                    .font(.system(size: piccolo ? 13 : 15, weight: .medium, design: .serif)).italic()
                    .foregroundColor(oroChiaro)
                    .lineLimit(piccolo ? 3 : 2)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                if s.serie > 0 {
                    Text("🔥").font(.system(size: conIndizio ? 12 : 15))
                    Text("\(s.serie)").font(.system(size: conIndizio ? 16 : 22, weight: .bold, design: .rounded)).foregroundColor(oro)
                    if !(conIndizio && piccolo) {
                        Text(t(s.serie == 1 ? "giorno" : "giorni", s.lingua)).font(.system(size: 11)).foregroundColor(oroChiaro.opacity(0.7))
                    }
                } else if s.conDati && !s.fatto && !conIndizio {
                    Text(t("iniziaSerie", s.lingua)).font(.system(size: 12)).foregroundColor(oroChiaro.opacity(0.7))
                }
                if conIndizio {
                    if s.serie > 0 { Spacer(minLength: 4) }
                    Text(stato).font(.system(size: 11, weight: .semibold)).foregroundColor(oro).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            if !conIndizio {
                Text(stato).font(.system(size: 12, weight: .semibold)).foregroundColor(s.fatto ? oroChiaro.opacity(0.6) : oro).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(linkDaily)
        .sfondoWidget()
    }
}

struct AllusiveDaily: Widget {
    // deve coincidere con WidgetHome.nomeIos nell'app
    let kind = "AllusiveDaily"

    var body: some WidgetConfiguration {
        let l = linguaAttuale()
        return StaticConfiguration(kind: kind, provider: FornitoreDaily()) { s in
            VistaDaily(s: s)
        }
        .configurationDisplayName(t("nomeDaily", l))
        .description(t("descDaily", l))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Widget «Detective»

struct CasoWidget: Identifiable {
    let id: String
    let titolo: String
    let stato: String    // corso, nuovo, letto
    let copertina: UIImage?
}

struct StatoDetective: TimelineEntry {
    let date: Date
    let casi: [CasoWidget]
    let lingua: String

    static let esempio = StatoDetective(date: Date(), casi: [
        CasoWidget(id: "caso-1", titolo: "Il treno delle undici", stato: "corso", copertina: nil),
        CasoWidget(id: "caso-2", titolo: "La villa sul lago", stato: "nuovo", copertina: nil),
        CasoWidget(id: "caso-3", titolo: "Il museo di notte", stato: "letto", copertina: nil),
    ], lingua: "it")
}

/// Legge una copertina dal contenitore del gruppo già ridotta (lato lungo [lato] pixel):
/// i widget hanno poca memoria e un'immagine intera li farebbe sparire.
private func copertina(_ file: String, lato: Int, daCache: Bool = false) -> UIImage? {
    guard !file.isEmpty, !file.contains("/") else { return nil }
    let cartella = daCache ? cartellaCache()
        : FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gruppo)?.appendingPathComponent("widget_casi")
    guard let url = cartella?.appendingPathComponent(file) else { return nil }
    guard let sorgente = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    let opzioni: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceShouldCacheImmediately: true,
        kCGImageSourceThumbnailMaxPixelSize: lato,
    ]
    guard let img = CGImageSourceCreateThumbnailAtIndex(sorgente, 0, opzioni as CFDictionary) else { return nil }
    return UIImage(cgImage: img)
}

private func leggiDetective(per data: Date, famiglia: WidgetFamily) -> StatoDetective {
    let lingua = linguaAttuale()
    var daCache = false
    var elenco: [[String: Any]] = []
    if let testo = UserDefaults(suiteName: gruppo)?.string(forKey: "casi"),
       let dati = testo.data(using: .utf8),
       let j = try? JSONSerialization.jsonObject(with: dati) as? [String: Any],
       let e = j["casi"] as? [[String: Any]] {
        elenco = e
    }
    if elenco.isEmpty, let e = memoriaWidget.array(forKey: "rete.casi") as? [[String: Any]] {
        // gruppo condiviso vuoto: i casi presi dal server dal widget stesso
        elenco = e
        daCache = true
    }
    if elenco.isEmpty { return StatoDetective(date: data, casi: [], lingua: lingua) }
    let quanti = famiglia == .systemSmall ? 1 : 3
    let lato = famiglia == .systemLarge ? 520 : 300
    var casi: [CasoWidget] = []
    for (i, x) in elenco.prefix(quanti).enumerated() {
        guard let id = x["id"] as? String else { continue }
        // la prima copertina del grande è più ampia delle altre due
        let l = famiglia == .systemLarge && i > 0 ? 300 : lato
        casi.append(CasoWidget(id: id, titolo: x["titolo"] as? String ?? "", stato: x["stato"] as? String ?? "",
                               copertina: copertina(x["file"] as? String ?? "", lato: l, daCache: daCache)))
    }
    return StatoDetective(date: data, casi: casi, lingua: lingua)
}

private let validoCaso = try? NSRegularExpression(pattern: "^caso-[0-9]+$")
private func idValido(_ id: String) -> Bool {
    validoCaso?.firstMatch(in: id, range: NSRange(id.startIndex..., in: id)) != nil
}

/// Senza gruppo condiviso: i primi 3 casi pronti e le loro copertine, presi dal server e tenuti
/// nella cache del widget. Si richiedono al massimo ogni 12 ore.
private func casiDalServer(_ fine: @escaping () -> Void) {
    if let quando = memoriaWidget.object(forKey: "rete.casi.quando") as? Date, Date().timeIntervalSince(quando) < 43_200,
       memoriaWidget.array(forKey: "rete.casi") != nil {
        return fine()
    }
    scarica("/api/casi") { dati in
        guard let dati = dati,
              let j = try? JSONSerialization.jsonObject(with: dati) as? [String: Any],
              let tutti = j["casi"] as? [[String: Any]]
        else { return fine() }
        var scelti: [(String, String)] = []
        for x in tutti {
            guard let id = x["id"] as? String, idValido(id), !scelti.contains(where: { $0.0 == id }) else { continue }
            scelti.append((id, (x["titolo"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)))
            if scelti.count == 3 { break }
        }
        let cartella = cartellaCache()
        let gruppoAttesa = DispatchGroup()
        for (id, _) in scelti {
            guard let f = cartella?.appendingPathComponent("\(id).img") else { continue }
            gruppoAttesa.enter()
            scarica("/api/casi/img/\(id)/copertina") { img in
                if let img = img, !img.isEmpty { try? img.write(to: f, options: .atomic) }
                gruppoAttesa.leave()
            }
        }
        gruppoAttesa.notify(queue: .global()) {
            // via le copertine dei casi che non sono più tra i 3
            if let c = cartella, let files = try? FileManager.default.contentsOfDirectory(atPath: c.path) {
                let tenuti = Set(scelti.map { "\($0.0).img" })
                for f in files where !tenuti.contains(f) { try? FileManager.default.removeItem(at: c.appendingPathComponent(f)) }
            }
            let voci: [[String: Any]] = scelti.map { (id, titolo) in
                let esiste = cartella.map { FileManager.default.fileExists(atPath: $0.appendingPathComponent("\(id).img").path) } ?? false
                return ["id": id, "titolo": titolo, "stato": "", "file": esiste ? "\(id).img" : ""]
            }
            memoriaWidget.set(voci, forKey: "rete.casi")
            memoriaWidget.set(Date(), forKey: "rete.casi.quando")
            fine()
        }
    }
}

private func gruppoHaCasi() -> Bool {
    guard let t = UserDefaults(suiteName: gruppo)?.string(forKey: "casi") else { return false }
    return t.contains("\"id\"")
}

struct FornitoreDetective: TimelineProvider {
    func placeholder(in context: Context) -> StatoDetective { .esempio }

    func getSnapshot(in context: Context, completion: @escaping (StatoDetective) -> Void) {
        let s = leggiDetective(per: Date(), famiglia: context.family)
        completion(context.isPreview && s.casi.isEmpty ? .esempio : s)
    }

    // Con il gruppo condiviso il widget cambia solo quando l'app gli dice che i casi sono cambiati.
    // Senza, chiede i casi al server da solo e si rinnova ogni 12 ore.
    func getTimeline(in context: Context, completion: @escaping (Timeline<StatoDetective>) -> Void) {
        let famiglia = context.family
        if gruppoHaCasi() {
            return completion(Timeline(entries: [leggiDetective(per: Date(), famiglia: famiglia)], policy: .never))
        }
        casiDalServer {
            let s = leggiDetective(per: Date(), famiglia: famiglia)
            let poi = Date().addingTimeInterval(s.casi.isEmpty ? 7_200 : 43_200)
            completion(Timeline(entries: [s], policy: .after(poi)))
        }
    }
}

/// Una copertina: l'immagine del caso (o un libro scuro con la lente) e, se c'è, il nastrino.
struct Copertina: View {
    let caso: CasoWidget
    let lingua: String
    var titolo = true
    var grande = false

    private var nastro: String? {
        switch caso.stato {
        case "corso": return t("inCorso", lingua)
        case "nuovo": return t("nuovo", lingua)
        default: return nil
        }
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottomLeading) {
                if let img = caso.copertina {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                } else {
                    LinearGradient(colors: [notte, inchiostro], startPoint: .top, endPoint: .bottom)
                    Image(systemName: "magnifyingglass").font(.system(size: grande ? 34 : 20, weight: .light))
                        .foregroundColor(oro.opacity(0.7)).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if titolo && !caso.titolo.isEmpty {
                    LinearGradient(colors: [.clear, inchiostro.opacity(0.9)], startPoint: .center, endPoint: .bottom)
                    Text(caso.titolo).font(.system(size: grande ? 15 : 10.5, weight: .semibold, design: .serif))
                        .foregroundColor(oroChiaro).lineLimit(2).minimumScaleFactor(0.85)
                        .padding(.horizontal, grande ? 10 : 5).padding(.bottom, grande ? 9 : 5)
                }
                if let n = nastro {
                    Text(n.uppercased()).font(.system(size: grande ? 9 : 7.5, weight: .bold)).tracking(0.6)
                        .foregroundColor(inchiostro).padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(oro))
                        .padding(grande ? 8 : 4)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: grande ? 12 : 8, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: grande ? 12 : 8, style: .continuous).stroke(oro.opacity(0.35), lineWidth: 0.8))
    }
}

struct VistaDetective: View {
    @Environment(\.widgetFamily) var famiglia
    let s: StatoDetective

    private var intestazione: some View {
        HStack(spacing: 4) {
            Text("ALLUSIVE · \(t("detective", s.lingua).uppercased())").font(.system(size: 10, weight: .semibold)).tracking(1.5)
                .foregroundColor(viola).lineLimit(1)
            Spacer(minLength: 0)
            Image(systemName: "magnifyingglass").font(.system(size: 11, weight: .semibold)).foregroundColor(oro)
        }
    }

    private func libro(_ c: CasoWidget, titolo: Bool = true, grande: Bool = false) -> some View {
        Link(destination: linkCaso(c.id)) {
            Copertina(caso: c, lingua: s.lingua, titolo: titolo, grande: grande)
        }
    }

    var body: some View {
        Group {
            if s.casi.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    intestazione
                    Spacer(minLength: 0)
                    Image(systemName: "books.vertical").font(.system(size: 26, weight: .light)).foregroundColor(oro)
                    Text(t("apri", s.lingua)).font(.system(size: 13, weight: .semibold)).foregroundColor(oroChiaro).lineLimit(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .widgetURL(linkDetective)
            } else if famiglia == .systemSmall {
                // piccolo: una copertina sola, tutto il widget porta a quel caso
                VStack(alignment: .leading, spacing: 5) {
                    intestazione
                    Copertina(caso: s.casi[0], lingua: s.lingua)
                }
                .widgetURL(linkCaso(s.casi[0].id))
            } else if famiglia == .systemLarge {
                // grande: la prima copertina in evidenza, le altre due impilate accanto
                VStack(alignment: .leading, spacing: 8) {
                    intestazione
                    HStack(spacing: 8) {
                        libro(s.casi[0], grande: true)
                        if s.casi.count > 1 {
                            VStack(spacing: 8) {
                                ForEach(s.casi.dropFirst()) { c in libro(c) }
                            }
                            .frame(width: 112)
                        }
                    }
                }
                .widgetURL(linkDetective)
            } else {
                // medio: le tre copertine affiancate
                VStack(alignment: .leading, spacing: 6) {
                    intestazione
                    HStack(spacing: 8) {
                        ForEach(s.casi) { c in libro(c) }
                    }
                }
                .widgetURL(linkDetective)
            }
        }
        .sfondoWidget()
    }
}

struct AllusiveDetective: Widget {
    // deve coincidere con WidgetHome.nomeDetectiveIos nell'app
    let kind = "AllusiveDetective"

    var body: some WidgetConfiguration {
        let l = linguaAttuale()
        return StaticConfiguration(kind: kind, provider: FornitoreDetective()) { s in
            VistaDetective(s: s)
        }
        .configurationDisplayName(t("nomeDet", l))
        .description(t("descDet", l))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// I due widget nella stessa estensione: nella galleria si aggiungono uno sopra l'altro (pila smart).
@main
struct WidgetAllusive: WidgetBundle {
    var body: some Widget {
        AllusiveDaily()
        AllusiveDetective()
    }
}
