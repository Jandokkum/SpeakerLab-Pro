import SwiftUI
import AppKit
import Charts
import UniformTypeIdentifiers

private enum SpeakerLabSection: String, CaseIterable, Identifiable {
    case overview = "Overzicht"
    case driver = "Luidspreker"
    case branches = "Units"
    case enclosure = "Kast & poort"
    case crossover = "Wisselfilter"
    case graphs = "Grafieken"
    case measurements = "Metingen"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .driver: return "speaker.wave.2"
        case .branches: return "speaker.3"
        case .enclosure: return "shippingbox"
        case .crossover: return "point.3.connected.trianglepath.dotted"
        case .graphs: return "chart.xyaxis.line"
        case .measurements: return "waveform.path.ecg"
        }
    }
}

struct MainView: View {
    @State private var selectedSection: SpeakerLabSection = .overview
    @State private var project = SpeakerProject()
    @State private var impedance = 8.0
    @State private var status = "Klaar"
    @State private var responseMeasurements: [MeasurementPoint] = []
    @State private var impedanceMeasurements: [MeasurementPoint] = []
    @State private var importedFileName = ""

    private var sealed: (volume: Double, fc: Double, f3: Double)? {
        SpeakerMath.sealed(driver: project.branches[0].driver, qtc: project.targetQtc)
    }
    private var port: Double? {
        SpeakerMath.portLength(volumeLitres: project.volume, tuningHz: project.tuning, diameterCm: project.portDiameter)
    }
    private var crossoverSimulation: (branches: [ProjectBranchSimulation], combined: [MeasurementPoint], impedance: [MeasurementPoint], error: String?) {
        let frequencies = (0..<241).map { index in 20.0 * pow(1000.0, Double(index) / 240.0) }
        do {
            let result = try ProjectCrossoverAdapter.simulate(project, frequencies: frequencies)
            return (result.branches, result.combinedResponse, result.inputImpedance, nil)
        } catch {
            return ([], [], [], error.localizedDescription)
        }
    }

    private var simulatedResponse: [MeasurementPoint] {
        guard project.boxType == "Gesloten", let result = sealed else { return [] }
        return (0..<121).compactMap { index in
            let frequency = 20.0 * pow(1000.0, Double(index) / 120.0)
            let ratio = frequency / result.fc
            let numerator = ratio * ratio
            let denominator = sqrt(pow(1 - ratio * ratio, 2) + pow(ratio / project.targetQtc, 2))
            guard denominator > 0 else { return nil }
            let db = 20 * log10(numerator / denominator)
            return MeasurementPoint(frequency: frequency, value: db)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 218)
            Rectangle().fill(Color(red: 0.15, green: 0.22, blue: 0.34)).frame(width: 1)
            VStack(spacing: 0) {
                topBar
                Rectangle().fill(Color(red: 0.15, green: 0.22, blue: 0.34)).frame(height: 1)
                detailContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack {
                    Circle().fill(Color(red: 0.06, green: 0.72, blue: 0.58)).frame(width: 7, height: 7)
                    Text(status).font(.caption).foregroundStyle(Color(red: 0.62, green: 0.69, blue: 0.80))
                    Spacer()
                    Text("SpeakerLab Pro · macOS").font(.caption2).foregroundStyle(Color(red: 0.40, green: 0.49, blue: 0.62))
                }
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(Color(red: 0.055, green: 0.085, blue: 0.14))
            }
        }
        .background(Color(red: 0.043, green: 0.067, blue: 0.11))
        .preferredColorScheme(.dark)
        .frame(minWidth: 1050, minHeight: 700)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9).fill(Color(red: 0.02, green: 0.48, blue: 0.68))
                    Image(systemName: "speaker.wave.3.fill").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                }.frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SpeakerLab Pro").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    Text("LOUDSPEAKER DESIGN").font(.system(size: 8, weight: .bold)).tracking(1.1).foregroundStyle(Color(red: 0.34, green: 0.72, blue: 0.85))
                }
            }
            .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 24)

            Text("PROJECT").font(.system(size: 9, weight: .bold)).tracking(1.4)
                .foregroundStyle(Color(red: 0.43, green: 0.52, blue: 0.65))
                .padding(.horizontal, 17).padding(.bottom, 8)
            VStack(spacing: 4) {
                ForEach([SpeakerLabSection.overview, .driver, .branches, .enclosure, .crossover, .graphs, .measurements]) { section in
                    sidebarItem(section)
                }
            }
            Spacer(minLength: 20)
            VStack(alignment: .leading, spacing: 7) {
                Text("ACTIEF PROJECT").font(.system(size: 9, weight: .bold)).tracking(1.2)
                    .foregroundStyle(Color(red: 0.43, green: 0.52, blue: 0.65))
                Text(project.name).font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(red: 0.78, green: 0.84, blue: 0.92)).lineLimit(2)
                Text("\(project.branches.count) luidsprekerunit(s)")
                    .font(.system(size: 10)).foregroundStyle(Color(red: 0.42, green: 0.53, blue: 0.67))
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(red: 0.075, green: 0.11, blue: 0.18))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(12)
        }
        .frame(maxHeight: .infinity)
        .background(Color(red: 0.055, green: 0.085, blue: 0.14))
    }

    private func sidebarItem(_ section: SpeakerLabSection) -> some View {
        Button {
            selectedSection = section
        } label: {
            HStack(spacing: 11) {
                Image(systemName: section.symbol).font(.system(size: 14, weight: .medium)).frame(width: 18)
                Text(section.rawValue).font(.system(size: 12, weight: selectedSection == section ? .semibold : .medium))
                Spacer()
                if selectedSection == section {
                    RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.20, green: 0.75, blue: 0.91)).frame(width: 3, height: 18)
                }
            }
            .foregroundStyle(selectedSection == section ? Color.white : Color(red: 0.62, green: 0.69, blue: 0.80))
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(selectedSection == section ? Color(red: 0.09, green: 0.22, blue: 0.34) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 9)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(selectedSection.rawValue).font(.system(size: 19, weight: .semibold)).foregroundStyle(.white)
                Text(project.name).font(.system(size: 10)).foregroundStyle(Color(red: 0.55, green: 0.64, blue: 0.76))
            }
            Spacer()
            Button(action: openProject) {
                Label("Openen", systemImage: "folder").font(.system(size: 11, weight: .medium))
            }.buttonStyle(.bordered).tint(Color(red: 0.22, green: 0.40, blue: 0.55))
            Button(action: saveProject) {
                Label("Opslaan", systemImage: "square.and.arrow.down").font(.system(size: 11, weight: .semibold))
            }.buttonStyle(.borderedProminent).tint(Color(red: 0.02, green: 0.48, blue: 0.68)).keyboardShortcut("s")
        }
        .padding(.horizontal, 20).padding(.vertical, 14)
        .background(Color(red: 0.065, green: 0.10, blue: 0.16))
    }

    @ViewBuilder
    private var detailContent: some View {
        switch selectedSection {
        case .overview: overviewView
        case .driver: driverTab
        case .branches: branchesTab
        case .enclosure: enclosureTab
        case .crossover: crossoverTab
        case .graphs: graphsTab
        case .measurements: measurementsTab
        }
    }

    private var overviewView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    overviewMetric("LUIDSPREKERUNITS", value: "\(project.branches.count)", symbol: "speaker.3")
                    overviewMetric("FILTERCOMPONENTEN", value: "\(project.branches.reduce(0) { $0 + $1.parts.count })", symbol: "point.3.connected.trianglepath.dotted")
                    overviewMetric("KASTVOLUME", value: String(format: "%.1f L", project.volume), symbol: "shippingbox")
                    overviewMetric("AFSTEMMING", value: String(format: "%.1f Hz", project.tuning), symbol: "waveform")
                }
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeading("Projectinstellingen", subtitle: "Basisgegevens en huidige configuratie")
                        TextField("Projectnaam", text: $project.name)
                            .textFieldStyle(.roundedBorder)
                        HStack {
                            Text("Behuizing").foregroundStyle(.secondary)
                            Spacer()
                            Text(project.boxType).fontWeight(.semibold)
                        }.font(.system(size: 12))
                        HStack {
                            Text("Primaire unit").foregroundStyle(.secondary)
                            Spacer()
                            Text(project.branches.first?.driver.name ?? "Geen unit").fontWeight(.semibold)
                        }.font(.system(size: 12))
                        Button("Luidsprekergegevens aanpassen") { selectedSection = .driver }
                            .buttonStyle(.bordered).tint(Color.cyan)
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.075, green: 0.11, blue: 0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeading("Snel naar", subtitle: "Veelgebruikte onderdelen")
                        quickAction("Kast & poort", symbol: "shippingbox") { selectedSection = .enclosure }
                        quickAction("Wisselfilter", symbol: "point.3.connected.trianglepath.dotted") { selectedSection = .crossover }
                        quickAction("Grafieken bekijken", symbol: "chart.xyaxis.line") { selectedSection = .graphs }
                        quickAction("Meetgegevens importeren", symbol: "waveform.path.ecg") { selectedSection = .measurements }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.075, green: 0.11, blue: 0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeading("Frequentierespons", subtitle: "Berekende som van de actieve filtertakken")
                    if !crossoverSimulation.combined.isEmpty {
                        Chart {
                            ForEach(crossoverSimulation.combined) { point in
                                LineMark(x: .value("Frequentie", point.frequency), y: .value("SPL", point.value))
                                    .foregroundStyle(Color(red: 0.20, green: 0.75, blue: 0.91))
                                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                            }
                        }
                        .chartXScale(type: .log)
                        .chartXAxisLabel("Frequentie (Hz)")
                        .chartYAxisLabel("Relatief SPL (dB)")
                        .frame(height: 230)
                        .padding(12)
                        .background(Color(red: 0.045, green: 0.07, blue: 0.115))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        Text(crossoverSimulation.error ?? "Nog geen respons beschikbaar.")
                            .foregroundStyle(.secondary).padding(.vertical, 28)
                    }
                }
                .padding(16).background(Color(red: 0.075, green: 0.11, blue: 0.18))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(20)
        }
        .background(Color(red: 0.043, green: 0.067, blue: 0.11))
    }

    private func overviewMetric(_ title: String, value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: symbol).foregroundStyle(Color(red: 0.20, green: 0.75, blue: 0.91))
            Text(title).font(.system(size: 8, weight: .bold)).tracking(0.7)
                .foregroundStyle(Color(red: 0.55, green: 0.64, blue: 0.76))
            Text(value).font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(.white)
        }
        .padding(13).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.075, green: 0.11, blue: 0.18))
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }

    private func sectionHeading(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
            Text(subtitle).font(.system(size: 10)).foregroundStyle(Color(red: 0.55, green: 0.64, blue: 0.76))
        }
    }

    private func quickAction(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: symbol).foregroundStyle(Color(red: 0.20, green: 0.75, blue: 0.91)).frame(width: 18)
                Text(title).font(.system(size: 11, weight: .medium))
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
            }
            .padding(.vertical, 7)
        }.buttonStyle(.plain)
    }

    private var driverTab: some View {
        Form {
            Section("Project") {
                TextField("Projectnaam", text: $project.name)
                TextField("Naam luidsprekerunit", text: $project.branches[0].driver.name)
            }
            Section("Thiele/Small-parameters") {
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
                    GridRow { numberField("Fs (Hz)", value: $project.branches[0].driver.fs); numberField("Qts", value: $project.branches[0].driver.qts) }
                    GridRow { numberField("Qes", value: $project.branches[0].driver.qes); numberField("Qms", value: $project.branches[0].driver.qms) }
                    GridRow { numberField("Vas (liter)", value: $project.branches[0].driver.vas); numberField("Re (Ω)", value: $project.branches[0].driver.re) }
                    GridRow { numberField("Le (mH)", value: $project.branches[0].driver.le); numberField("Sd (cm²)", value: $project.branches[0].driver.sd) }
                    GridRow { numberField("Gevoeligheid (dB/2,83V/1m)", value: $project.branches[0].driver.sensitivity); numberField("Akoestische offset (mm)", value: $project.branches[0].driver.acousticOffset) }
                    GridRow {
                        resultRow("Qts uit Qes/Qms", String(format: "%.3f", project.branches[0].driver.qes * project.branches[0].driver.qms / max(project.branches[0].driver.qes + project.branches[0].driver.qms, 0.000001)))
                        Spacer()
                    }
                }
            }
            Section("Ingevoerde gegevens") {
                Text("De parameters worden in het projectbestand opgeslagen. Meetcurves kunnen via het tabblad Metingen worden ingelezen en in Grafieken worden getoond.")
                    .foregroundStyle(.secondary)
            }
        }.formStyle(.grouped).padding()
    }

    private var enclosureTab: some View {
        Form {
            Section("Type behuizing") {
                Picker("Uitvoering", selection: $project.boxType) {
                    Text("Vrije lucht").tag("Vrije lucht")
                    Text("Gesloten").tag("Gesloten")
                    Text("Basreflex").tag("Basreflex")
                }.pickerStyle(.segmented)
            }
            if project.boxType == "Basreflex" {
                Section("Basreflex") {
                    Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
                        GridRow { numberField("Netto volume (liter)", value: $project.volume); numberField("Afstemming Fb (Hz)", value: $project.tuning) }
                        GridRow { numberField("Poortdiameter (cm)", value: $project.portDiameter); Spacer() }
                    }
                    Text("Verliesfactoren (Q):") .font(.subheadline.bold())
                    Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
                        GridRow { numberField("QL · lekkage", value: $project.lossQL); numberField("Qa · absorptie", value: $project.lossQA) }
                        GridRow { numberField("Qp · poort", value: $project.lossQP); Spacer() }
                    }
                    resultRow("Berekende poortlengte", port.map { String(format: "%.1f cm", $0) } ?? "Controleer invoer")
                    if let p = port, p <= 0 {
                        Text("Let op: berekende poortlengte is niet positief. Kies een grotere kast of andere afstemming/poortdiameter.").foregroundStyle(.orange)
                    }
                }
            } else if project.boxType == "Gesloten" {
                Section("Gesloten behuizing") {
                    numberField("Doel-Qtc", value: $project.targetQtc)
                    if let r = sealed {
                        resultRow("Advies kastvolume", String(format: "%.1f liter", r.volume))
                        resultRow("Systeemresonantie Fc", String(format: "%.1f Hz", r.fc))
                        resultRow("Geschatte F3", String(format: "%.1f Hz", r.f3))
                    } else {
                        Text("Vul geldige T/S-waarden in; Qtc moet groter zijn dan Qts.").foregroundStyle(.orange)
                    }
                }
            }
            if project.boxType == "Vrije lucht" {
                Section("Vrije-luchtmeting") {
                    Text("Er wordt geen kastbelasting toegepast. Gebruik deze instelling voor een vrijelucht-driveranalyse of om een simulatie met een meting zonder kast te vergelijken.")
                        .foregroundStyle(.secondary)
                }
            }
            Section("Rekenmodel en grenzen") {
                Text("De kastbelasting is nu gekoppeld aan de elektrische driverimpedantie en de akoestische frequentierespons. Gesloten kasten gebruiken de kastcompliantie; basreflexkasten gebruiken kastcompliantie, poortmassa en instelbare verliesfactoren QL, Qa en Qp.")
                    .foregroundStyle(.secondary)
                Text("Dit is een lineair klein-signaal lumped-parameter model. Poortafstraling wordt als volume-snelheid benaderd. Gemeenschappelijke luchtvolumes van meerdere drivers, poortcompressie, turbulentie, niet-lineaire verliezen, baffle-diffractie en directiviteit zijn nog niet gemodelleerd.")
                    .foregroundStyle(.secondary)
            }
        }.formStyle(.grouped).padding()
    }

    private var crossoverTab: some View {
        Form {
            Section("Meerwegsysteem") {
                resultRow("Aantal luidsprekerunits", "\(project.branches.count)")
                resultRow("Aantal filtercomponenten", "\(project.branches.reduce(0) { $0 + $1.parts.count })")
                Text("Elke unit heeft een eigen filtertak. Alle takken worden samen op één versterkeringang aangesloten en elektrisch gezamenlijk doorgerekend.")
                    .foregroundStyle(.secondary)
            }
            Section("Filtertopologie") {
                Text("De componentenlijst bepaalt de laddertopologie: seriecomponenten voeren door naar een volgende knoop; parallelcomponenten worden vanaf de op dat moment bereikte knoop naar massa aangesloten.")
                    .foregroundStyle(.secondary)
                Text("Voorbeeld: tweeter — condensator in serie en spoel parallel; woofer — spoel in serie en condensator parallel.")
                    .font(.callout)
            }
            Section("Berekeningsstatus") {
                if let error = crossoverSimulation.error {
                    Text(error).foregroundStyle(.orange)
                } else {
                    resultRow("Netwerk", "Actief · \(crossoverSimulation.branches.count) takken")
                    resultRow("Frequentiepunten", "\(crossoverSimulation.combined.count)")
                    resultRow("Ingangsimpedantie", "\(crossoverSimulation.impedance.count) punten")
                }
            }
        }.formStyle(.grouped).padding()
    }

    private var branchesTab: some View {
        Form {
            Section("Luidsprekerunits en filtertakken") {
                Text("Voeg hier elke fysieke driver afzonderlijk toe. Elke unit heeft eigen T/S-gegevens, akoestische offset, polariteit, wisselfrequentie en filtercomponenten.")
                    .foregroundStyle(.secondary)
            }
            ForEach($project.branches) { $branch in
                Section {
                    TextField("Naam unit", text: $branch.driver.name)
                    numberField("Doel-wisselfrequentie (Hz)", value: $branch.crossoverHz)
                    Picker("Filterfunctie", selection: $branch.filterTarget) {
                        ForEach(FilterTarget.allCases) { target in Text(target.rawValue).tag(target.rawValue) }
                    }
                    Picker("Filterorde", selection: $branch.filterOrder) {
                        Text("1e orde").tag(1)
                        Text("2e orde").tag(2)
                        Text("3e orde").tag(3)
                        Text("4e orde").tag(4)
                    }
                    .onChange(of: branch.filterOrder) { newOrder in
                        if newOrder != 2 {
                            branch.filterAlignment = FilterAlignment.butterworth.rawValue
                        }
                    }
                    Picker("Karakteristiek", selection: $branch.filterAlignment) {
                        ForEach(FilterAlignment.allCases) { alignment in Text(alignment.rawValue).tag(alignment.rawValue) }
                    }
                    HStack {
                        Button("Bereken en vervang componenten") { generateFilter(for: branch.id) }
                        Text("Gebaseerd op Re = \(String(format: "%.2f", branch.driver.re)) Ω")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Let op: berekenen vervangt de bestaande componenten in deze tak. De 3e- en 4e-orde Butterworth-waarden zijn ladderprototypes voor een ideale spanningsbron en een resistieve belasting Re. De 2e-orde Linkwitz-Riley is een elektrisch startprototype. Werkelijke akoestische uitlijning vereist gemeten impedantie- en SPL-curves, inclusief baffle en fase. De componenten worden daarna met de netwerksolver doorgerekend.")
                        .font(.caption).foregroundStyle(.secondary)
                    Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                        GridRow { numberField("Fs (Hz)", value: $branch.driver.fs); numberField("Qts", value: $branch.driver.qts) }
                        GridRow { numberField("Qes", value: $branch.driver.qes); numberField("Qms", value: $branch.driver.qms) }
                        GridRow { numberField("Vas (liter)", value: $branch.driver.vas); numberField("Re (Ω)", value: $branch.driver.re) }
                        GridRow { numberField("Le (mH)", value: $branch.driver.le); numberField("Sd (cm²)", value: $branch.driver.sd) }
                        GridRow { numberField("Gevoeligheid (dB)", value: $branch.driver.sensitivity); numberField("Offset (mm)", value: $branch.driver.acousticOffset) }
                    }
                    Picker("Polariteit", selection: $branch.driver.polarity) {
                        Text("Normaal (+)").tag(1)
                        Text("Omgekeerd (−)").tag(-1)
                    }
                    Divider()
                    Text("Filtercomponenten").font(.headline)
                    ForEach($branch.parts) { $part in
                        HStack {
                            TextField("Type", text: $part.kind).frame(minWidth: 100)
                            TextField("Waarde", value: $part.value, format: .number).frame(width: 90)
                            TextField("Eenheid", text: $part.unit).frame(width: 70)
                            Picker("Aansluiting", selection: $part.connection) {
                                Text("Serie").tag("Serie")
                                Text("Parallel").tag("Parallel")
                            }.frame(width: 110)
                            Button(role: .destructive) {
                                branch.parts.removeAll { $0.id == part.id }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    HStack {
                        Button("Condensator") { branch.parts.append(CrossoverPart(kind: "Condensator", value: 10, unit: "µF")) }
                        Button("Spoel") { branch.parts.append(CrossoverPart(kind: "Spoel", value: 0.5, unit: "mH")) }
                        Button("Weerstand") { branch.parts.append(CrossoverPart(kind: "Weerstand", value: 1, unit: "Ω")) }
                    }
                    FilterSchematicView(parts: branch.parts)
                        .frame(maxWidth: .infinity, minHeight: 112)
                    if project.branches.count > 1 {
                        Button("Verwijder deze unit", role: .destructive) {
                            project.branches.removeAll { $0.id == branch.id }
                        }
                    }
                } header: {
                    Text(branch.driver.name.isEmpty ? "Nieuwe unit" : branch.driver.name)
                }
            }
            Section {
                Button {
                    var driver = Driver()
                    driver.name = "Nieuwe unit \(project.branches.count + 1)"
                    project.branches.append(ProjectDriverBranch(driver: driver, crossoverHz: 2500, parts: []))
                } label: {
                    Label("Luidsprekerunit toevoegen", systemImage: "plus.circle")
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private var graphsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Group {
                    Text("Frequentierespons").font(.title2.bold())
                    Text("De dunne afzonderlijke curves tonen de elektrische filteroverdracht en driverbijdrage per unit. De gezamenlijke curve is de complexe akoestische som, inclusief ingestelde polariteit en akoestische offset.")
                        .font(.callout).foregroundStyle(.secondary)
                    if !crossoverSimulation.combined.isEmpty {
                        Chart {
                            ForEach(crossoverSimulation.branches, id: \.branchID) { branch in
                                ForEach(branch.response) { point in
                                    LineMark(x: .value("Frequentie", point.frequency),
                                             y: .value("Niveau", point.value),
                                             series: .value("Reeks", "\(branch.driverName) · \(branch.branchID.uuidString.prefix(4))"))
                                }
                            }
                            ForEach(crossoverSimulation.combined) { point in
                                LineMark(x: .value("Frequentie", point.frequency),
                                         y: .value("Niveau", point.value),
                                         series: .value("Reeks", "Totaal"))
                                .lineStyle(StrokeStyle(lineWidth: 3))
                            }
                            ForEach(responseMeasurements) { point in
                                LineMark(x: .value("Frequentie", point.frequency),
                                         y: .value("Niveau", point.value),
                                         series: .value("Reeks", "Meting"))
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 3]))
                            }
                        }
                        .chartXScale(type: .log)
                        .chartXAxisLabel("Frequentie (Hz, log)")
                        .chartYAxisLabel("Relatief SPL (dB)")
                        .chartLegend(position: .bottom)
                        .frame(minHeight: 340)
                    } else {
                        Text(crossoverSimulation.error ?? "Geen berekende curve.")
                            .foregroundStyle(.orange)
                    }
                }
                Divider()
                Group {
                    Text("Systeemingangsimpedantie").font(.title2.bold())
                    if !crossoverSimulation.impedance.isEmpty {
                        Chart {
                            ForEach(crossoverSimulation.impedance) { point in
                                LineMark(x: .value("Frequentie", point.frequency),
                                         y: .value("Impedantie", point.value))
                            }
                            ForEach(impedanceMeasurements) { point in
                                LineMark(x: .value("Frequentie", point.frequency),
                                         y: .value("Impedantie", point.value),
                                         series: .value("Reeks", "Meting"))
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 3]))
                            }
                        }
                        .chartXScale(type: .log)
                        .chartXAxisLabel("Frequentie (Hz, log)")
                        .chartYAxisLabel("Ingangsimpedantie (Ω)")
                        .chartLegend(position: .bottom)
                        .frame(minHeight: 260)
                    } else {
                        Text("Impedantiecurve niet beschikbaar.")
                            .foregroundStyle(.secondary)
                    }
                }
                Text("Modelgrenzen: kastbelasting en basreflexpoort zijn nu in de kleine-signaal impedantie en akoestische respons opgenomen. Meerdere drivers krijgen momenteel ieder een afzonderlijk gemodelleerd kastvolume; een gekoppelde gemeenschappelijke kastkamer volgt later. Baffle-diffractie, directiviteit, poortcompressie, thermische compressie en niet-lineaire effecten ontbreken nog.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(24)
        }
    }

    private var measurementsTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Meetgegevens importeren").font(.title2.bold())
            Text("Importeer tekstbestanden met minimaal twee kolommen: frequentie (Hz) en SPL (dB) of impedantie (Ω). Komma, puntkomma, tab en spaties als scheidingsteken worden ondersteund. Regels met kopteksten worden overgeslagen.")
                .foregroundStyle(.secondary)
            HStack {
                Button("Importeer SPL-respons…") { importMeasurement(kind: .response) }
                Button("Importeer impedantie…") { importMeasurement(kind: .impedance) }
            }
            if !responseMeasurements.isEmpty || !impedanceMeasurements.isEmpty {
                Grid(alignment: .leading) {
                    GridRow {
                        Text("Type").fontWeight(.semibold)
                        Text("Punten").fontWeight(.semibold)
                    }
                    if !responseMeasurements.isEmpty {
                        GridRow { Text("SPL-respons"); Text("\(responseMeasurements.count)") }
                    }
                    if !impedanceMeasurements.isEmpty {
                        GridRow { Text("Impedantie"); Text("\(impedanceMeasurements.count)") }
                    }
                }
                .padding(12)
                .background(.quaternary.opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                Text("Bestand: \(importedFileName)").font(.caption).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "waveform.path").font(.system(size: 34)).foregroundStyle(.secondary)
                    Text("Nog geen meetbestand").font(.headline)
                    Text("Kies een ASCII-, CSV- of tekstbestand. De SPL-curve verschijnt vervolgens in Grafieken.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 150)
            }
            Spacer()
        }.padding(24)
    }

    private func generateFilter(for branchID: UUID) {
        guard let index = project.branches.firstIndex(where: { $0.id == branchID }) else { return }
        let branch = project.branches[index]
        guard let target = FilterTarget(rawValue: branch.filterTarget),
              let alignment = FilterAlignment(rawValue: branch.filterAlignment) else {
            status = "Ongeldige filterinstelling"
            return
        }
        do {
            let design = try FilterSynthesis.design(
                target: target,
                order: branch.filterOrder,
                alignment: alignment,
                frequencyHz: branch.crossoverHz,
                impedanceOhms: branch.driver.re
            )
            project.branches[index].parts = design.parts
            status = "Startwaarden berekend · componentenlijst vervangen · " + design.description
        } catch {
            status = error.localizedDescription
        }
    }

    private func numberField(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title).frame(width: 190, alignment: .leading)
            TextField(title, value: value, format: .number.precision(.fractionLength(0...4)))
                .textFieldStyle(.roundedBorder).frame(width: 130)
        }
    }

    private func resultRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).monospacedDigit().fontWeight(.semibold)
        }
    }

    private func saveProject() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "SpeakerProject.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            if let primary = project.branches.first {
                project.driver = primary.driver
                project.parts = primary.parts
                project.crossover = primary.crossoverHz
            }
            project.responseMeasurements = responseMeasurements.map {
                SavedMeasurementPoint(frequency: $0.frequency, value: $0.value, phaseDegrees: $0.phaseDegrees)
            }
            project.impedanceMeasurements = impedanceMeasurements.map {
                SavedMeasurementPoint(frequency: $0.frequency, value: $0.value, phaseDegrees: $0.phaseDegrees)
            }
            let data = try JSONEncoder.pretty.encode(project)
            try data.write(to: url)
            status = "Project opgeslagen: \(url.lastPathComponent)"
        } catch {
            status = "Opslaan mislukt: \(error.localizedDescription)"
        }
    }

    private func openProject() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            project = try JSONDecoder().decode(SpeakerProject.self, from: Data(contentsOf: url))
            if project.branches.isEmpty {
                project.branches = [ProjectDriverBranch(driver: project.driver, crossoverHz: project.crossover, parts: project.parts)]
            }
            project.driver = project.branches[0].driver
            project.parts = project.branches[0].parts
            responseMeasurements = project.responseMeasurements.map {
                MeasurementPoint(frequency: $0.frequency, value: $0.value, phaseDegrees: $0.phaseDegrees)
            }
            impedanceMeasurements = project.impedanceMeasurements.map {
                MeasurementPoint(frequency: $0.frequency, value: $0.value, phaseDegrees: $0.phaseDegrees)
            }
            importedFileName = "Meetgegevens uit project"
            status = "Project geopend: \\(url.lastPathComponent) · \\(responseMeasurements.count) SPL- en \\(impedanceMeasurements.count) impedantiemeetpunten"
        } catch {
            status = "Openen mislukt: \(error.localizedDescription)"
        }
    }

    private enum MeasurementKind { case response, impedance }

    private func importMeasurement(kind: MeasurementKind) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.plainText, .commaSeparatedText, .tabSeparatedText]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let contents = try String(contentsOf: url, encoding: .utf8)
            let parsed = MeasurementTextParser.parse(
                contents,
                kind: kind == .response ? .frequencyResponse : .impedance
            )
            let points = parsed.map {
                MeasurementPoint(frequency: $0.frequencyHz, value: $0.magnitude, phaseDegrees: $0.phaseDegrees)
            }
            guard points.count >= 2 else {
                status = "Geen bruikbare meetpunten gevonden. Verwacht minimaal twee numerieke kolommen."
                return
            }
            switch kind {
            case .response:
                responseMeasurements = points
                project.responseMeasurements = points.map {
                    SavedMeasurementPoint(frequency: $0.frequency, value: $0.value, phaseDegrees: $0.phaseDegrees)
                }
            case .impedance:
                impedanceMeasurements = points
                project.impedanceMeasurements = points.map {
                    SavedMeasurementPoint(frequency: $0.frequency, value: $0.value, phaseDegrees: $0.phaseDegrees)
                }
            }
            importedFileName = url.lastPathComponent
            status = "\(points.count) meetpunten ingelezen: \(url.lastPathComponent)"
        } catch {
            status = "Import mislukt: \(error.localizedDescription)"
        }
    }
}

enum MeasurementParser {
    static func parse(_ text: String) -> [MeasurementPoint] {
        text.split(whereSeparator: \.isNewline).compactMap { rawLine in
            let line = String(rawLine).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, !line.hasPrefix("#"), !line.hasPrefix("*") else { return nil }
            let fields: [Substring]
            if line.contains(";") {
                fields = line.split(separator: ";")
            } else if line.contains("\t") {
                fields = line.split(separator: "\t")
            } else if line.contains(",") {
                fields = line.split(separator: ",")
            } else {
                fields = line.split(whereSeparator: { $0.isWhitespace })
            }
            guard fields.count >= 2,
                  let frequency = number(String(fields[0])),
                  let value = number(String(fields[1])),
                  frequency > 0,
                  frequency.isFinite,
                  value.isFinite else { return nil }
            return MeasurementPoint(frequency: frequency, value: value)
        }.sorted { $0.frequency < $1.frequency }
    }

    private static func number(_ input: String) -> Double? {
        let normalized = input.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}


private struct FilterSchematicView: View {
    let parts: [CrossoverPart]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Schakeling in componentvolgorde").font(.caption.bold())
            HStack(spacing: 5) {
                Text("IN").font(.caption.bold())
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                Text("Driver").font(.caption.bold())
            }
            ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
                HStack(spacing: 8) {
                    Text("\(index + 1).").font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 20, alignment: .trailing)
                    Text(componentLabel(part))
                        .font(.caption2.monospaced())
                        .padding(.horizontal, 7).padding(.vertical, 5)
                        .background((part.connection == "Parallel" ? Color.orange : Color.accentColor).opacity(0.12))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke((part.connection == "Parallel" ? Color.orange : Color.accentColor).opacity(0.45)))
                    Text(part.connection == "Parallel" ? "vanaf huidige knoop ↓ massa" : "in serie → volgende knoop")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            if parts.isEmpty { Text("Geen componenten ingevoerd.").font(.caption).foregroundStyle(.secondary) }
            Text("Parallelcomponenten worden aangesloten op de knoop die op dat moment in de componentenlijst is bereikt.")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func componentLabel(_ part: CrossoverPart) -> String {
        "\(part.kind) \(String(format: "%.3g", part.value)) \(part.unit)"
    }
}
