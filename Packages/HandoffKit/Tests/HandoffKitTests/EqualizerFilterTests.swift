import Foundation
import Testing

@testable import HandoffKit

@Suite struct EqualizerFilterTests {
    private let sampleRate = 48_000.0

    /// The filter's gain in decibels at one frequency, from its coefficients.
    private func response(_ c: ArraySlice<Float>, at frequency: Double) -> Double {
        let c = c.map(Double.init)
        let w = 2 * Double.pi * frequency / sampleRate
        func magnitude(_ x0: Double, _ x1: Double, _ x2: Double) -> Double {
            let re = x0 + x1 * cos(w) + x2 * cos(2 * w)
            let im = -(x1 * sin(w) + x2 * sin(2 * w))
            return (re * re + im * im).squareRoot()
        }
        return 20 * log10(magnitude(c[0], c[1], c[2]) / magnitude(1, c[3], c[4]))
    }

    private func gain(of gains: [Float], at frequency: Double) -> Double {
        let c = EqualizerFilter.coefficients(gains: gains, sampleRate: sampleRate)
        return EqualizerFilter.frequencies.indices.reduce(0) { total, band in
            total + response(c[(band * 5)..<(band * 5 + 5)], at: frequency)
        }
    }

    @Test func flatChangesNothing() {
        for frequency in [20.0, 100, 1_000, 10_000, 20_000] {
            #expect(abs(gain(of: Array(repeating: 0, count: 10), at: frequency)) < 0.01)
        }
    }

    @Test func eachMiddleBandReachesItsGainAtItsCenter() {
        for band in 1..<9 {
            var gains = [Float](repeating: 0, count: 10)
            gains[band] = 12
            #expect(abs(gain(of: gains, at: EqualizerFilter.frequencies[band]) - 12) < 0.1)
        }
    }

    @Test func outerBandsReachMostOfTheirGain() {
        var gains = [Float](repeating: 0, count: 10)
        gains[0] = 12
        #expect(gain(of: gains, at: 32) > 9)
        gains = [Float](repeating: 0, count: 10)
        gains[9] = 12
        #expect(gain(of: gains, at: 16_000) > 10)
    }

    @Test func theLargestBoostIsTakenBackAtTheInput() {
        var gains = [Float](repeating: 0, count: 10)
        gains[3] = 6
        gains[5] = -12
        let c = EqualizerFilter.coefficients(gains: gains, sampleRate: sampleRate)
        #expect(abs(Double(c[50]) - pow(10, -6.0 / 20)) < 0.0001)
    }
}
