import Foundation
import SwingMotion

for trace in Fixture.allCases {
    do {
        let result = try Analyzer.analyze(trace.samples)
        let peak = result.peakRotation.map { String(format: "%.2f rad/s", $0) } ?? "withheld"
        print(trace.rawValue, String(format: "%.2f:1", result.tempo),
              result.tempoConfidence.rawValue, peak)
    } catch {
        print(trace.rawValue, error)
    }
}
