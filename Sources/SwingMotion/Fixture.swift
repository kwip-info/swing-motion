import Foundation

public enum Fixture: String, CaseIterable, Sendable {
    case clean, vibration, impactNoise, incomplete

    public var samples: [Sample] {
        (0...160).map { i in
            let t = Double(i) / 100
            var rate = 0.03
            if (25...85).contains(i) {
                rate += 4 * sin(.pi * Double(i - 25) / 60)
            } else if (86...115).contains(i) {
                rate += 12 * sin(.pi * Double(i - 85) / 30)
            }
            let noisy = (self == .vibration && (94...99).contains(i))
                || (self == .impactNoise && (104...109).contains(i))
            if noisy { rate += i.isMultiple(of: 2) ? 2 : -2 }
            let pulse = self == .incomplete ? 0 : 3 * exp(-pow((t - 1.06) / 0.025, 2))
            return Sample(time: t, rotation: rate, acceleration: 0.02 + pulse, vibrating: noisy)
        }
    }
}
