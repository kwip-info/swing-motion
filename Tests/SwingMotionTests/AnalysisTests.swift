import Testing
@testable import SwingMotion

@Test func timing() throws {
    let result = try Analyzer.analyze(Fixture.clean.samples)
    #expect(abs(result.start - 0.28) < 0.011)
    #expect(abs(result.transition - 0.85) < 0.021)
    #expect(result.impactProxy == 1.06)
    #expect(result.finish > result.impactProxy)
    #expect(result.tempoConfidence == .clear)
    #expect(result.peakConfidence == .clear)
    #expect((11...13).contains(try #require(result.peakRotation)))
}

@Test func replay() throws {
    let sample = Fixture.clean.samples
    let result = try Analyzer.analyze(sample)
    #expect(try Analyzer.analyze(sample) == result)
    let shifted = sample.map { Sample(time: $0.time + 10, rotation: $0.rotation, acceleration: $0.acceleration) }
    let second = try Analyzer.analyze(shifted)
    #expect(abs(result.tempo - second.tempo) < 1e-9)
}

@Test func vibration() throws {
    let noisy = try Analyzer.analyze(Fixture.vibration.samples)
    let clean = try Analyzer.analyze(Fixture.clean.samples)
    #expect(noisy.tempo == clean.tempo)
    #expect(noisy.peakRotation == nil)
    #expect(noisy.tempoConfidence == .reduced)
    #expect(noisy.peakConfidence == .withheld)
}

@Test func badImpact() {
    #expect(throws: Rejection.contaminatedImpact) { try Analyzer.analyze(Fixture.impactNoise.samples) }
    #expect(throws: Rejection.ambiguousImpact) { try Analyzer.analyze(Fixture.incomplete.samples) }
}

@Test func sampling() {
    var samples = Fixture.clean.samples
    samples.remove(at: 51)
    #expect(throws: Rejection.timingGap) { try Analyzer.analyze(samples) }
    samples[10] = samples[9]
    #expect(throws: Rejection.timingGap) { try Analyzer.analyze(samples) }
}

@Test func invalidInput() {
    #expect(throws: Rejection.invalidSamples) { try Analyzer.analyze([]) }
    var samples = Fixture.clean.samples
    samples[7] = Sample(time: 0.07, rotation: .nan, acceleration: 0)
    #expect(throws: Rejection.invalidSamples) { try Analyzer.analyze(samples) }
}

@Test func bounds() {
    let samples = Fixture.clean.samples
    #expect(throws: Rejection.missingAddress) { try Analyzer.analyze(Array(samples.dropFirst(40))) }
    #expect(throws: Rejection.unfinished) { try Analyzer.analyze(Array(samples.prefix(120))) }
    #expect(throws: Rejection.missingPhases) { try Analyzer.analyze(Array(samples.prefix(80))) }
}

@Test func conflictingPulses() {
    var samples = Fixture.clean.samples
    let late = samples[116]
    samples[116] = Sample(time: late.time, rotation: late.rotation, acceleration: 2)
    #expect(throws: Rejection.ambiguousImpact) { try Analyzer.analyze(samples) }
}

@Test func constantBiasAndQuietNoise() throws {
    let adjusted = Fixture.clean.samples.enumerated().map { i, s in
        Sample(time: s.time, rotation: s.rotation + (i.isMultiple(of: 2) ? 0.04 : 0.0),
               acceleration: s.acceleration + 0.01)
    }
    let result = try Analyzer.analyze(adjusted)
    #expect(abs(result.tempo - 2.39) < 0.06)
}
