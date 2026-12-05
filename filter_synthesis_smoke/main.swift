import Foundation

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}
func near(_ a: Double, _ b: Double, _ tol: Double = 1e-9) -> Bool {
    abs(a - b) <= tol * max(1.0, abs(b))
}

let fc = 2500.0
let r = 8.0
let w = 2.0 * Double.pi * fc

let lp1 = try FilterSynthesis.design(target: .lowPass, order: 1, alignment: .butterworth,
                                    frequencyHz: fc, impedanceOhms: r)
check(lp1.parts.count == 1 && lp1.parts[0].kind == "Spoel" && lp1.parts[0].connection == "Serie", "1st order LP topology")
check(near(lp1.parts[0].value / 1000.0, r / w), "1st order LP value")
let hp1 = try FilterSynthesis.design(target: .highPass, order: 1, alignment: .butterworth,
                                    frequencyHz: fc, impedanceOhms: r)
check(hp1.parts.count == 1 && hp1.parts[0].kind == "Condensator", "1st order HP topology")
check(near(hp1.parts[0].value / 1_000_000.0, 1.0 / (w * r)), "1st order HP value")

for alignment in FilterAlignment.allCases {
    let lp2 = try FilterSynthesis.design(target: .lowPass, order: 2, alignment: alignment,
                                        frequencyHz: fc, impedanceOhms: r)
    let hp2 = try FilterSynthesis.design(target: .highPass, order: 2, alignment: alignment,
                                        frequencyHz: fc, impedanceOhms: r)
    check(lp2.parts.count == 2 && lp2.parts[0].connection == "Serie" && lp2.parts[1].connection == "Parallel", "2nd order LP topology")
    check(hp2.parts.count == 2 && hp2.parts[0].connection == "Serie" && hp2.parts[1].connection == "Parallel", "2nd order HP topology")
    let qExpected = alignment == .butterworth ? 1.0 / sqrt(2.0) : 0.5
    let l = lp2.parts[0].value / 1000.0
    let c = lp2.parts[1].value / 1_000_000.0
    let qCalculated = r * sqrt(c / l)
    check(near(qCalculated, qExpected), "2nd order prototype Q")
    check(near(l * c, 1.0 / (w * w)), "2nd order resonance frequency")
}

for order in [3, 4] {
    let lp = try FilterSynthesis.design(target: .lowPass, order: order, alignment: .butterworth,
                                       frequencyHz: fc, impedanceOhms: r)
    let hp = try FilterSynthesis.design(target: .highPass, order: order, alignment: .butterworth,
                                       frequencyHz: fc, impedanceOhms: r)
    check(lp.parts.count == order && hp.parts.count == order, "order \(order) component count")
    check(lp.parts.map(\.connection) == (order == 3 ? ["Serie", "Parallel", "Serie"] : ["Serie", "Parallel", "Serie", "Parallel"]), "order \(order) LP ladder")
    check(hp.parts.map(\.connection) == lp.parts.map(\.connection), "order \(order) HP ladder")
    check(lp.parts.allSatisfy { $0.value.isFinite && $0.value > 0 }, "order \(order) LP positive values")
    check(hp.parts.allSatisfy { $0.value.isFinite && $0.value > 0 }, "order \(order) HP positive values")

    let normalized: [(String, Double, String)] = lp.parts.map { part in
        if part.kind == "Spoel" { return ("L", part.value / 1000.0 * w / r, part.connection) }
        return ("C", part.value / 1_000_000.0 * r * w, part.connection)
    }
    if order == 3 {
        check(near(normalized[0].1, 1.5) && near(normalized[1].1, 4.0/3.0) && near(normalized[2].1, 0.5), "3rd order normalized prototype")
        let l1 = normalized[0].1, c2 = normalized[1].1, l3 = normalized[2].1
        check(near(l1 + l3, 2.0), "3rd order a1")
        check(near(c2 * l1, 2.0), "3rd order a2")
        check(near(c2 * l1 * l3, 1.0), "3rd order a3")
    } else {
        let l1 = normalized[0].1, c2 = normalized[1].1, l3 = normalized[2].1, c4 = normalized[3].1
        check(near(l1 + l3, 2.613125929752753), "4th order a1")
        check(near(c2*l1 + c4*(l1+l3), 3.414213562373095), "4th order a2")
        check(near(c2*l1*l3, 2.613125929752753), "4th order a3")
        check(near(c2*c4*l1*l3, 1.0), "4th order a4")
    }
    check(hp.parts[0].kind == "Condensator", "order \(order) HP begins with series capacitor")
}

do {
    _ = try FilterSynthesis.design(target: .lowPass, order: 3, alignment: .linkwitzRiley,
                                   frequencyHz: fc, impedanceOhms: r)
    fatalError("unsupported LR order should throw")
} catch FilterSynthesisError.unsupportedCombination { }

do {
    _ = try FilterSynthesis.design(target: .lowPass, order: 5, alignment: .butterworth,
                                   frequencyHz: fc, impedanceOhms: r)
    fatalError("unsupported order should throw")
} catch FilterSynthesisError.unsupportedOrder { }

print("Filter synthesis 1.1 passed: 1st-4th order LP/HP, Butterworth 3rd/4th prototype coefficients, LR2, topology and validation.")
