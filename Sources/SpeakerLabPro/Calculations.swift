import Foundation

struct BoxResults {
    let alpha: Double
    let fc: Double
    let f3: Double
    let portLength: Double
}

enum SpeakerMath {
    static func sealed(driver: Driver, qtc: Double) -> (volume: Double, fc: Double, f3: Double)? {
        guard driver.qts > 0, driver.vas > 0, driver.fs > 0, qtc > driver.qts else { return nil }
        let alpha = pow(qtc / driver.qts, 2) - 1
        guard alpha > 0 else { return nil }
        let volume = driver.vas / alpha
        let fc = driver.fs * sqrt(1 + alpha)
        // Approximation for a second-order sealed alignment.
        let ratio = fc / driver.fs
        let f3 = fc * sqrt(max(0, (1 / (2 * qtc * qtc)) - 1 + sqrt(pow(1 / (2 * qtc * qtc) - 1, 2) + 1)))
        return (volume, fc, f3.isFinite ? f3 : ratio * driver.fs)
    }

    static func portLength(volumeLitres: Double, tuningHz: Double, diameterCm: Double) -> Double? {
        guard volumeLitres > 0, tuningHz > 0, diameterCm > 0 else { return nil }
        return (23562.5 * diameterCm * diameterCm) / (tuningHz * tuningHz * volumeLitres) - 0.732 * diameterCm
    }

    static func firstOrderCapacitor(ohms: Double, hz: Double) -> Double? {
        guard ohms > 0, hz > 0 else { return nil }
        return 1_000_000 / (2 * .pi * ohms * hz)
    }

    static func firstOrderInductor(ohms: Double, hz: Double) -> Double? {
        guard ohms > 0, hz > 0 else { return nil }
        return 1000 * ohms / (2 * .pi * hz)
    }
}
