import Foundation

// MARK: - Complex arithmetic

public struct ComplexValue: Sendable, Equatable {
    public var re: Double
    public var im: Double
    public init(_ re: Double, _ im: Double = 0) { self.re = re; self.im = im }
    public var magnitude: Double { hypot(re, im) }
    public var phase: Double { atan2(im, re) }
    public var conjugate: ComplexValue { .init(re, -im) }
    public var isFinite: Bool { re.isFinite && im.isFinite }
    public static let zero = ComplexValue(0)
    public static let one = ComplexValue(1)
    public static func + (a: Self, b: Self) -> Self { .init(a.re+b.re, a.im+b.im) }
    public static func - (a: Self, b: Self) -> Self { .init(a.re-b.re, a.im-b.im) }
    public static func * (a: Self, b: Self) -> Self { .init(a.re*b.re-a.im*b.im, a.re*b.im+a.im*b.re) }
    public static func / (a: Self, b: Self) -> Self {
        let d = b.re*b.re + b.im*b.im
        guard d > 0 else { return .init(.infinity, .infinity) }
        return .init((a.re*b.re+a.im*b.im)/d, (a.im*b.re-a.re*b.im)/d)
    }
    public static func + (a: Self, b: Double) -> Self { a + .init(b) }
    public static func * (a: Self, b: Double) -> Self { .init(a.re*b, a.im*b) }
    public static func / (a: Self, b: Double) -> Self { .init(a.re/b, a.im/b) }
}

// MARK: - Domain model

public enum EnclosureKind: String, Codable, Sendable {
    case sealed
    case bassReflex
}

/// Linear small-signal enclosure model. Ql, Qa and Qp represent leakage,
/// absorption and port losses respectively; they are not interchangeable with
/// measured system Q values.
public struct EnclosureParameters: Codable, Sendable {
    public var kind: EnclosureKind
    public var volumeLitres: Double
    public var tuningHz: Double
    public var portDiameterCM: Double
    public var ql: Double
    public var qa: Double
    public var qp: Double

    public init(kind: EnclosureKind, volumeLitres: Double, tuningHz: Double = 40,
                portDiameterCM: Double = 5, ql: Double = 7, qa: Double = 30, qp: Double = 10) {
        self.kind = kind
        self.volumeLitres = volumeLitres
        self.tuningHz = tuningHz
        self.portDiameterCM = portDiameterCM
        self.ql = ql
        self.qa = qa
        self.qp = qp
    }

    public var isValid: Bool {
        volumeLitres > 0 && volumeLitres.isFinite &&
        (kind == .sealed || (tuningHz > 0 && portDiameterCM > 0 && ql > 0 && qa > 0 && qp > 0))
    }
}

public struct DriverParameters: Codable, Sendable {
    public var name: String
    public var fsHz: Double
    public var qes: Double
    public var qms: Double
    public var qts: Double
    public var vasLitres: Double
    public var reOhms: Double
    public var leMilliHenry: Double
    public var sdCm2: Double
    public var sensitivityDB: Double
    public var acousticOffsetMM: Double
    public var polarity: Int
    public var enclosure: EnclosureParameters?

    public init(name: String, fsHz: Double, qes: Double, qms: Double, qts: Double,
                vasLitres: Double, reOhms: Double, leMilliHenry: Double = 0,
                sdCm2: Double = 0, sensitivityDB: Double = 86,
                acousticOffsetMM: Double = 0, polarity: Int = 1,
                enclosure: EnclosureParameters? = nil) {
        self.name=name; self.fsHz=fsHz; self.qes=qes; self.qms=qms; self.qts=qts
        self.vasLitres=vasLitres; self.reOhms=reOhms; self.leMilliHenry=leMilliHenry
        self.sdCm2=sdCm2; self.sensitivityDB=sensitivityDB
        self.acousticOffsetMM=acousticOffsetMM; self.polarity=polarity
        self.enclosure=enclosure
    }

    public var hasValidTS: Bool {
        fsHz > 0 && qes > 0 && qms > 0 && qts > 0 && vasLitres > 0 && reOhms > 0
    }

    private struct MechanicalState {
        let freeAir: ComplexValue
        let loaded: ComplexValue
        let boxAdmittance: ComplexValue?
        let portImpedance: ComplexValue?
        let blSquared: Double
    }

    private func mechanicalState(at frequency: Double) -> MechanicalState? {
        guard hasValidTS, frequency > 0, sdCm2 > 0 else { return nil }
        let rho = 1.204       // kg/m³, air at approximately 20 °C
        let soundSpeed = 343.0 // m/s
        let sd = sdCm2 / 10_000
        let vas = vasLitres / 1000
        let omegaS = 2 * Double.pi * fsHz
        let omega = 2 * Double.pi * frequency
        let cms = vas / (rho * soundSpeed * soundSpeed * sd * sd)
        let mms = 1 / (omegaS * omegaS * cms)
        let rms = omegaS * mms / qms
        let blSquared = omegaS * mms * reOhms / qes
        let freeAir = ComplexValue(rms, omega * mms - 1 / (omega * cms))

        guard let enclosure, enclosure.isValid else {
            return MechanicalState(freeAir: freeAir, loaded: freeAir,
                                   boxAdmittance: nil, portImpedance: nil, blSquared: blSquared)
        }

        let boxCompliance = (enclosure.volumeLitres / 1000) / (rho * soundSpeed * soundSpeed)
        switch enclosure.kind {
        case .sealed:
            let boxAcousticImpedance = ComplexValue(0, -1 / (omega * boxCompliance))
            let boxMechanicalImpedance = boxAcousticImpedance * (sd * sd)
            return MechanicalState(freeAir: freeAir, loaded: freeAir + boxMechanicalImpedance,
                                   boxAdmittance: nil, portImpedance: nil, blSquared: blSquared)
        case .bassReflex:
            let omegaB = 2 * Double.pi * enclosure.tuningHz
            let portInertance = 1 / (omegaB * omegaB * boxCompliance)
            let portResistance = omegaB * portInertance / enclosure.qp
            let portZ = ComplexValue(portResistance, omega * portInertance)
            let leakageConductance = omegaS * boxCompliance * (1 / enclosure.ql + 1 / enclosure.qa)
            let boxY = ComplexValue(leakageConductance, omega * boxCompliance) + (ComplexValue.one / portZ)
            guard boxY.magnitude > 0 else { return nil }
            let boxAcousticImpedance = ComplexValue.one / boxY
            let boxMechanicalImpedance = boxAcousticImpedance * (sd * sd)
            return MechanicalState(freeAir: freeAir, loaded: freeAir + boxMechanicalImpedance,
                                   boxAdmittance: boxY, portImpedance: portZ, blSquared: blSquared)
        }
    }

    /// Free-air terminal impedance from the classical T/S equivalent circuit.
    public func freeAirImpedance(at frequency: Double) -> ComplexValue {
        guard hasValidTS, frequency > 0 else { return .init(max(reOhms, 0.001)) }
        let omega = 2 * Double.pi * frequency
        let omegaS = 2 * Double.pi * fsHz
        let qmsFactor = qms * (omega / omegaS - omegaS / omega)
        let motionalResistance = reOhms * qms / qes
        let motional = ComplexValue(motionalResistance) / ComplexValue(1, qmsFactor)
        let inductive = ComplexValue(0, omega * leMilliHenry / 1000)
        return ComplexValue(reOhms) + inductive + motional
    }

    /// Electrical terminal impedance with the selected enclosure load reflected
    /// through Sd and Bl. Falls back to the free-air T/S model if enclosure data
    /// or Sd is unavailable.
    public func terminalImpedance(at frequency: Double) -> ComplexValue {
        guard hasValidTS, frequency > 0 else { return .init(max(reOhms, 0.001)) }
        guard enclosure != nil, let state = mechanicalState(at: frequency) else {
            return freeAirImpedance(at: frequency)
        }
        let omega = 2 * Double.pi * frequency
        let inductive = ComplexValue(0, omega * leMilliHenry / 1000)
        let motional = ComplexValue(state.blSquared) / state.loaded
        return ComplexValue(reOhms) + inductive + motional
    }

    /// Acoustic volume-velocity transfer relative to the same driver in free air.
    /// The vented-box result includes cone and port volume velocity. Leakage is a
    /// dissipative path and is not counted as useful radiated output.
    public func enclosureTransfer(at frequency: Double) -> ComplexValue {
        guard let state = mechanicalState(at: frequency) else { return .one }
        guard state.loaded.magnitude > 0 else { return .one }
        let coneVelocityRatio = state.freeAir / state.loaded
        guard let boxY = state.boxAdmittance, let portZ = state.portImpedance else {
            return coneVelocityRatio
        }
        // The rear-side cone flow excites the port with opposite external polarity;
        // subtract port flow from the front-side cone volume velocity.
        return coneVelocityRatio * (ComplexValue.one - ComplexValue.one / (boxY * portZ))
    }
}

public enum ComponentKind: String, Codable, Sendable {
    case resistor, capacitor, inductor
}

public struct CircuitComponent: Codable, Sendable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: ComponentKind
    /// Ohms, Farads or Henries according to `kind`.
    public var valueSI: Double
    public var nodeA: String
    public var nodeB: String
    public init(id: UUID = UUID(), name: String, kind: ComponentKind, valueSI: Double,
                nodeA: String, nodeB: String) {
        self.id=id; self.name=name; self.kind=kind; self.valueSI=valueSI
        self.nodeA=nodeA; self.nodeB=nodeB
    }
}

public struct DriverBranch: Codable, Sendable, Identifiable {
    public var id: UUID
    public var driver: DriverParameters
    public var outputNode: String
    public var components: [CircuitComponent]
    public init(id: UUID = UUID(), driver: DriverParameters, outputNode: String, components: [CircuitComponent] = []) {
        self.id=id; self.driver=driver; self.outputNode=outputNode; self.components=components
    }
}

public struct CrossoverNetwork: Codable, Sendable {
    public var inputNode: String
    public var branches: [DriverBranch]
    public init(inputNode: String = "IN", branches: [DriverBranch]) {
        self.inputNode=inputNode; self.branches=branches
    }
}

public struct ResponseSample: Sendable, Identifiable {
    public var id: Int { Int(frequencyHz.rounded()) }
    public let frequencyHz: Double
    public let magnitudeDB: Double
    public let phaseDegrees: Double
    public let inputImpedanceOhms: Double
}

/// Coherent acoustic sum of all driver branches at one frequency.
/// Levels are relative to the branch sensitivity reference (2.83 V / 1 m).
public struct CombinedResponseSample: Sendable, Identifiable {
    public var id: Int { Int(frequencyHz.rounded()) }
    public let frequencyHz: Double
    public let magnitudeDB: Double
    public let phaseDegrees: Double
    public let branchCount: Int
}

public enum EngineError: Error, LocalizedError {
    case invalidFrequency, invalidDriver(String), invalidEnclosure(String), invalidComponent(String), singularNetwork
    public var errorDescription: String? {
        switch self {
        case .invalidFrequency: return "Frequentie moet positief zijn."
        case .invalidDriver(let name): return "Ongeldige T/S-gegevens voor \(name)."
        case .invalidEnclosure(let name): return "Ongeldige kastgegevens of ontbrekende Sd voor \(name). Controleer volume, afstemming en verliesfactoren."
        case .invalidComponent(let name): return "Ongeldige waarde of aansluiting voor \(name)."
        case .singularNetwork: return "Het filternetwerk kan niet worden opgelost; controleer knooppunten en aansluitingen."
        }
    }
}

// MARK: - Solver

public enum CrossoverSolver {
    /// Solves all branches together using one complex nodal network.
    /// Source is an ideal 1 V AC source at inputNode relative to ground ("0").
    /// Every driver is stamped as a load from its output node to ground. Shared nodes
    /// and parallel driver loads therefore interact electrically in the same solve.
    public static func response(network: CrossoverNetwork, frequencies: [Double]) throws -> [[ResponseSample]] {
        for branch in network.branches {
            guard branch.driver.hasValidTS else { throw EngineError.invalidDriver(branch.driver.name) }
            if let enclosure = branch.driver.enclosure,
               (!enclosure.isValid || branch.driver.sdCm2 <= 0) {
                throw EngineError.invalidEnclosure(branch.driver.name)
            }
        }
        guard !network.branches.isEmpty else { return [] }

        let samplesByFrequency: [[ResponseSample]] = try frequencies.map { frequency in
            guard frequency > 0 && frequency.isFinite else { throw EngineError.invalidFrequency }
            let loads = network.branches.map { ($0.outputNode, $0.driver.terminalImpedance(at: frequency)) }
            let components = network.branches.flatMap(\.components)
            let nodeVoltages = try solveVoltages(
                frequency: frequency, sourceNode: network.inputNode,
                components: components, loads: loads
            )
            let inputImpedance = try inputImpedanceMagnitude(
                frequency: frequency, sourceNode: network.inputNode,
                components: components, loads: loads, voltages: nodeVoltages
            )
            return network.branches.map { branch in
                let voltage = nodeVoltages[branch.outputNode] ?? .zero
                let sensitivityLinear = pow(10, branch.driver.sensitivityDB / 20) / 2.83
                let polarity = branch.driver.polarity < 0 ? -1.0 : 1.0
                let delay = branch.driver.acousticOffsetMM / 1000 / 343
                let acousticPhase = ComplexValue(cos(-2 * .pi * frequency * delay), sin(-2 * .pi * frequency * delay))
                let enclosureTransfer = branch.driver.enclosureTransfer(at: frequency)
                let pressure = voltage * enclosureTransfer * (sensitivityLinear * polarity) * acousticPhase
                return ResponseSample(
                    frequencyHz: frequency,
                    magnitudeDB: 20 * log10(max(pressure.magnitude, 1e-15)),
                    phaseDegrees: pressure.phase * 180 / .pi,
                    inputImpedanceOhms: inputImpedance
                )
            }
        }
        return network.branches.indices.map { branchIndex in
            samplesByFrequency.map { $0[branchIndex] }
        }
    }

    /// Calculates the coherent acoustic sum of the individual branch pressures.
    ///
    /// All branches are first solved together as one electrical network, then their
    /// complex acoustic pressures are summed. The result still uses a small-signal
    /// free-air driver model and does not include enclosure/baffle/room transfer functions.
    public static func combinedResponse(network: CrossoverNetwork,
                                        frequencies: [Double]) throws -> [CombinedResponseSample] {
        guard !network.branches.isEmpty else { return [] }
        let branchResponses = try response(network: network, frequencies: frequencies)
        return try frequencies.enumerated().map { index, frequency in
            var pressureSum = ComplexValue.zero
            for branch in branchResponses {
                guard index < branch.count else { throw EngineError.invalidFrequency }
                let sample = branch[index]
                let pressureMagnitude = pow(10, sample.magnitudeDB / 20)
                pressureSum = pressureSum + ComplexValue(
                    pressureMagnitude * cos(sample.phaseDegrees * .pi / 180),
                    pressureMagnitude * sin(sample.phaseDegrees * .pi / 180)
                )
            }
            return CombinedResponseSample(
                frequencyHz: frequency,
                magnitudeDB: 20 * log10(max(pressureSum.magnitude, 1e-15)),
                phaseDegrees: pressureSum.phase * 180 / .pi,
                branchCount: branchResponses.count
            )
        }
    }

    private static func inputImpedanceMagnitude(frequency: Double, sourceNode: String,
                                                components: [CircuitComponent],
                                                loads: [(String, ComplexValue)],
                                                voltages: [String: ComplexValue]) throws -> Double {
        let omega = 2 * Double.pi * frequency
        func admittance(_ component: CircuitComponent) throws -> ComplexValue {
            guard component.valueSI > 0, component.valueSI.isFinite else {
                throw EngineError.invalidComponent(component.name)
            }
            switch component.kind {
            case .resistor: return .one / component.valueSI
            case .capacitor: return ComplexValue(0, omega * component.valueSI)
            case .inductor: return .one / ComplexValue(0, omega * component.valueSI)
            }
        }

        let sourceVoltage = ComplexValue.one
        var sourceCurrent = ComplexValue.zero
        for component in components {
            if component.nodeA == sourceNode && component.nodeB != sourceNode {
                let other = voltages[component.nodeB] ?? .zero
                sourceCurrent = sourceCurrent + (sourceVoltage - other) * (try admittance(component))
            } else if component.nodeB == sourceNode && component.nodeA != sourceNode {
                let other = voltages[component.nodeA] ?? .zero
                sourceCurrent = sourceCurrent + (sourceVoltage - other) * (try admittance(component))
            }
        }
        for (node, impedance) in loads where node == sourceNode {
            sourceCurrent = sourceCurrent + sourceVoltage / impedance
        }
        guard sourceCurrent.magnitude > 1e-18 else { return .infinity }
        return (sourceVoltage / sourceCurrent).magnitude
    }

    private static func solveVoltages(frequency: Double, sourceNode: String,
                                      components: [CircuitComponent],
                                      loads: [(String, ComplexValue)]) throws -> [String: ComplexValue] {
        let loadNodes = loads.map { $0.0 }
        let allNodes = Set(components.flatMap { [$0.nodeA, $0.nodeB] } + [sourceNode, "0"] + loadNodes)
        let unknownNodes = allNodes.filter { $0 != "0" && $0 != sourceNode }.sorted()
        let index = Dictionary(uniqueKeysWithValues: unknownNodes.enumerated().map { ($1, $0) })
        let n = unknownNodes.count
        if n == 0 { return [sourceNode: .one, "0": .zero] }
        var matrix = Array(repeating: Array(repeating: ComplexValue.zero, count: n), count: n)
        var rhs = Array(repeating: ComplexValue.zero, count: n)
        let omega = 2 * Double.pi * frequency

        func admittance(_ c: CircuitComponent) throws -> ComplexValue {
            guard c.valueSI > 0 && c.valueSI.isFinite else { throw EngineError.invalidComponent(c.name) }
            switch c.kind {
            case .resistor: return .one / c.valueSI
            case .capacitor: return ComplexValue(0, omega * c.valueSI)
            case .inductor: return .one / ComplexValue(0, omega * c.valueSI)
            }
        }

        func stamp(_ y: ComplexValue, _ a: String, _ b: String) {
            let ia = index[a], ib = index[b]
            if let ia { matrix[ia][ia] = matrix[ia][ia] + y }
            if let ib { matrix[ib][ib] = matrix[ib][ib] + y }
            if let ia, let ib {
                matrix[ia][ib] = matrix[ia][ib] - y
                matrix[ib][ia] = matrix[ib][ia] - y
            } else if let ia, b == sourceNode {
                rhs[ia] = rhs[ia] + y
            } else if let ib, a == sourceNode {
                rhs[ib] = rhs[ib] + y
            }
        }

        for component in components {
            stamp(try admittance(component), component.nodeA, component.nodeB)
        }
        for (node, impedance) in loads where node != "0" {
            guard impedance.isFinite && impedance.magnitude > 0 else { throw EngineError.singularNetwork }
            stamp(.one / impedance, node, "0")
        }
        let solution = try gaussianSolve(matrix, rhs)
        var result: [String: ComplexValue] = [sourceNode: .one, "0": .zero]
        for (node, nodeIndex) in index { result[node] = solution[nodeIndex] }
        return result
    }

    private static func gaussianSolve(_ input: [[ComplexValue]], _ vector: [ComplexValue]) throws -> [ComplexValue] {
        var a = input
        var b = vector
        let n = b.count
        for col in 0..<n {
            var pivot = col
            for row in col..<n where a[row][col].magnitude > a[pivot][col].magnitude { pivot = row }
            guard a[pivot][col].magnitude > 1e-18 else { throw EngineError.singularNetwork }
            if pivot != col { a.swapAt(pivot, col); b.swapAt(pivot, col) }
            let divisor = a[col][col]
            for j in col..<n { a[col][j] = a[col][j] / divisor }
            b[col] = b[col] / divisor
            for row in 0..<n where row != col {
                let factor = a[row][col]
                if factor.magnitude == 0 { continue }
                for j in col..<n { a[row][j] = a[row][j] - factor * a[col][j] }
                b[row] = b[row] - factor * b[col]
            }
        }
        return b
    }
}

// MARK: - Alignment helpers

public struct SealedAlignment: Sendable {
    public let volumeLitres: Double
    public let systemResonanceHz: Double
    public let systemQ: Double
    public let f3Hz: Double
}

public enum EnclosureMath {
    public static func sealed(driver: DriverParameters, targetQ: Double) -> SealedAlignment? {
        guard driver.hasValidTS, targetQ > driver.qts else { return nil }
        let alpha = pow(targetQ / driver.qts, 2) - 1
        guard alpha > 0 else { return nil }
        let fc = driver.fsHz * sqrt(1 + alpha)
        let term = 1 / (2 * targetQ * targetQ) - 1
        let f3 = fc * sqrt(max(0, term + sqrt(term * term + 1)))
        return .init(volumeLitres: driver.vasLitres / alpha,
                     systemResonanceHz: fc, systemQ: targetQ, f3Hz: f3)
    }

    /// Standard Helmholtz estimate with an end-correction approximation.
    /// Does not account for flare, port losses, compression or non-circular ducts.
    public static func portLength(volumeLitres: Double, tuningHz: Double, diameterCm: Double) -> Double? {
        guard volumeLitres > 0, tuningHz > 0, diameterCm > 0 else { return nil }
        return 23562.5 * diameterCm * diameterCm / (tuningHz * tuningHz * volumeLitres) - 0.732 * diameterCm
    }
}

public enum FrequencyGrid {
    public static func logarithmic(from low: Double = 10, to high: Double = 20000, count: Int = 500) -> [Double] {
        guard low > 0, high > low, count >= 2 else { return [] }
        let ratio = pow(high / low, 1 / Double(count - 1))
        return (0..<count).map { low * pow(ratio, Double($0)) }
    }
}


// MARK: - Measurement file import

public enum MeasurementKind: Sendable { case frequencyResponse, impedance }

public struct ImportedMeasurementPoint: Sendable, Identifiable {
    public var id: Int { Int(frequencyHz.rounded()) }
    public let frequencyHz: Double
    public let magnitude: Double
    public let phaseDegrees: Double?
}

public enum MeasurementTextParser {
    /// Reads Boxsim-style ASCII exports: frequency, magnitude and optional phase.
    /// Supports whitespace/tab separated decimal-dot or decimal-comma values,
    /// and semicolon-delimited decimal-comma files. Header/comment lines are ignored.
    public static func parse(_ text: String, kind: MeasurementKind) -> [ImportedMeasurementPoint] {
        text.split(whereSeparator: \.isNewline).compactMap { raw in
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, !line.hasPrefix("#"), !line.hasPrefix("*"), !line.hasPrefix("//") else { return nil }
            let columns: [String]
            if line.contains(";") {
                columns = line.split(separator: ";", omittingEmptySubsequences: true).map(String.init)
            } else {
                columns = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            }
            guard columns.count >= 2,
                  let f = parseNumber(columns[0]), f > 0,
                  let magnitude = parseNumber(columns[1]) else { return nil }
            let phase = columns.count >= 3 ? parseNumber(columns[2]) : nil
            // Impedance must be non-negative. SPL may be negative.
            if case .impedance = kind, magnitude < 0 { return nil }
            return ImportedMeasurementPoint(frequencyHz: f, magnitude: magnitude, phaseDegrees: phase)
        }.sorted { $0.frequencyHz < $1.frequencyHz }
    }

    private static func parseNumber(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "Ω", with: "")
            .replacingOccurrences(of: "ohm", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "Hz", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "dB", with: "", options: .caseInsensitive)
        guard let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }
}
