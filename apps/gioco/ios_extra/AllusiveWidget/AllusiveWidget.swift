// Widget «Daily» di Allusive per la schermata Home dell'iPhone (proposta F7).
//
// Legge quattro valori che l'app scrive nel gruppo condiviso (home_widget):
// serie, ultimaDaily (aaaa-mm-gg), scudi, tema. Non usa la rete e non si
// aggiorna da solo più di una volta al giorno (a mezzanotte, quando il Daily
// cambia): così non pesa sulla batteria e non scalda il telefono.
// Toccandolo si apre affinity://daily, che porta alla partita del Daily.
import SwiftUI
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

struct StatoDaily: TimelineEntry {
    let date: Date
    let fatto: Bool      // Daily di oggi già giocato
    let serie: Int       // serie viva (0 se persa o mai iniziata)
    let tema: String
    let conDati: Bool    // false se il gruppo condiviso non è leggibile

    static let esempio = StatoDaily(date: Date(), fatto: false, serie: 7, tema: "🚀 Settimana dello spazio", conDati: true)
}

private func giorno(_ d: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}

private func leggi(per data: Date) -> StatoDaily {
    guard let d = UserDefaults(suiteName: gruppo), d.object(forKey: "serie") != nil else {
        return StatoDaily(date: data, fatto: false, serie: 0, tema: "", conDati: false)
    }
    let serie = d.integer(forKey: "serie")
    let scudi = d.integer(forKey: "scudi")
    let ultima = d.string(forKey: "ultimaDaily") ?? ""
    let tema = d.string(forKey: "tema") ?? ""
    let oggi = giorno(data)
    if ultima == oggi {
        return StatoDaily(date: data, fatto: true, serie: serie, tema: tema, conDati: true)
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
    return StatoDaily(date: data, fatto: false, serie: viva, tema: tema, conDati: true)
}

struct Fornitore: TimelineProvider {
    func placeholder(in context: Context) -> StatoDaily { .esempio }

    func getSnapshot(in context: Context, completion: @escaping (StatoDaily) -> Void) {
        completion(context.isPreview ? .esempio : leggi(per: Date()))
    }

    // Due momenti soli: adesso e la prossima mezzanotte. Poi iOS chiede una nuova
    // linea temporale; l'app la rinnova solo quando cambia qualcosa.
    func getTimeline(in context: Context, completion: @escaping (Timeline<StatoDaily>) -> Void) {
        let ora = Date()
        let mezzanotte = Calendar.current.startOfDay(for: ora.addingTimeInterval(86_400)).addingTimeInterval(5)
        completion(Timeline(entries: [leggi(per: ora), leggi(per: mezzanotte)], policy: .after(mezzanotte)))
    }
}

private let inchiostro = Color(red: 0x09 / 255, green: 0x09 / 255, blue: 0x1A / 255)
private let notte = Color(red: 0x1C / 255, green: 0x15 / 255, blue: 0x3A / 255)
private let oro = Color(red: 0xE9 / 255, green: 0xC8 / 255, blue: 0x8D / 255)
private let oroChiaro = Color(red: 0xFF / 255, green: 0xF0 / 255, blue: 0xC7 / 255)
private let viola = Color(red: 0xA2 / 255, green: 0x8B / 255, blue: 0xFF / 255)

struct VistaDaily: View {
    @Environment(\.widgetFamily) var famiglia
    let s: StatoDaily

    private var stato: String {
        if !s.conDati { return "Tocca per giocare" }
        return s.fatto ? "Fatto ✓ Torna domani" : "Da giocare oggi"
    }

    private var serieTesto: String {
        if s.serie == 0 { return s.fatto || !s.conDati ? "" : "Inizia una serie" }
        return s.serie == 1 ? "1 giorno di fila" : "\(s.serie) giorni di fila"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text("ALLUSIVE").font(.system(size: 10, weight: .semibold)).tracking(1.5).foregroundColor(viola)
                Spacer(minLength: 0)
                if s.fatto { Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundColor(oro) }
            }
            Text("Daily").font(.system(size: famiglia == .systemSmall ? 24 : 26, weight: .bold, design: .serif)).foregroundColor(oroChiaro)
            if famiglia != .systemSmall && !s.tema.isEmpty {
                Text(s.tema).font(.system(size: 12)).foregroundColor(oroChiaro.opacity(0.75)).lineLimit(1)
            }
            Spacer(minLength: 0)
            if s.serie > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("🔥").font(.system(size: 15))
                    Text("\(s.serie)").font(.system(size: 22, weight: .bold, design: .rounded)).foregroundColor(oro)
                    Text(s.serie == 1 ? "giorno" : "giorni").font(.system(size: 11)).foregroundColor(oroChiaro.opacity(0.7))
                }
            } else if !serieTesto.isEmpty {
                Text(serieTesto).font(.system(size: 12)).foregroundColor(oroChiaro.opacity(0.7))
            }
            Text(stato).font(.system(size: 12, weight: .semibold)).foregroundColor(s.fatto ? oroChiaro.opacity(0.6) : oro).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(linkDaily)
        .sfondoWidget()
    }
}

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

@main
struct AllusiveDaily: Widget {
    // deve coincidere con WidgetHome.nomeIos nell'app
    let kind = "AllusiveDaily"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Fornitore()) { s in
            VistaDaily(s: s)
        }
        .configurationDisplayName("Daily di Allusive")
        .description("Il Daily di oggi e la tua serie. Toccalo per giocare.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
