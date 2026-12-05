import Foundation

var project = SpeakerProject()
project.name = "Generated multi-order crossover smoke"
project.branches[0].driver.name = "Woofer"
project.branches[0].driver.re = 6.2
project.branches[0].driver.fs = 45
project.branches[0].driver.qts = 0.35
project.branches[0].driver.qes = 0.38
project.branches[0].driver.qms = 4.0
project.branches[0].crossoverHz = 2500
project.branches[0].filterTarget = FilterTarget.lowPass.rawValue
project.branches[0].filterOrder = 4
project.branches[0].filterAlignment = FilterAlignment.butterworth.rawValue
project.branches[0].parts = try FilterSynthesis.design(
    target: .lowPass, order: 4, alignment: .butterworth,
    frequencyHz: 2500, impedanceOhms: 6.2
).parts

var tweeter = Driver()
tweeter.name = "Tweeter"
tweeter.fs = 800
tweeter.qts = 0.4
tweeter.qes = 0.45
tweeter.qms = 4.0
tweeter.re = 6.0
tweeter.sensitivity = 90
var highBranch = ProjectDriverBranch(driver: tweeter, crossoverHz: 2500, parts: [])
highBranch.filterTarget = FilterTarget.highPass.rawValue
highBranch.filterOrder = 3
highBranch.filterAlignment = FilterAlignment.butterworth.rawValue
highBranch.parts = try FilterSynthesis.design(
    target: .highPass, order: 3, alignment: .butterworth,
    frequencyHz: 2500, impedanceOhms: 6.0
).parts
project.branches.append(highBranch)

let frequencies = [100.0, 500.0, 2500.0, 5000.0, 10000.0]
let simulation = try ProjectCrossoverAdapter.simulate(project, frequencies: frequencies)
precondition(simulation.branches.count == 2)
precondition(simulation.combinedResponse.count == frequencies.count)
precondition(simulation.inputImpedance.count == frequencies.count)
precondition(simulation.combinedResponse.allSatisfy { $0.value.isFinite })
precondition(simulation.inputImpedance.allSatisfy { $0.value.isFinite && $0.value > 0 })

let encoded = try JSONEncoder().encode(project)
let decoded = try JSONDecoder().decode(SpeakerProject.self, from: encoded)
precondition(decoded.branches[0].filterOrder == 4 && decoded.branches[0].parts.count == 4)
precondition(decoded.branches[1].filterOrder == 3 && decoded.branches[1].parts.count == 3)
print("Generated filter network 1.1 passed: 3rd/4th-order LP/HP branches solve together, produce finite SPL/Z, and persist settings.")
