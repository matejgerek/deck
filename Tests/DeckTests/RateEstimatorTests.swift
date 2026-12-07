@testable import DeckCapture
import Foundation
import Testing

struct RateEstimatorTests {
    @Test func exactRateNeverChanges() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 120, rate: 48_000)
        #expect(delivery.decisions.isEmpty)
        #expect(estimator.rate == 48_000)
    }

    @Test func halfRateDeliverySnapsTo24k() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 60, rate: 24_000)
        #expect(delivery.decisions.map(\.rate) == [24_000])
        #expect((delivery.decisions.first?.time ?? .infinity) < 12)
        #expect(estimator.rate == 24_000)
    }

    @Test func followsASwitchMidStreamAndBack() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery(chunk: 480)
        delivery.run(&estimator, seconds: 30, rate: 48_000)
        delivery.run(&estimator, seconds: 30, rate: 24_000)
        delivery.run(&estimator, seconds: 30, rate: 48_000)
        #expect(delivery.decisions.map(\.rate) == [24_000, 48_000])
        let times = delivery.decisions.map(\.time)
        #expect(times.count == 2)
        if times.count == 2 {
            #expect(times[0] > 30 && times[0] < 40)
            #expect(times[1] > 60 && times[1] < 70)
        }
    }

    @Test func tellsNeighbouringRatesApart() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 30, rate: 44_100)
        #expect(delivery.decisions.map(\.rate) == [44_100])

        var narrowband = RateEstimator(rate: 24_000)
        var call = FrameDelivery(chunk: 240)
        call.run(&narrowband, seconds: 30, rate: 16_000)
        #expect(call.decisions.map(\.rate) == [16_000])
    }

    @Test func ignoresJitterAndLargeCallbackBatches() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery(chunk: 4_800, jitter: 0.045)
        delivery.run(&estimator, seconds: 300, rate: 48_000)
        #expect(delivery.decisions.isEmpty)

        var bluetooth = RateEstimator(rate: 16_000)
        var batches = FrameDelivery(chunk: 2_048, jitter: 0.045)
        batches.run(&bluetooth, seconds: 300, rate: 16_000)
        #expect(batches.decisions.isEmpty)
    }

    @Test func detectsTheRealRateDespiteJitter() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery(chunk: 1_024, jitter: 0.045)
        delivery.run(&estimator, seconds: 60, rate: 24_000)
        #expect(delivery.decisions.map(\.rate) == [24_000])
    }

    @Test func ignoresAStartupBurst() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 0.2, rate: 48_000)
        delivery.burst(96_000)
        delivery.run(&estimator, seconds: 0.5, rate: 48_000)
        delivery.burst(48_000)
        delivery.run(&estimator, seconds: 60, rate: 48_000)
        #expect(delivery.decisions.isEmpty)
    }

    @Test func ignoresALateOneOffBurst() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 20, rate: 48_000)
        delivery.burst(240_000)
        delivery.run(&estimator, seconds: 30, rate: 48_000)
        #expect(delivery.decisions.isEmpty)
    }

    @Test func ignoresAStallFollowedByCatchUp() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 20, rate: 48_000)
        delivery.run(&estimator, seconds: 3, rate: 0)
        delivery.burst(144_000)
        delivery.run(&estimator, seconds: 30, rate: 48_000)
        #expect(delivery.decisions.isEmpty)
    }

    @Test func ignoresStallsThatLoseAudio() {
        for stall in [1.0, 2.5, 4.0, 8.0] {
            var estimator = RateEstimator(rate: 48_000)
            var delivery = FrameDelivery()
            delivery.run(&estimator, seconds: 20, rate: 48_000)
            delivery.run(&estimator, seconds: stall, rate: 0)
            delivery.run(&estimator, seconds: 30, rate: 48_000)
            #expect(delivery.decisions.isEmpty)
        }
    }

    @Test func ignoresShortDropouts() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        for _ in 0..<10 {
            delivery.run(&estimator, seconds: 6, rate: 48_000)
            delivery.run(&estimator, seconds: 0.5, rate: 0)
        }
        #expect(delivery.decisions.isEmpty)
    }

    @Test func ignoresSlowCatchUpAfterAStall() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 20, rate: 48_000)
        delivery.run(&estimator, seconds: 2, rate: 0)
        delivery.run(&estimator, seconds: 2, rate: 96_000)
        delivery.run(&estimator, seconds: 30, rate: 48_000)
        #expect(delivery.decisions.isEmpty)
    }

    @Test func keepsTheRateAfterAStallOnceDeliveryResumes() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 20, rate: 24_000)
        delivery.run(&estimator, seconds: 5, rate: 0)
        delivery.run(&estimator, seconds: 30, rate: 24_000)
        #expect(delivery.decisions.map(\.rate) == [24_000])
    }

    @Test func adoptedRateIsNotUndone() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 3, rate: 24_000)
        estimator.adopt(24_000)
        delivery.run(&estimator, seconds: 60, rate: 24_000)
        #expect(delivery.decisions.isEmpty)
        #expect(estimator.rate == 24_000)
    }

    @Test func restartsWhenTheCounterGoesBackwards() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 20, rate: 48_000)
        #expect(estimator.observe(frames: 0, at: delivery.time + 0.1) == nil)
        #expect(estimator.measured == nil)
    }

    @Test func offStandardRatesAreLeftAlone() {
        var estimator = RateEstimator(rate: 48_000)
        var delivery = FrameDelivery()
        delivery.run(&estimator, seconds: 60, rate: 40_000)
        #expect(delivery.decisions.isEmpty)
    }
}
