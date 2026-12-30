/// Loudness of one buffer of microphone audio, for the silence check and the HUD meter.
public enum ChannelLevels {
    /// The loudest channel's peak and RMS, each the highest over all channels. A voice
    /// can be on any one of them (a two-channel receiver with its mic on the second),
    /// and averaging would make it read quieter than it is.
    ///
    /// `stride` is the distance between a channel's samples: 1, or the channel count
    /// when they are interleaved. Runs on the audio path, so it doesn't allocate.
    public static func loudest(_ channels: UnsafePointer<UnsafeMutablePointer<Float>>, channelCount: Int,
                               frameCount: Int, stride: Int = 1) -> (rms: Float, peak: Float) {
        guard frameCount > 0 else { return (0, 0) }
        var loudestSum: Float = 0
        var peak: Float = 0
        for channel in 0..<channelCount {
            let samples = channels[channel]
            var sum: Float = 0
            for frame in 0..<frameCount {
                let v = samples[frame * stride]
                peak = max(peak, abs(v))
                sum += v * v
            }
            loudestSum = max(loudestSum, sum)
        }
        return ((loudestSum / Float(frameCount)).squareRoot(), peak)
    }
}
