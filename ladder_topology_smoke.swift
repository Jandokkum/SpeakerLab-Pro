import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}

var driver = Driver()
driver.name = "Ladder test"
let parts = [
    CrossoverPart(kind: "Spoel", value: 1.0, unit: "mH", connection: "Serie"),
    CrossoverPart(kind: "Condensator", value: 10.0, unit: "µF", connection: "Parallel"),
    CrossoverPart(kind: "Spoel", value: 0.5, unit: "mH", connection: "Serie"),
    CrossoverPart(kind: "Condensator", value: 4.7, unit: "µF", connection: "Parallel")
]
var project = SpeakerProject()
project.branches = [ProjectDriverBranch(driver: driver, parts: parts)]
let branch = try ProjectCrossoverAdapter.network(from: project).branches[0]
require(branch.components.count == 4, "Expected four network components")
require(branch.components[0].nodeA == "IN" && branch.components[0].nodeB != "IN", "First series component must advance from IN")
require(branch.components[1].nodeA == branch.components[0].nodeB && branch.components[1].nodeB == "0", "First shunt must connect at first intermediate node")
require(branch.components[2].nodeA == branch.components[1].nodeA && branch.components[2].nodeB == branch.outputNode, "Second series component must advance to output")
require(branch.components[3].nodeA == branch.outputNode && branch.components[3].nodeB == "0", "Final shunt must connect at output node")
print("Ladder topology 1.0 passed: ordered series/shunt nodes, output node and ground connections.")
