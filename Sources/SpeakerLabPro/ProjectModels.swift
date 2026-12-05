import Foundation

struct MeasurementPoint: Identifiable {
    let id = UUID()
    let frequency: Double
    let value: Double
    let phaseDegrees: Double?
    init(frequency: Double, value: Double, phaseDegrees: Double? = nil) {
        self.frequency = frequency
        self.value = value
        self.phaseDegrees = phaseDegrees
    }
}

struct SavedMeasurementPoint: Codable, Identifiable {
    var id: UUID
    var frequency: Double
    var value: Double
    var phaseDegrees: Double?

    init(id: UUID = UUID(), frequency: Double, value: Double, phaseDegrees: Double? = nil) {
        self.id = id
        self.frequency = frequency
        self.value = value
        self.phaseDegrees = phaseDegrees
    }
}

struct Driver: Codable {
    var name = "Nieuwe luidspreker"
    var fs = 35.0
    var qts = 0.38
    var qes = 0.42
    var qms = 4.0
    var vas = 25.0
    var re = 6.2
    var le = 0.5
    var sd = 132.0
    var xmax = 5.0
    var sensitivity = 87.0
    var acousticOffset = 0.0
    var polarity = 1

    private enum CodingKeys: String, CodingKey {
        case name, fs, qts, qes, qms, vas, re, le, sd, xmax, sensitivity, acousticOffset, polarity
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Nieuwe luidspreker"
        fs = try c.decodeIfPresent(Double.self, forKey: .fs) ?? 35.0
        qts = try c.decodeIfPresent(Double.self, forKey: .qts) ?? 0.38
        qms = try c.decodeIfPresent(Double.self, forKey: .qms) ?? 5.0
        let fallbackQes = qms > qts ? (qts * qms / (qms - qts)) : 0.42
        qes = try c.decodeIfPresent(Double.self, forKey: .qes) ?? fallbackQes
        vas = try c.decodeIfPresent(Double.self, forKey: .vas) ?? 25.0
        re = try c.decodeIfPresent(Double.self, forKey: .re) ?? 6.2
        le = try c.decodeIfPresent(Double.self, forKey: .le) ?? 0.5
        sd = try c.decodeIfPresent(Double.self, forKey: .sd) ?? 132.0
        xmax = try c.decodeIfPresent(Double.self, forKey: .xmax) ?? 5.0
        sensitivity = try c.decodeIfPresent(Double.self, forKey: .sensitivity) ?? 87.0
        acousticOffset = try c.decodeIfPresent(Double.self, forKey: .acousticOffset) ?? 0.0
        polarity = try c.decodeIfPresent(Int.self, forKey: .polarity) ?? 1
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(name, forKey: .name)
        try c.encode(fs, forKey: .fs)
        try c.encode(qts, forKey: .qts)
        try c.encode(qes, forKey: .qes)
        try c.encode(qms, forKey: .qms)
        try c.encode(vas, forKey: .vas)
        try c.encode(re, forKey: .re)
        try c.encode(le, forKey: .le)
        try c.encode(sd, forKey: .sd)
        try c.encode(xmax, forKey: .xmax)
        try c.encode(sensitivity, forKey: .sensitivity)
        try c.encode(acousticOffset, forKey: .acousticOffset)
        try c.encode(polarity, forKey: .polarity)
    }
}

struct CrossoverPart: Codable, Identifiable {
    var id = UUID()
    var kind: String
    var value: Double
    var unit: String
    var connection: String = "Serie"

    private enum CodingKeys: String, CodingKey { case id, kind, value, unit, connection }

    init(id: UUID = UUID(), kind: String, value: Double, unit: String, connection: String = "Serie") {
        self.id = id
        self.kind = kind
        self.value = value
        self.unit = unit
        self.connection = connection
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        kind = try c.decode(String.self, forKey: .kind)
        value = try c.decode(Double.self, forKey: .value)
        unit = try c.decode(String.self, forKey: .unit)
        connection = try c.decodeIfPresent(String.self, forKey: .connection) ?? "Serie"
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(kind, forKey: .kind)
        try c.encode(value, forKey: .value)
        try c.encode(unit, forKey: .unit)
        try c.encode(connection, forKey: .connection)
    }
}

struct ProjectDriverBranch: Codable, Identifiable {
    var id = UUID()
    var driver: Driver
    var crossoverHz: Double
    var parts: [CrossoverPart]
    var filterTarget: String
    var filterOrder: Int
    var filterAlignment: String

    init(id: UUID = UUID(), driver: Driver = Driver(), crossoverHz: Double = 2500, parts: [CrossoverPart] = [],
         filterTarget: String = FilterTarget.lowPass.rawValue, filterOrder: Int = 2,
         filterAlignment: String = FilterAlignment.butterworth.rawValue) {
        self.id = id
        self.driver = driver
        self.crossoverHz = crossoverHz
        self.parts = parts
        self.filterTarget = filterTarget
        self.filterOrder = filterOrder
        self.filterAlignment = filterAlignment
    }

    private enum CodingKeys: String, CodingKey { case id, driver, crossoverHz, parts, filterTarget, filterOrder, filterAlignment }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        driver = try c.decodeIfPresent(Driver.self, forKey: .driver) ?? Driver()
        crossoverHz = try c.decodeIfPresent(Double.self, forKey: .crossoverHz) ?? 2500
        parts = try c.decodeIfPresent([CrossoverPart].self, forKey: .parts) ?? []
        filterTarget = try c.decodeIfPresent(String.self, forKey: .filterTarget) ?? FilterTarget.lowPass.rawValue
        filterOrder = try c.decodeIfPresent(Int.self, forKey: .filterOrder) ?? 2
        filterAlignment = try c.decodeIfPresent(String.self, forKey: .filterAlignment) ?? FilterAlignment.butterworth.rawValue
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(driver, forKey: .driver)
        try c.encode(crossoverHz, forKey: .crossoverHz)
        try c.encode(parts, forKey: .parts)
        try c.encode(filterTarget, forKey: .filterTarget)
        try c.encode(filterOrder, forKey: .filterOrder)
        try c.encode(filterAlignment, forKey: .filterAlignment)
    }
}

struct SpeakerProject: Codable {
    var name = "Nieuw luidsprekerproject"
    var driver = Driver()
    var boxType = "Basreflex"
    var volume = 18.0
    var tuning = 42.0
    var portDiameter = 5.0
    var targetQtc = 0.707
    var lossQL = 7.0
    var lossQA = 30.0
    var lossQP = 10.0
    var crossover = 2500.0
    var parts: [CrossoverPart] = [
        CrossoverPart(kind: "Condensator", value: 3.3, unit: "µF"),
        CrossoverPart(kind: "Spoel", value: 0.47, unit: "mH")
    ]
    var branches: [ProjectDriverBranch] = []
    var responseMeasurements: [SavedMeasurementPoint] = []
    var impedanceMeasurements: [SavedMeasurementPoint] = []

    private enum CodingKeys: String, CodingKey {
        case name, driver, boxType, volume, tuning, portDiameter, targetQtc, lossQL, lossQA, lossQP, crossover, parts
        case responseMeasurements, impedanceMeasurements, branches
    }

    // New projects start with one branch. Legacy fields remain for old project compatibility.
    init() {
        let initialParts = [
            CrossoverPart(kind: "Condensator", value: 3.3, unit: "µF"),
            CrossoverPart(kind: "Spoel", value: 0.47, unit: "mH")
        ]
        self.parts = initialParts
        self.branches = [ProjectDriverBranch(driver: Driver(), parts: initialParts)]
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Nieuw luidsprekerproject"
        driver = try c.decodeIfPresent(Driver.self, forKey: .driver) ?? Driver()
        boxType = try c.decodeIfPresent(String.self, forKey: .boxType) ?? "Basreflex"
        volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? 18.0
        tuning = try c.decodeIfPresent(Double.self, forKey: .tuning) ?? 42.0
        portDiameter = try c.decodeIfPresent(Double.self, forKey: .portDiameter) ?? 5.0
        targetQtc = try c.decodeIfPresent(Double.self, forKey: .targetQtc) ?? 0.707
        lossQL = try c.decodeIfPresent(Double.self, forKey: .lossQL) ?? 7.0
        lossQA = try c.decodeIfPresent(Double.self, forKey: .lossQA) ?? 30.0
        lossQP = try c.decodeIfPresent(Double.self, forKey: .lossQP) ?? 10.0
        crossover = try c.decodeIfPresent(Double.self, forKey: .crossover) ?? 2500.0
        parts = try c.decodeIfPresent([CrossoverPart].self, forKey: .parts) ?? [
            CrossoverPart(kind: "Condensator", value: 3.3, unit: "µF"),
            CrossoverPart(kind: "Spoel", value: 0.47, unit: "mH")
        ]
        branches = try c.decodeIfPresent([ProjectDriverBranch].self, forKey: .branches) ?? [
            ProjectDriverBranch(driver: driver, crossoverHz: crossover, parts: parts)
        ]
        if branches.isEmpty {
            branches = [ProjectDriverBranch(driver: driver, crossoverHz: crossover, parts: parts)]
        }
        responseMeasurements = try c.decodeIfPresent([SavedMeasurementPoint].self, forKey: .responseMeasurements) ?? []
        impedanceMeasurements = try c.decodeIfPresent([SavedMeasurementPoint].self, forKey: .impedanceMeasurements) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(name, forKey: .name)
        try c.encode(driver, forKey: .driver)
        try c.encode(boxType, forKey: .boxType)
        try c.encode(volume, forKey: .volume)
        try c.encode(tuning, forKey: .tuning)
        try c.encode(portDiameter, forKey: .portDiameter)
        try c.encode(targetQtc, forKey: .targetQtc)
        try c.encode(lossQL, forKey: .lossQL)
        try c.encode(lossQA, forKey: .lossQA)
        try c.encode(lossQP, forKey: .lossQP)
        try c.encode(crossover, forKey: .crossover)
        try c.encode(parts, forKey: .parts)
        try c.encode(branches, forKey: .branches)
        try c.encode(responseMeasurements, forKey: .responseMeasurements)
        try c.encode(impedanceMeasurements, forKey: .impedanceMeasurements)
    }
}
