import Foundation

enum FilterTarget: String, CaseIterable, Identifiable {
    case lowPass = "Laagdoorlaat"
    case highPass = "Hoogdoorlaat"
    var id: String { rawValue }
}

enum FilterAlignment: String, CaseIterable, Identifiable {
    case butterworth = "Butterworth"
    case linkwitzRiley = "Linkwitz-Riley"
    var id: String { rawValue }
}

struct FilterDesignResult {
    let parts: [CrossoverPart]
    let description: String
}

enum FilterSynthesisError: LocalizedError {
    case invalidFrequency
    case invalidImpedance
    case unsupportedOrder
    case unsupportedCombination
    var errorDescription: String? {
        switch self {
        case .invalidFrequency: return "De wisselfrequentie moet groter zijn dan nul."
        case .invalidImpedance: return "De nominale driverimpedantie moet groter zijn dan nul."
        case .unsupportedOrder: return "Deze filterorde wordt niet ondersteund."
        case .unsupportedCombination: return "Linkwitz-Riley is alleen beschikbaar voor 2e orde. Kies Butterworth voor 1e, 3e of 4e orde."
        }
    }
}

enum FilterSynthesis {
    /// Idealized passive textbook starting values, based on a resistive load equal to Re.
    /// Values are not an acoustic crossover alignment and must be verified with measured driver data.
    static func design(target: FilterTarget, order: Int, alignment: FilterAlignment,
                       frequencyHz: Double, impedanceOhms: Double) throws -> FilterDesignResult {
        guard frequencyHz.isFinite, frequencyHz > 0 else { throw FilterSynthesisError.invalidFrequency }
        guard impedanceOhms.isFinite, impedanceOhms > 0 else { throw FilterSynthesisError.invalidImpedance }
        guard (1...4).contains(order) else { throw FilterSynthesisError.unsupportedOrder }
        if alignment == .linkwitzRiley && order != 2 {
            // A conventional passive LR2 prototype is supported here.
            throw FilterSynthesisError.unsupportedCombination
        }
        let omega = 2.0 * Double.pi * frequencyHz
        let r = impedanceOhms
        let parts: [CrossoverPart]
        if order == 1 {
            switch target {
            case .lowPass:
                parts = [CrossoverPart(kind: "Spoel", value: r / omega * 1000.0, unit: "mH", connection: "Serie")]
            case .highPass:
                parts = [CrossoverPart(kind: "Condensator", value: 1.0 / (omega * r) * 1_000_000.0, unit: "µF", connection: "Serie")]
            }
        } else if order == 2 {
            let q: Double = alignment == .butterworth ? 1.0 / sqrt(2.0) : 0.5
            // Ideal voltage source and resistive load R: denominator is
            // 1 + s*L/R + s²*L*C, therefore Q = R/(omega*L).
            let l = r / (omega * q)
            let c = q / (r * omega)
            switch target {
            case .lowPass:
                parts = [
                    CrossoverPart(kind: "Spoel", value: l * 1000.0, unit: "mH", connection: "Serie"),
                    CrossoverPart(kind: "Condensator", value: c * 1_000_000.0, unit: "µF", connection: "Parallel")
                ]
            case .highPass:
                parts = [
                    CrossoverPart(kind: "Condensator", value: c * 1_000_000.0, unit: "µF", connection: "Serie"),
                    CrossoverPart(kind: "Spoel", value: l * 1000.0, unit: "mH", connection: "Parallel")
                ]
            }
        } else {
            // Exact Butterworth 3rd/4th-order ladder prototypes for an ideal
            // voltage source feeding a resistive load R. Normalized to R=1 Ω,
            // wc=1 rad/s. Component order is electrically significant.
            let ladder: [(kind: String, normalized: Double, connection: String)]
            switch order {
            case 3:
                ladder = [
                    ("Spoel", 1.5, "Serie"),
                    ("Condensator", 4.0 / 3.0, "Parallel"),
                    ("Spoel", 0.5, "Serie")
                ]
            case 4:
                ladder = [
                    ("Spoel", 1.5307337294603591, "Serie"),
                    ("Condensator", 1.577161014949475, "Parallel"),
                    ("Spoel", 1.082392200292394, "Serie"),
                    ("Condensator", 0.3826834323650898, "Parallel")
                ]
            default:
                throw FilterSynthesisError.unsupportedOrder
            }
            parts = ladder.map { element in
                switch (target, element.kind) {
                case (.lowPass, "Spoel"):
                    return CrossoverPart(kind: "Spoel", value: element.normalized * r / omega * 1000.0,
                                          unit: "mH", connection: element.connection)
                case (.lowPass, _):
                    return CrossoverPart(kind: "Condensator", value: element.normalized / (r * omega) * 1_000_000.0,
                                          unit: "µF", connection: element.connection)
                case (.highPass, "Spoel"):
                    // Low-pass series L maps to high-pass series C.
                    return CrossoverPart(kind: "Condensator", value: 1.0 / (element.normalized * r * omega) * 1_000_000.0,
                                          unit: "µF", connection: element.connection)
                default:
                    // Low-pass shunt C maps to high-pass shunt L.
                    return CrossoverPart(kind: "Spoel", value: r / (element.normalized * omega) * 1000.0,
                                          unit: "mH", connection: element.connection)
                }
            }
        }
        let note = "\(order)e orde \(alignment.rawValue) \(target.rawValue.lowercased()) bij \(Int(frequencyHz.rounded())) Hz, berekend op Re = \(String(format: "%.2g", impedanceOhms)) Ω."
        return FilterDesignResult(parts: parts, description: note)
    }
}
