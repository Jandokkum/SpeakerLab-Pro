import Foundation

let driver = DriverParameters(name: "Testwoofer", fsHz: 35, qes: 0.42, qms: 4.0, qts: 0.38,
                              vasLitres: 25, reOhms: 6.2, leMilliHenry: 0.5,
                              sdCm2: 132, sensitivityDB: 87)
let freeTransfer = driver.enclosureTransfer(at: 20)
var sealedDriver = driver
sealedDriver.enclosure = EnclosureParameters(kind: .sealed, volumeLitres: 18)
let sealedLow = sealedDriver.enclosureTransfer(at: 20)
let sealedMid = sealedDriver.enclosureTransfer(at: 1000)
precondition(sealedLow.magnitude < freeTransfer.magnitude + 1e-12)
precondition(sealedLow.magnitude < sealedMid.magnitude)
let sealedZ = sealedDriver.terminalImpedance(at: 80)
precondition(sealedZ.isFinite && sealedZ.magnitude > 0)
precondition(abs(sealedZ.magnitude - sealedDriver.freeAirImpedance(at: 80).magnitude) > 1e-4)

var ventedDriver = driver
ventedDriver.enclosure = EnclosureParameters(kind: .bassReflex, volumeLitres: 18, tuningHz: 42,
                                             portDiameterCM: 5, ql: 7, qa: 30, qp: 10)
let ventedTransfer = ventedDriver.enclosureTransfer(at: 42)
let ventedZ = ventedDriver.terminalImpedance(at: 42)
precondition(ventedTransfer.isFinite && ventedTransfer.magnitude > 0)
precondition(ventedZ.isFinite && ventedZ.magnitude > 0)
precondition(abs(ventedTransfer.magnitude - sealedDriver.enclosureTransfer(at: 42).magnitude) > 1e-5)
precondition(abs(ventedZ.magnitude - ventedDriver.freeAirImpedance(at: 42).magnitude) > 1e-4)

// End-to-end adapter check: enclosure selection changes both acoustic SPL and input impedance.
var project = SpeakerProject()
project.branches[0].parts = []
project.boxType = "Vrije lucht"
let freeSystem = try ProjectCrossoverAdapter.simulate(project, frequencies: [20, 42, 100, 1000])
project.boxType = "Gesloten"
project.volume = 18
let sealedSystem = try ProjectCrossoverAdapter.simulate(project, frequencies: [20, 42, 100, 1000])
project.boxType = "Basreflex"
project.tuning = 42
let ventedSystem = try ProjectCrossoverAdapter.simulate(project, frequencies: [10, 20, 42, 100, 1000])
precondition(sealedSystem.combinedResponse[0].value < freeSystem.combinedResponse[0].value)
precondition(abs(sealedSystem.inputImpedance[1].value - freeSystem.inputImpedance[1].value) > 1e-4)
precondition(abs(ventedSystem.combinedResponse[2].value - sealedSystem.combinedResponse[1].value) > 1e-4)
precondition(ventedSystem.combinedResponse[0].value < ventedSystem.combinedResponse[4].value)
precondition(ventedSystem.inputImpedance.allSatisfy { $0.value.isFinite && $0.value > 0 })

// Invalid enclosure values are rejected instead of silently falling back to free air.
project.volume = 0
let invalidNetwork = try ProjectCrossoverAdapter.network(from: project)
do {
    _ = try CrossoverSolver.response(network: invalidNetwork, frequencies: [42])
    preconditionFailure("Invalid enclosure should be rejected")
} catch EngineError.invalidEnclosure {
    // Expected validation path.
}


// Shared-chamber regression: two similar drivers in one enclosure must not each
// receive the entire project volume as an independent enclosure.
var sharedProject = SpeakerProject()
sharedProject.boxType = "Gesloten"
sharedProject.volume = 30
sharedProject.branches[0].parts = []
var secondBranch = sharedProject.branches[0]
secondBranch.id = UUID()
secondBranch.driver.name = "Tweede woofer"
sharedProject.branches.append(secondBranch)
let sharedNetwork = try ProjectCrossoverAdapter.network(from: sharedProject)
precondition(sharedNetwork.branches.count == 2)
for branch in sharedNetwork.branches {
    guard let enclosure = branch.driver.enclosure else { preconditionFailure("Shared enclosure missing") }
    precondition(abs(enclosure.volumeLitres - 15) < 1e-12,
                 "Each branch should use the symmetric-mode equivalent volume Vb/N")
}
let sharedResult = try ProjectCrossoverAdapter.simulate(sharedProject, frequencies: [25, 50, 100, 1000])
precondition(sharedResult.branches.count == 2)
precondition(sharedResult.combinedResponse.allSatisfy { $0.value.isFinite })

print("Enclosure tests passed: sealed and vented acoustic loading, terminal impedance, full adapter response, loss settings and invalid-input rejection.")
