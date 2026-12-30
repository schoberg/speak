import Testing
@testable import SpeakCore

struct ChannelLevelsTests {
    /// Lays the channels out as separate buffers, the way the audio engine delivers them.
    private func loudest(_ channels: [[Float]]) -> (rms: Float, peak: Float) {
        let buffers = channels.map { samples in
            let buffer = UnsafeMutableBufferPointer<Float>.allocate(capacity: samples.count)
            _ = buffer.initialize(from: samples)
            return buffer
        }
        defer { buffers.forEach { $0.deallocate() } }
        return buffers.map { $0.baseAddress! }.withUnsafeBufferPointer {
            ChannelLevels.loudest($0.baseAddress!, channelCount: channels.count, frameCount: channels[0].count)
        }
    }

    @Test func monoMeasuresItsOnlyChannel() {
        let level = loudest([[0.5, -0.5, 0.5, -0.5]])
        #expect(level.rms == 0.5)
        #expect(level.peak == 0.5)
    }

    @Test func aVoiceOnTheSecondChannelCounts() {
        let level = loudest([[0, 0, 0, 0], [0.5, -0.5, 0.5, -0.5]])
        #expect(level.rms == 0.5) // Not averaged down by the silent channel.
        #expect(level.peak == 0.5)
        // Loud enough to pass the silence check, which the first channel alone never was.
        #expect(LevelMeterScale.dBFS(rms: level.peak) > Int(Constants.silenceDBFS))
    }

    @Test func theLoudestChannelWinsWhereverItIs() {
        let quiet: [Float] = [0.1, -0.1], loud: [Float] = [0.25, -0.75], silent: [Float] = [0, 0]
        for channels in [[loud, quiet, silent], [quiet, loud, silent], [silent, quiet, loud]] {
            let level = loudest(channels)
            #expect(level.peak == 0.75) // A negative sample's size, too.
            #expect(abs(level.rms - 0.5590) < 0.0001)
        }
    }

    @Test func silenceOnEveryChannelStaysSilent() {
        let level = loudest([[0, 0], [0, 0]])
        #expect(level.rms == 0)
        #expect(level.peak == 0)
    }

    @Test func interleavedSamplesAreReadPerChannel() {
        var samples: [Float] = [0, 0.5, 0, -0.5] // left, right, left, right
        let level = samples.withUnsafeMutableBufferPointer { buffer in
            [buffer.baseAddress!, buffer.baseAddress! + 1].withUnsafeBufferPointer {
                ChannelLevels.loudest($0.baseAddress!, channelCount: 2, frameCount: 2, stride: 2)
            }
        }
        #expect(level.rms == 0.5)
        #expect(level.peak == 0.5)
    }
}
