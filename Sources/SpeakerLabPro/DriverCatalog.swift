import Foundation

enum DriverCatalog {
    static let builtIn: [Driver] = [
        make("SEAS P14RC (H395-08)", fs: 40, vas: 18.9, qts: 0.28, re: 5.7, le: 0.6, sensitivity: 88, sd: 82, xmax: 5.5),
        make("SEAS 25TF (H456-06)", fs: 1300, vas: 0, qts: 0.70, re: 4.8, le: 0.05, sensitivity: 89, sd: 28, xmax: 1.0),
        make("SEAS A26RE4 (H1411-08)", fs: 25, vas: 169, qts: 0.39, re: 6.3, le: 3.8, sensitivity: 89, sd: 350, xmax: 4.0),
        make("SB Acoustics SB17NAC35-8", fs: 34, vas: 26.5, qts: 0.33, re: 5.8, le: 0.24, sensitivity: 88.5, sd: 134, xmax: 5.0),
        make("Dayton Audio RS180P-8", fs: 36, vas: 24.8, qts: 0.35, re: 6.1, le: 0.65, sensitivity: 88, sd: 132, xmax: 6.5),
        make("Scan-Speak 18W/8531G00", fs: 27, vas: 49, qts: 0.25, re: 5.6, le: 0.35, sensitivity: 88.5, sd: 135, xmax: 6.5)
    ]

    private static func make(_ name: String, fs: Double, vas: Double, qts: Double, re: Double, le: Double, sensitivity: Double, sd: Double, xmax: Double) -> Driver {
        var d = Driver()
        d.name = name; d.fs = fs; d.vas = vas; d.qts = qts; d.re = re; d.le = le
        d.sensitivity = sensitivity; d.sd = sd; d.xmax = xmax
        d.qes = qts * 4.0 / (4.0 - qts)
        d.qms = 4.0
        return d
    }

    static func parseDatasheet(_ raw: String, startingFrom current: Driver) -> (driver: Driver, warnings: [String]) {
        var d = current
        let text = raw.replacingOccurrences(of: "\u{00a0}", with: " ").replacingOccurrences(of: ",", with: ".")
        var warnings: [String] = []
        func number(_ patterns: [String], unit: String? = nil, scale: Double = 1) -> Double? {
            for pattern in patterns {
                guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
                      let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                      let range = Range(match.range(at: 1), in: text),
                      let value = Double(text[range]) else { continue }
                var result = value * scale
                if let unit, match.numberOfRanges > 2, let ur = Range(match.range(at: 2), in: text) {
                    let u = text[ur].lowercased()
                    if unit == "vas" {
                        if u.contains("cm") || u == "ml" { result /= 1000 }
                        if u.contains("ft") { result *= 28.3168 }
                    } else if unit == "le", u.contains("uh") || u.contains("µh") { result /= 1000 }
                    else if unit == "sd", u.contains("mm") { result /= 100 }
                    else if unit == "xmax", u == "cm" { result *= 10 }
                    else if unit == "fs", u == "khz" { result *= 1000 }
                }
                return result
            }
            return nil
        }
        if let v = number(["(?:resonance\\s*frequency|free\\s*air\\s*resonance|\\bfs\\b)\\s*[:=\\-]?\\s*([0-9.]+)\\s*(khz|hz)?"]) { d.fs = v }
        if let v = number(["(?:equivalent\\s*(?:air\\s*)?volume|\\bvas\\b)\\s*[:=\\-]?\\s*([0-9.]+)\\s*(cm3|cm³|ml|ft3|ft³|liters|litres|ltr|l)?"], unit: "vas") { d.vas = v }
        if let v = number(["\\bqms\\b\\s*[:=\\-]?\\s*([0-9.]+)"]) { d.qms = v }
        if let v = number(["\\bqes\\b\\s*[:=\\-]?\\s*([0-9.]+)"]) { d.qes = v }
        if let v = number(["\\bqts\\b\\s*[:=\\-]?\\s*([0-9.]+)"]) { d.qts = v }
        else if d.qes > 0 && d.qms > 0 { d.qts = d.qes * d.qms / (d.qes + d.qms); warnings.append("Qts berekend uit Qes en Qms.") }
        if let v = number(["(?:dc\\s*(?:voice\\s*coil\\s*)?resistance|\\bre\\b|\\brdc\\b)\\s*[:=\\-]?\\s*([0-9.]+)"]) { d.re = v }
        if let v = number(["(?:voice\\s*coil\\s*inductance|\\ble\\b)\\s*[:=\\-]?\\s*([0-9.]+)\\s*(uh|µh|mh)?"], unit: "le") { d.le = v }
        if let v = number(["(?:sensitivity|spl|gevoeligheid)\\s*(?:\\([^)]*\\))?\\s*[:=\\-]?\\s*([0-9.]+)\\s*(?:db)?"]) { d.sensitivity = v }
        if let v = number(["(?:effective\\s*piston\\s*area|cone\\s*area|\\bsd\\b)\\s*[:=\\-]?\\s*([0-9.]+)\\s*(mm2|mm²|cm2|cm²)?"], unit: "sd") { d.sd = v }
        if let v = number(["(?:linear\\s*coil\\s*travel|linear\\s*excursion|\\bxmax\\b)\\s*[:=\\-]?\\s*([0-9.]+)\\s*(cm|mm)?"], unit: "xmax") { d.xmax = v }
        if d.fs < 10 || d.fs > 8000 { warnings.append("Controleer Fs: waarde valt buiten het verwachte bereik.") }
        if d.qts < 0.08 || d.qts > 2.5 { warnings.append("Controleer Qts: waarde valt buiten het verwachte bereik.") }
        if d.re < 0.5 || d.re > 32 { warnings.append("Controleer Re: waarde valt buiten het verwachte bereik.") }
        if d.name == "Nieuwe luidspreker" {
            let first = raw.split(whereSeparator: { $0.isNewline }).map { $0.trimmingCharacters(in: .whitespaces) }.first { $0.count > 3 && $0.count < 60 }
            if let first { d.name = String(first) }
        }
        return (d, warnings)
    }

    static func loadSaved() -> [Driver] {
        guard let url = libraryURL(), let data = try? Data(contentsOf: url),
              let drivers = try? JSONDecoder().decode([Driver].self, from: data) else { return [] }
        return drivers
    }

    static func save(_ driver: Driver) throws {
        var all = loadSaved()
        all.removeAll { $0.name.caseInsensitiveCompare(driver.name) == .orderedSame }
        all.append(driver)
        guard let url = libraryURL() else { throw CocoaError(.fileNoSuchFile) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(all).write(to: url, options: .atomic)
    }

    private static func libraryURL() -> URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("SpeakerLabPro", isDirectory: true)
            .appendingPathComponent("DriverLibrary.json")
    }
}
