import Foundation

let oldJSON = """
{
  "name": "Oud project",
  "driver": {"name":"SEAS","fs":42,"qts":0.36,"vas":18,"re":6.1,"sd":88},
  "boxType": "Gesloten",
  "volume": 12,
  "tuning": 40,
  "portDiameter": 5,
  "targetQtc": 0.707,
  "crossover": 3200,
  "parts": [{"id":"00000000-0000-0000-0000-000000000001","kind":"Spoel","value":0.33,"unit":"mH","connection":"Serie"}]
}
"""
let oldProject = try JSONDecoder().decode(SpeakerProject.self, from: Data(oldJSON.utf8))
precondition(oldProject.name == "Oud project")
precondition(oldProject.responseMeasurements.isEmpty)
precondition(oldProject.parts.count == 1)

var project = oldProject
project.responseMeasurements = [
    SavedMeasurementPoint(frequency: 100, value: 82.4, phaseDegrees: -12.0),
    SavedMeasurementPoint(frequency: 1000, value: 87.1, phaseDegrees: 3.5)
]
project.impedanceMeasurements = [SavedMeasurementPoint(frequency: 1000, value: 7.8, phaseDegrees: 1.0)]
let data = try JSONEncoder().encode(project)
let restored = try JSONDecoder().decode(SpeakerProject.self, from: data)
precondition(restored.responseMeasurements.count == 2)
precondition(restored.responseMeasurements[0].phaseDegrees == -12.0)
precondition(restored.impedanceMeasurements.first?.value == 7.8)
precondition(restored.parts[0].value == 0.33)
print("Project persistence 0.6 passed: legacy JSON migration and measurement round-trip.")
