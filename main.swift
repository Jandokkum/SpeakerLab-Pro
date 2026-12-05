import Foundation

let driver = DriverParameters(name: "Test woofer", fsHz: 40, qes: 0.45, qms: 5.0, qts: 0.4128,
                              vasLitres: 30, reOhms: 6.2, leMilliHenry: 0.5,
                              sdCm2: 132, sensitivityDB: 87)
let cap = CircuitComponent(name: "Series capacitor", kind: .capacitor, valueSI: 6.8e-6, nodeA: "IN", nodeB: "OUT")
let network = CrossoverNetwork(branches: [
    DriverBranch(driver: driver, outputNode: "OUT", components: [cap])
])
let points = try CrossoverSolver.response(network: network, frequencies: [100, 1000, 10000])
precondition(points.count == 1 && points[0].count == 3)
precondition(points[0][0].magnitudeDB.isFinite)
precondition(EnclosureMath.sealed(driver: driver, targetQ: 0.707) != nil)

let rDriver = DriverParameters(name: "Resistive test load", fsHz: 100, qes: 1, qms: 10, qts: 0.909,
                               vasLitres: 10, reOhms: 8, sensitivityDB: 90)
let seriesR = CircuitComponent(name: "Series 8 ohm", kind: .resistor, valueSI: 8, nodeA: "IN", nodeB: "OUT")
let divider = CrossoverNetwork(branches: [DriverBranch(driver: rDriver, outputNode: "OUT", components: [seriesR])])
let dividerPoint = try CrossoverSolver.response(network: divider, frequencies: [1000])[0][0]
precondition(abs(dividerPoint.magnitudeDB - (90 + 20 * log10(0.5 / 2.83))) < 0.2)

// Coherent acoustic summation: two identical in-phase branches add approximately 6.02 dB.
let directDriverA = DriverParameters(name: "A", fsHz: 100, qes: 1, qms: 10, qts: 0.909,
                                     vasLitres: 10, reOhms: 8, sensitivityDB: 90)
let directDriverB = DriverParameters(name: "B", fsHz: 100, qes: 1, qms: 10, qts: 0.909,
                                     vasLitres: 10, reOhms: 8, sensitivityDB: 90)
let samePhaseNetwork = CrossoverNetwork(branches: [
    DriverBranch(driver: directDriverA, outputNode: "IN"),
    DriverBranch(driver: directDriverB, outputNode: "IN")
])
let singleLevel = try CrossoverSolver.response(
    network: CrossoverNetwork(branches: [DriverBranch(driver: directDriverA, outputNode: "IN")]),
    frequencies: [1000]
)[0][0].magnitudeDB
let summedLevel = try CrossoverSolver.combinedResponse(network: samePhaseNetwork, frequencies: [1000])[0].magnitudeDB
precondition(abs((summedLevel - singleLevel) - 6.0206) < 0.01)

// Equal level with opposite polarity cancels acoustically to the numerical floor.
var inverted = directDriverB
inverted.polarity = -1
let oppositeNetwork = CrossoverNetwork(branches: [
    DriverBranch(driver: directDriverA, outputNode: "IN"),
    DriverBranch(driver: inverted, outputNode: "IN")
])
let cancelled = try CrossoverSolver.combinedResponse(network: oppositeNetwork, frequencies: [1000])[0]
precondition(cancelled.magnitudeDB < -200)

// Shared electrical node: two 8 Ω drivers load one shared 8 Ω series resistor.
// Parallel driver load is 4 Ω, so the common output voltage must be 1/3 V.
let sharedNetwork = CrossoverNetwork(branches: [
    DriverBranch(driver: directDriverA, outputNode: "SHARED", components: [
        CircuitComponent(name: "Common series resistor", kind: .resistor, valueSI: 8, nodeA: "IN", nodeB: "SHARED")
    ]),
    DriverBranch(driver: directDriverB, outputNode: "SHARED")
])
let sharedLevels = try CrossoverSolver.response(network: sharedNetwork, frequencies: [1000])
let driverZ = directDriverA.freeAirImpedance(at: 1000)
let parallelLoad = driverZ / 2
let expectedVoltage = parallelLoad / (ComplexValue(8) + parallelLoad)
let expectedSharedDB = 90 + 20 * log10(expectedVoltage.magnitude / 2.83)
precondition(abs(sharedLevels[0][0].magnitudeDB - expectedSharedDB) < 0.01)
precondition(abs(sharedLevels[1][0].magnitudeDB - expectedSharedDB) < 0.01)

// Text import: decimal comma and phase.
let imported = MeasurementTextParser.parse("""
# Frequency  SPL  Phase
20,0   -10,5   -45,0
100,0  82,2    12,5
1000,0 87,0    0,0
""", kind: .frequencyResponse)
precondition(imported.count == 3)
precondition(abs(imported[0].magnitude - (-10.5)) < 0.001)
precondition(imported[0].phaseDegrees != nil)
let impedance = MeasurementTextParser.parse("100\t12,4\t-23,5\n1000\t8,0\t2,0", kind: .impedance)
precondition(impedance.count == 2 && impedance[0].phaseDegrees == -23.5)

print("Engine 0.5 smoke tests passed: nodal solver, divider, sealed alignment, import and coherent acoustic sum.")
