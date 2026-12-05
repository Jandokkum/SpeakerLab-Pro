import Foundation

func close(_ a: Double, _ b: Double, tolerance: Double = 1e-6) -> Bool {
    abs(a - b) <= tolerance
}

var base = SpeakerProject()
base.boxType = "Vrije lucht"
base.branches[0].driver.name = "Woofer"
base.branches[0].driver.sensitivity = 87
base.branches[0].parts = []

var secondDriver = Driver()
secondDriver.name = "Tweeter"
secondDriver.fs = 900
secondDriver.qts = 0.4
secondDriver.qes = 0.45
secondDriver.qms = 4.0
secondDriver.sensitivity = 87
var twoWay = base
twoWay.branches.append(ProjectDriverBranch(
    driver: secondDriver,
    crossoverHz: 2500,
    parts: []
))

let directNetwork = try ProjectCrossoverAdapter.network(from: twoWay)
precondition(directNetwork.branches.count == 2)
precondition(directNetwork.branches[0].outputNode == "IN")
precondition(directNetwork.branches[1].outputNode == "IN")

let directResult = try ProjectCrossoverAdapter.simulate(twoWay, frequencies: [1000, 2500, 5000])
precondition(directResult.branches.count == 2)
precondition(directResult.combinedResponse.count == 3)
precondition(directResult.inputImpedance.count == 3)
// Two identical acoustic outputs with same phase add coherently to +6.02 dB.
precondition(close(directResult.combinedResponse[1].value - directResult.branches[0].response[1].value, 20 * log10(2), tolerance: 1e-5))
// Two equal 6.2-ohm driver loads in parallel at input.
precondition(directResult.inputImpedance[1].value < 10.0)

var inverted = twoWay
inverted.branches[1].driver.polarity = -1
let invertedResult = try ProjectCrossoverAdapter.simulate(inverted, frequencies: [2500])
precondition(invertedResult.combinedResponse[0].value < -200)

// A realistic two-way starting topology: woofer series L + shunt C,
// tweeter series C + shunt L. Every branch has separate internal nodes.
var filtered = twoWay
filtered.branches[0].parts = [
    CrossoverPart(kind: "Spoel", value: 1.0, unit: "mH", connection: "Serie"),
    CrossoverPart(kind: "Condensator", value: 22.0, unit: "µF", connection: "Parallel")
]
filtered.branches[1].parts = [
    CrossoverPart(kind: "Condensator", value: 6.8, unit: "µF", connection: "Serie"),
    CrossoverPart(kind: "Spoel", value: 0.33, unit: "mH", connection: "Parallel")
]
let filteredNetwork = try ProjectCrossoverAdapter.network(from: filtered)
precondition(filteredNetwork.branches.count == 2)
precondition(filteredNetwork.branches[0].components.count == 2)
precondition(filteredNetwork.branches[1].components.count == 2)
let nodes0 = Set(filteredNetwork.branches[0].components.flatMap { [$0.nodeA, $0.nodeB] })
let nodes1 = Set(filteredNetwork.branches[1].components.flatMap { [$0.nodeA, $0.nodeB] })
precondition(nodes0.intersection(nodes1).isEmpty || nodes0.intersection(nodes1) == Set(["IN", "0"]))
let filteredResult = try ProjectCrossoverAdapter.simulate(filtered, frequencies: FrequencyGrid.logarithmic(from: 20, to: 20000, count: 181))
precondition(filteredResult.branches.count == 2)
precondition(filteredResult.combinedResponse.count == 181)
precondition(filteredResult.inputImpedance.allSatisfy { $0.value.isFinite && $0.value > 0 })
// The chosen low-pass woofer branch should dominate at 100 Hz, and the high-pass
// tweeter branch should dominate at 10 kHz.
let lowIndex = 0
let highIndex = 180
precondition(filteredResult.branches[0].response[lowIndex].value > filteredResult.branches[1].response[lowIndex].value)
precondition(filteredResult.branches[1].response[highIndex].value > filteredResult.branches[0].response[highIndex].value)

// Older project JSON (0.7 and earlier) migrates its one driver/filter into branch 1.
let legacyJSON = """
{
 "name":"Legacy 0.7",
 "driver":{"name":"Old woofer","fs":38,"qts":0.36,"vas":22,"re":6.0,"sd":120},
 "boxType":"Gesloten","volume":12,"tuning":40,"portDiameter":5,
 "targetQtc":0.707,"crossover":3200,
 "parts":[{"kind":"Spoel","value":0.33,"unit":"mH","connection":"Serie"}]
}
"""
let migrated = try JSONDecoder().decode(SpeakerProject.self, from: Data(legacyJSON.utf8))
precondition(migrated.branches.count == 1)
precondition(migrated.branches[0].driver.name == "Old woofer")
precondition(migrated.branches[0].crossoverHz == 3200)
precondition(migrated.branches[0].parts.count == 1)
precondition(migrated.branches[0].driver.qes > 0)

let encoded = try JSONEncoder().encode(filtered)
let restored = try JSONDecoder().decode(SpeakerProject.self, from: encoded)
precondition(restored.branches.count == 2)
precondition(restored.branches[1].driver.name == "Tweeter")
precondition(restored.branches[0].parts[0].value == 1.0)
precondition(restored.branches[1].crossoverHz == 2500)

print("Multiway regression passed: shared-source two-branch network, coherent summation, polarity, isolated filter nodes, input impedance, legacy migration and persistence.")
