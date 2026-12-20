import Foundation

/// Time in seconds, angular speed magnitude in rad/s and acceleration magnitude in g.
public struct Sample: Sendable, Equatable {
    public let time, rotation, acceleration: Double
    public let vibrating: Bool

    public init(time: Double, rotation: Double, acceleration: Double, vibrating: Bool = false) {
        self.time = time
        self.rotation = rotation
        self.acceleration = acceleration
        self.vibrating = vibrating
    }
}

public enum Rejection: Error, Equatable {
    case invalidSamples, timingGap, missingAddress, missingPhases
    case ambiguousImpact, contaminatedImpact, implausibleTiming, unfinished
}

public struct Reading: Sendable, Equatable {
    public enum Confidence: String, Sendable { case clear, reduced, withheld }
    public let start, transition, impactProxy, finish: Double
    public var backswing: Double { transition - start }
    public var downswing: Double { impactProxy - transition }
    public var tempo: Double { backswing / downswing }
    public let tempoConfidence: Confidence
    public let peakRotation: Double?
    public var peakConfidence: Confidence { peakRotation == nil ? .withheld : .clear }
    public let filtered: [Double]
}

public enum Analyzer {
    public static let version = "1.0.0"

    /// Analyze one bounded window sampled near 100 Hz, including rest on both sides.
    public static func analyze(_ samples: [Sample]) throws -> Reading {
        guard (60...500).contains(samples.count), samples.allSatisfy({
            $0.time.isFinite && (0...80).contains($0.rotation)
                && (0...32).contains($0.acceleration)
        }) else { throw Rejection.invalidSamples }
        for (a, b) in zip(samples, samples.dropFirst()) {
            guard (0.008...0.012).contains(b.time - a.time) else { throw Rejection.timingGap }
        }

        // Symmetric offline smoothing preserves the timing of isolated peaks.
        let indices = samples.indices
        let filtered = indices.map { i in
            let window = max(0, i - 2)...min(samples.count - 1, i + 2)
            return samples[window].reduce(0.0) { $0 + $1.rotation } / Double(window.count)
        }
        guard filtered.prefix(10).allSatisfy({ $0 < 0.5 }) else { throw Rejection.missingAddress }
        guard let start = indices.dropLast(4).first(where: { i in
            filtered[i...i+4].allSatisfy { $0 >= 0.6 }
        }), let burst = indices.max(by: { filtered[$0] < filtered[$1] }),
            filtered[burst] >= 5, burst > start + 20,
            let top = (start+10..<burst).last(where: { filtered[$0] < 1.2 }),
            let valley = (start+10...top).min(by: { filtered[$0] < filtered[$1] }),
            filtered[start..<valley].contains(where: { $0 >= 2 })
        else { throw Rejection.missingPhases }

        let candidates = (burst..<min(samples.count, burst + 21)).filter {
            samples[$0].acceleration >= 1.5
        }
        guard let hit = candidates.max(by: { samples[$0].acceleration < samples[$1].acceleration }),
              candidates.allSatisfy({ abs($0 - hit) <= 5 }), hit + 3 < samples.count
        else { throw Rejection.ambiguousImpact }
        guard !samples[hit-3...hit+3].contains(where: \.vibrating) else {
            throw Rejection.contaminatedImpact
        }
        guard let finish = indices.dropFirst(hit + 1).dropLast(9).first(where: { i in
            filtered[i...i+9].allSatisfy { $0 < 0.5 }
        }) else { throw Rejection.unfinished }

        let back = samples[valley].time - samples[start].time
        let down = samples[hit].time - samples[valley].time
        guard (0.20...2).contains(back), (0.05...0.75).contains(down) else {
            throw Rejection.implausibleTiming
        }
        let noisy = samples[start-2...finish].contains(where: \.vibrating)
        return Reading(start: samples[start].time, transition: samples[valley].time,
                       impactProxy: samples[hit].time, finish: samples[finish].time,
                       tempoConfidence: noisy ? .reduced : .clear,
                       peakRotation: noisy ? nil : filtered[burst], filtered: filtered)
    }
}
