import Foundation

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}

let fc = 2500.0
let r = 8.0
let w = 2.0 * Double.pi * fc

let lp1 = try FilterSynthesis.design(target: .lowPass, order: 1, alignment: .butterworth,
                                    frequencyHz: fc, impedanceOhms: r)
check(lp1.parts.count == 1 && lp1.parts[0].kind == "Spoel" && lp1.parts[0].connection == "Serie", "1st order LP topology")
check(abs(lp1.parts[0].value / 1000.0 - r / w) < 1e-12, "1st order LP value")

let hp1 = try FilterSynthesis.design(target: .highPass, order: 1, alignment: .butterworth,
                                    frequencyHz: fc, impedanceOhms: r)
check(hp1.parts.count == 1 && hp1.parts[0].kind == "Condensator", "1st order HP topology")
check(abs(hp1.parts[0].value / 1_000_000.0 - 1.0 / (w * r)) < 1e-12, "1st order HP value")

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
    check(abs(qCalculated - qExpected) < 1e-10, "2nd order prototype Q")
    check(abs(l * c - 1.0 / (w * w)) < 1e-14, "2nd order resonance frequency")
}

do {
    _ = try FilterSynthesis.design(target: .lowPass, order: 3, alignment: .butterworth,
                                  frequencyHz: fc, impedanceOhms: r)
    fatalError("unsupported order should throw")
} catch FilterSynthesisError.unsupportedOrder { }

print("Filter synthesis passed: 1st/2nd order LP/HP, Butterworth/LR Q, topology and validation.")
