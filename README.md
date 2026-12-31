[![KWIP · Swing feedback](docs/golf-feedback.png)](https://kwip.info/work/golf-feedback/)

# Swing Motion

**When a vibration distorts the peak of a swing, can you still report the tempo?**

Replay the same synthetic swing four ways. A short disturbance during the downswing leaves enough timing information to estimate tempo. Move it closer to the suspected impact and the analyzer declines to report either number.

Swing Motion is a standalone Swift package, command-line replay and SwiftUI chart. I built it to illustrate a design decision from [Smarter Golf Swings](https://kwip.info/work/smarter-golf-swings/). Each measurement needs its own quality check.

[Designing golf swing feedback for Apple Watch](https://kwip.info/work/golf-feedback/) · [Trevor Ewert on LinkedIn](https://www.linkedin.com/in/trevor-ewert/) · [MIT license](LICENSE)

## Run it

Use a Mac with macOS 14 or later and a Swift 6 toolchain. Tested locally with Apple Swift 6.1.2. No package dependencies, sensors, accounts or recordings are required.

```bash
git clone https://github.com/kwip-info/swing-motion.git
cd swing-motion
swift test
swift run replay
swift run swing-trace
```

Select **Vibration**, then **Impact noise**. The orange band marks the known disturbance. The green curve appears when the analyzer accepts a reading.

![SwiftUI viewer showing reduced confidence in tempo and a withheld peak during vibration](docs/vibration.png)

| Synthetic input | Tempo | Peak angular speed | Decision |
| --- | --- | --- | --- |
| Clean | 2.39:1 | 11.90 rad/s | Both available |
| Vibration | 2.39:1 | Withheld | Reduced timing confidence |
| Impact noise | Withheld | Withheld | Vibration overlaps the impact proxy |
| Missing pulse | Withheld | Withheld | No distinct acceleration candidate |

## Use the library

Add the repository as a Swift package dependency and link the `SwingMotion` product. To try a different input, replace the fixture with an array of `Sample` values.

```swift
import SwingMotion

do {
    let reading = try Analyzer.analyze(Fixture.vibration.samples)
    print(reading.backswing, reading.downswing, reading.tempoConfidence)
    if let peak = reading.peakRotation {
        print("Filtered peak in rad/s", peak)
    }
} catch {
    print("No reading", error)
}
```

## How the decision works

1. [Generate the input](Sources/SwingMotion/Fixture.swift). Two sine lobes represent the backswing and downswing. A separate acceleration pulse peaks at 1.06 seconds. The noisy fixtures change the rotation values and explicitly mark the disturbed samples.
2. [Find the phases](Sources/SwingMotion/Analysis.swift). A centered five-sample mean smooths angular speed. The detector requires a quiet start, sustained movement, a valley between two bursts, a distinct acceleration pulse near the stronger burst and a return to rest. The centered filter uses future samples, so replay is offline.
3. **Compute tempo.** Divide the time from movement onset to the valley by the time from the valley to the impact proxy. Threshold crossings and smoothing shift those boundaries slightly from the ideal sine curves.
4. **Decide what to show.** Flagged vibration during motion suppresses the filtered peak. Within three samples of the impact proxy it also invalidates timing. The fixture supplies these flags. Detecting unknown vibration from raw samples is a separate problem.

## Input contract and limits

Pass one isolated swing with rest on both sides. Supply 60–500 ordered samples spaced 8–12 ms apart. Time is in seconds, rotation is a magnitude in rad/s (0–80), and user acceleration is a magnitude in g (0–32). Gaps, invalid numbers, implausible durations and ambiguous events throw a [Rejection](Sources/SwingMotion/Analysis.swift). Examples are in the [tests](Tests/SwingMotionTests/AnalysisTests.swift).

This educational model uses synthetic thresholds. Confidence labels describe rule outcomes and have no calibrated probability. An acceleration pulse is only an impact proxy. Angular speed does not establish clubhead speed, ball contact or distance. The package contains no consumer app code, personal recordings or device integrations. Field accuracy remains untested.

Copyright © 2026 KWIP LLC. Released under the [MIT license](LICENSE).
