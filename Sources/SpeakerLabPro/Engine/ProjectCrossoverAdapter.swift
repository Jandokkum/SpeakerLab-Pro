import Foundation

struct ProjectBranchSimulation {
    let branchID: UUID
    let driverName: String
    let response: [MeasurementPoint]
}

struct ProjectNetworkSimulation {
    let branches: [ProjectBranchSimulation]
    let combinedResponse: [MeasurementPoint]
    let inputImpedance: [MeasurementPoint]
}

enum ProjectCrossoverAdapter {
    static func network(from project: SpeakerProject) throws -> CrossoverNetwork {
        let projectBranches = project.branches.isEmpty
            ? [ProjectDriverBranch(driver: project.driver, parts: project.parts)]
            : project.branches
        // For a shared chamber with approximately in-phase, similarly sized drivers,
        // the symmetric-mode equivalent compliance per driver is Vb / N. This is
        // materially better than assigning the full enclosure volume to every branch.
        // It remains an approximation: cross-coupled pressure for dissimilar drivers
        // and frequency-dependent branch phase is not yet solved as a full matrix.
        let equivalentVolumePerDriver = project.volume / Double(max(projectBranches.count, 1))

        let branches = try projectBranches.map { projectBranch -> DriverBranch in
            let d = projectBranch.driver
            let parameters = DriverParameters(
                name: d.name,
                fsHz: d.fs,
                qes: d.qes,
                qms: d.qms,
                qts: d.qts,
                vasLitres: d.vas,
                reOhms: d.re,
                leMilliHenry: d.le,
                sdCm2: d.sd,
                sensitivityDB: d.sensitivity,
                acousticOffsetMM: d.acousticOffset,
                polarity: d.polarity,
                enclosure: project.boxType == "Vrije lucht" ? nil : EnclosureParameters(
                    kind: project.boxType == "Gesloten" ? .sealed : .bassReflex,
                    volumeLitres: equivalentVolumePerDriver,
                    tuningHz: project.tuning,
                    portDiameterCM: project.portDiameter,
                    ql: project.lossQL,
                    qa: project.lossQA,
                    qp: project.lossQP
                )
            )

            // Component order defines a real ladder: series parts advance to a new
            // node; a parallel part connects from the current node to ground.
            // This preserves the classic L-C-L-C / C-L-C-L sequence.
            let prefix = "B_\(projectBranch.id.uuidString.replacingOccurrences(of: "-", with: ""))"
            let seriesCount = projectBranch.parts.filter { $0.connection != "Parallel" }.count
            let outputNode = seriesCount == 0 ? "IN" : "\(prefix)_OUT"
            var seriesIndex = 0
            var currentNode = "IN"

            let components = try projectBranch.parts.map { part -> CircuitComponent in
                let kind: ComponentKind
                let valueSI: Double
                switch part.kind.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                case "weerstand", "resistor", "r":
                    kind = .resistor
                    valueSI = part.value * unitScale(part.unit, allowed: ["Ω": 1.0, "ohm": 1.0, "kΩ": 1000.0, "kohm": 1000.0])
                case "condensator", "capacitor", "c":
                    kind = .capacitor
                    valueSI = part.value * unitScale(part.unit, allowed: ["F": 1.0, "mF": 1e-3, "µF": 1e-6, "uF": 1e-6, "nF": 1e-9, "pF": 1e-12])
                case "spoel", "inductor", "l":
                    kind = .inductor
                    valueSI = part.value * unitScale(part.unit, allowed: ["H": 1.0, "mH": 1e-3, "µH": 1e-6, "uH": 1e-6])
                default:
                    throw EngineError.invalidComponent(part.kind)
                }
                guard valueSI > 0, valueSI.isFinite else {
                    throw EngineError.invalidComponent(part.kind)
                }

                if part.connection == "Parallel" {
                    return CircuitComponent(name: part.kind, kind: kind, valueSI: valueSI,
                                            nodeA: currentNode, nodeB: "0")
                } else {
                    seriesIndex += 1
                    let nextNode = seriesIndex == seriesCount ? outputNode : "\(prefix)_SER\(seriesIndex)"
                    let component = CircuitComponent(name: part.kind, kind: kind, valueSI: valueSI,
                                                      nodeA: currentNode, nodeB: nextNode)
                    currentNode = nextNode
                    return component
                }
            }

            return DriverBranch(id: projectBranch.id, driver: parameters,
                                outputNode: outputNode, components: components)
        }
        return CrossoverNetwork(branches: branches)
    }

    private static func unitScale(_ unit: String, allowed: [String: Double]) -> Double {
        allowed[unit.trimmingCharacters(in: .whitespacesAndNewlines)] ?? .nan
    }

    static func simulate(_ project: SpeakerProject, frequencies: [Double]) throws -> ProjectNetworkSimulation {
        let network = try network(from: project)
        let branchResults = try CrossoverSolver.response(network: network, frequencies: frequencies)
        let combined = try CrossoverSolver.combinedResponse(network: network, frequencies: frequencies)
        let projectBranches = project.branches.isEmpty
            ? [ProjectDriverBranch(driver: project.driver, parts: project.parts)]
            : project.branches

        let branchModels = zip(projectBranches, branchResults).map { projectBranch, samples in
            ProjectBranchSimulation(
                branchID: projectBranch.id,
                driverName: projectBranch.driver.name,
                response: samples.map {
                    MeasurementPoint(frequency: $0.frequencyHz, value: $0.magnitudeDB, phaseDegrees: $0.phaseDegrees)
                }
            )
        }
        let combinedPoints = combined.map {
            MeasurementPoint(frequency: $0.frequencyHz, value: $0.magnitudeDB, phaseDegrees: $0.phaseDegrees)
        }
        let inputPoints = (branchResults.first ?? []).map {
            MeasurementPoint(frequency: $0.frequencyHz, value: $0.inputImpedanceOhms, phaseDegrees: nil)
        }
        return ProjectNetworkSimulation(
            branches: branchModels,
            combinedResponse: combinedPoints,
            inputImpedance: inputPoints
        )
    }
}
