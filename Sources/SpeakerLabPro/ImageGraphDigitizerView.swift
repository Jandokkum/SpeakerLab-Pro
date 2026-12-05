import SwiftUI
import AppKit

struct ImageGraphDigitizerView: View {
    let image: NSImage
    let onImport: ([MeasurementPoint]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var minimumFrequency = 20.0
    @State private var maximumFrequency = 20000.0
    @State private var minimumValue = -20.0
    @State private var maximumValue = 110.0
    @State private var samples: [CGPoint] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Grafiek digitaliseren").font(.title2.bold())
            Text("Vul eerst de schaalgrenzen van de grafiek in. Klik daarna op de curve om meetpunten toe te voegen. De frequentie-as wordt logaritmisch geïnterpreteerd.")
                .font(.callout).foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    numericField("Frequentie vanaf (Hz)", value: $minimumFrequency)
                    numericField("Frequentie tot (Hz)", value: $maximumFrequency)
                }
                GridRow {
                    numericField("Niveau vanaf (dB/Ω)", value: $minimumValue)
                    numericField("Niveau tot (dB/Ω)", value: $maximumValue)
                }
            }
            GeometryReader { proxy in
                let rect = fittedRect(imageSize: image.size, in: proxy.size)
                ZStack(alignment: .topLeading) {
                    Color.black.opacity(0.25)
                    Image(nsImage: image)
                        .resizable()
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                    ForEach(Array(samples.enumerated()), id: \.offset) { _, point in
                        Circle().fill(Color.cyan).frame(width: 9, height: 9)
                            .overlay(Circle().stroke(.black, lineWidth: 1))
                            .position(x: rect.minX + point.x * rect.width, y: rect.minY + point.y * rect.height)
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onEnded { event in
                    guard rect.contains(event.location) else { return }
                    let x = min(1, max(0, (event.location.x - rect.minX) / rect.width))
                    let y = min(1, max(0, (event.location.y - rect.minY) / rect.height))
                    samples.append(CGPoint(x: x, y: y))
                })
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(minHeight: 360)
            HStack {
                Text("\(samples.count) punten geselecteerd").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Laatste punt wissen") { if !samples.isEmpty { samples.removeLast() } }
                    .disabled(samples.isEmpty)
                Button("Alles wissen") { samples.removeAll() }.disabled(samples.isEmpty)
                Button("Annuleren") { dismiss() }
                Button("Importeer punten") {
                    let points = samples.map { sample -> MeasurementPoint in
                        let frequency = minimumFrequency * pow(maximumFrequency / minimumFrequency, sample.x)
                        let value = maximumValue - sample.y * (maximumValue - minimumValue)
                        return MeasurementPoint(frequency: frequency, value: value)
                    }.sorted { $0.frequency < $1.frequency }
                    onImport(points)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(samples.count < 2 || minimumFrequency <= 0 || maximumFrequency <= minimumFrequency || maximumValue <= minimumValue)
            }
        }
        .padding(18)
        .frame(minWidth: 850, minHeight: 620)
    }

    private func numericField(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title).font(.caption).frame(width: 145, alignment: .leading)
            TextField(title, value: value, format: .number)
                .textFieldStyle(.roundedBorder).frame(width: 110)
        }
    }

    private func fittedRect(imageSize: NSSize, in size: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return CGRect(origin: .zero, size: size) }
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }
}
