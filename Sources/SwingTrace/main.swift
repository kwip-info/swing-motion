import SwiftUI
import Charts
import SwingMotion

@main
struct SwingTrace: App {
    var body: some Scene {
        WindowGroup("KWIP · Swing Motion") { TraceView() }
    }
}

struct TraceView: View {
    @State private var trace = Fixture.clean
    let teal = Color(red: 0.36, green: 0.92, blue: 0.77)

    var body: some View {
        let samples = trace.samples
        let analysis = Result { try Analyzer.analyze(samples) }
        VStack(alignment: .leading, spacing: 22) {
            Text("KWIP    /    MOTION LAB").font(.caption.bold()).tracking(2).foregroundStyle(teal)
            Text("One swing, two signals").font(.largeTitle.bold())
            HStack(spacing: 10) {
                choice("Clean", .clean)
                choice("Vibration", .vibration)
                choice("Impact noise", .impactNoise)
                choice("Missing pulse", .incomplete)
            }
            Chart {
                ForEach(samples.indices, id: \.self) { i in
                    let sample = samples[i]
                    LineMark(x: .value("Seconds", sample.time),
                             y: .value("Rotation", sample.rotation), series: .value("Trace", "Raw"))
                        .foregroundStyle(.white.opacity(0.4))
                    if sample.vibrating {
                        RuleMark(x: .value("Vibration", sample.time)).foregroundStyle(.orange.opacity(0.4))
                    }
                    if case let .success(reading) = analysis {
                        LineMark(x: .value("Seconds", sample.time),
                                 y: .value("Rotation", reading.filtered[i]), series: .value("Trace", "Filtered"))
                            .foregroundStyle(teal)
                    }
                }
                if case let .success(r) = analysis {
                    RuleMark(x: .value("Top", r.transition)).lineStyle(.init(dash: [4]))
                        .annotation { Text("Transition").font(.caption) }
                    RuleMark(x: .value("Impact proxy", r.impactProxy)).lineStyle(.init(dash: [4]))
                        .annotation { Text("Proxy").font(.caption) }
                }
            }
            .chartXAxisLabel("Time (s)").chartYAxisLabel("Rotation (rad/s)")
            .chartYScale(domain: 0...15).frame(minHeight: 230)
            switch analysis {
            case .success(let r):
                HStack(spacing: 36) {
                    metric("Tempo · " + r.tempoConfidence.rawValue, String(format: "%.2f:1", r.tempo))
                    metric("Peak rotation", r.peakRotation.map { String(format: "%.2f rad/s", $0) } ?? "Withheld")
                }
            case .failure(let error):
                metric("No reading", (error as? Rejection) == .contaminatedImpact
                       ? "Vibration overlaps the impact proxy." : "No distinct acceleration pulse.")
            }
            Text("Synthetic data   ·   Gray shows input, green shows filtered motion, orange marks vibration.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding(36).frame(minWidth: 760, minHeight: 570)
        .background(Color(red: 0.03, green: 0.08, blue: 0.15)).environment(\.colorScheme, .dark)
    }

    func choice(_ name: String, _ fixture: Fixture) -> some View {
        Button { trace = fixture } label: {
            Text(name).fontWeight(.medium).frame(maxWidth: .infinity).padding(.vertical, 9)
                .foregroundStyle(trace == fixture ? Color.black : Color.white)
                .background(trace == fixture ? teal : .white.opacity(0.1), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(trace == fixture ? .isSelected : [])
    }

    func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading) {
            Text(label).foregroundStyle(.secondary)
            Text(value).font(.title2.bold()).monospacedDigit().foregroundStyle(teal)
        }
    }
}
