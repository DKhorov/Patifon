/*
ATOMGLIDE LABS · PRODUCT TECHNICAL PASSPORT

Product Name:    AtomGlide Patifon
Product Build:   940384HJ32
Product ID:      2312388
Product Version: 1.0.0.0
Product Type:    Software for macOS
IOP:             3485-23472-23244
Product Company: AtomGlide Labs
Product Author:  Dmitry Khorov
Product Date:    01.01.2027
*/

@preconcurrency import AVFoundation
import CoreMedia
import Foundation
import os

final class SpatialAudioRenderer: @unchecked Sendable {
    private struct DSPParams {
        var eqEnabled: Bool = true
        var eqGains: [Float] = [0, 0, 0, 0, 0, 0]
        var spatialMode: SpatialAudioMode = .dolbyAtmos
        var systemSpatialActive: Bool = false
    }

    private struct PlaybackSnapshot: @unchecked Sendable {
        var synchronizer: AVSampleBufferRenderSynchronizer
        var duration: Double = 0
        var eofReached: Bool = false
        var isPlaying: Bool = false
        var hasFile: Bool = false
    }

    private let dspLock = OSAllocatedUnfairLock(initialState: DSPParams())
    private let playbackLock: OSAllocatedUnfairLock<PlaybackSnapshot>
    private let feedQueue = DispatchQueue(label: "com.atomglidelabs.patifon.audio.feed", qos: .userInteractive)

    private var synchronizer = AVSampleBufferRenderSynchronizer()
    private var renderer = AVSampleBufferAudioRenderer()

    private var audioFile: AVAudioFile?
    private var fileSampleRate: Double = 44100
    private var totalFrames: AVAudioFramePosition = 0
    private var nextFramePosition: AVAudioFramePosition = 0
    private var eofReached: Bool = false
    private var isPlayingState: Bool = false
    private var volumeValue: Float = 0.85
    private var generation: Int = 0
    private var activeSpatialMode: SpatialAudioMode = .dolbyAtmos
    private var activeSystemSpatial: Bool = false

    private var stereoFormatDesc: CMAudioFormatDescription?
    private var surround51FormatDesc: CMAudioFormatDescription?

    private var eqFilter = SixBandBiquadEQ()
    private var surroundUpmixer = StereoTo51Upmixer()

    private var onPlaybackEnded: (@Sendable () -> Void)?

    init() {
        self.playbackLock = OSAllocatedUnfairLock(
            initialState: PlaybackSnapshot(synchronizer: self.synchronizer)
        )
        setupRendererPipeline(mode: .dolbyAtmos, systemSpatialActive: false)
    }

    private func publishPlaybackSnapshot() {
        let dur = Double(totalFrames) / max(1, fileSampleRate)
        let sync = synchronizer
        let eof = eofReached
        let playing = isPlayingState
        let hasFile = audioFile != nil
        playbackLock.withLock { state in
            state.synchronizer = sync
            state.duration = dur
            state.eofReached = eof
            state.isPlaying = playing
            state.hasFile = hasFile
        }
    }

    func updateDSP(
        eqEnabled: Bool,
        eqGains: [Float],
        spatialMode: SpatialAudioMode,
        systemSpatialActive: Bool = false
    ) {
        let pipelineChanged: Bool = dspLock.withLock { state in
            let changed = (state.spatialMode != spatialMode) || (state.systemSpatialActive != systemSpatialActive)
            state.eqEnabled = eqEnabled
            if eqGains.count == 6 { state.eqGains = eqGains }
            state.spatialMode = spatialMode
            state.systemSpatialActive = systemSpatialActive
            return changed
        }

        if pipelineChanged {
            feedQueue.async { [weak self] in
                self?.reconfigureForSpatialModeChange(newMode: spatialMode, systemSpatialActive: systemSpatialActive)
            }
        }
    }

    func setVolume(_ volume: Float) {
        let clamped = max(0, min(1, volume))
        feedQueue.async { [weak self] in
            guard let self else { return }
            self.volumeValue = clamped
            self.renderer.volume = clamped
        }
    }

    func loadAndPlay(
        fileURL: URL,
        onEnded: @escaping @Sendable () -> Void
    ) -> Double? {
        guard let file = try? AVAudioFile(forReading: fileURL), file.length > 0 else {
            return nil
        }
        let sr = file.processingFormat.sampleRate
        let frames = file.length
        let durationSecs = Double(frames) / max(1, sr)

        feedQueue.async { [weak self] in
            guard let self else { return }
            self.generation += 1
            self.onPlaybackEnded = onEnded
            self.audioFile = file
            self.fileSampleRate = sr
            self.totalFrames = frames
            self.nextFramePosition = 0
            self.eofReached = false
            self.isPlayingState = true

            let snapshot = self.dspLock.withLock { ($0.spatialMode, $0.systemSpatialActive) }
            self.eqFilter.reset(sampleRate: sr)
            self.surroundUpmixer.reset(sampleRate: sr)
            self.rebuildFormatDescriptions(sampleRate: sr)
            self.setupRendererPipeline(mode: snapshot.0, systemSpatialActive: snapshot.1)
            self.publishPlaybackSnapshot()
            self.startFeeding(atSeconds: 0, rate: 1.0)
        }
        return durationSecs
    }

    func play() {
        feedQueue.async { [weak self] in
            guard let self, self.audioFile != nil else { return }
            self.isPlayingState = true
            self.synchronizer.rate = 1.0
            self.publishPlaybackSnapshot()
        }
    }

    func pause() {
        feedQueue.async { [weak self] in
            guard let self else { return }
            self.isPlayingState = false
            self.synchronizer.rate = 0.0
            self.publishPlaybackSnapshot()
        }
    }

    func seek(to seconds: Double) {
        feedQueue.async { [weak self] in
            guard let self, self.audioFile != nil else { return }
            let duration = Double(self.totalFrames) / max(1, self.fileSampleRate)
            let clamped = max(0, min(seconds, max(0, duration - 0.05)))
            let targetFrame = AVAudioFramePosition(clamped * self.fileSampleRate)

            self.generation += 1
            self.renderer.stopRequestingMediaData()
            self.renderer.flush()
            self.nextFramePosition = max(0, min(targetFrame, self.totalFrames))
            self.eofReached = false
            self.eqFilter.clearDelayLines()
            self.surroundUpmixer.clearDelayLines()
            self.publishPlaybackSnapshot()
            self.startFeeding(atSeconds: clamped, rate: self.isPlayingState ? 1.0 : 0.0)
        }
    }

    func stop() {
        feedQueue.async { [weak self] in
            guard let self else { return }
            self.generation += 1
            self.isPlayingState = false
            self.synchronizer.rate = 0.0
            self.renderer.stopRequestingMediaData()
            self.renderer.flush()
            self.audioFile = nil
            self.eofReached = false
            self.onPlaybackEnded = nil
            self.publishPlaybackSnapshot()
        }
    }

    func pollPlaybackState() -> (currentTime: Double, duration: Double, didReachEnd: Bool) {
        let snap = playbackLock.withLock { $0 }
        guard snap.hasFile else { return (0, 0, false) }
        let rawTime = snap.synchronizer.currentTime().seconds
        let current = rawTime.isFinite && rawTime >= 0 ? min(rawTime, snap.duration) : 0
        let ended = snap.eofReached && snap.isPlaying && snap.duration > 0 && current >= max(0, snap.duration - 0.12)
        return (current, snap.duration, ended)
    }

    private func setupRendererPipeline(mode: SpatialAudioMode, systemSpatialActive: Bool) {
        renderer.stopRequestingMediaData()
        renderer.flush()
        synchronizer.rate = 0.0

        let newSync = AVSampleBufferRenderSynchronizer()
        let newRenderer = AVSampleBufferAudioRenderer()
        newRenderer.volume = volumeValue

        if systemSpatialActive {

            newRenderer.allowedAudioSpatializationFormats = .monoStereoAndMultichannel
        } else {
            switch mode {
            case .off:
                newRenderer.allowedAudioSpatializationFormats = []
            case .spatialStereo:
                newRenderer.allowedAudioSpatializationFormats = .monoStereoAndMultichannel
            case .dolbyAtmos:
                newRenderer.allowedAudioSpatializationFormats = .monoStereoAndMultichannel
            }
        }

        newSync.addRenderer(newRenderer)
        synchronizer = newSync
        renderer = newRenderer
        activeSpatialMode = mode
        activeSystemSpatial = systemSpatialActive
        publishPlaybackSnapshot()
    }

    private func reconfigureForSpatialModeChange(newMode: SpatialAudioMode, systemSpatialActive: Bool) {
        guard audioFile != nil else {
            setupRendererPipeline(mode: newMode, systemSpatialActive: systemSpatialActive)
            return
        }
        let currentSec = max(0, synchronizer.currentTime().seconds)
        let wasPlaying = isPlayingState
        let targetFrame = AVAudioFramePosition(currentSec * fileSampleRate)

        generation += 1
        setupRendererPipeline(mode: newMode, systemSpatialActive: systemSpatialActive)
        nextFramePosition = max(0, min(targetFrame, totalFrames))
        eofReached = false
        surroundUpmixer.clearDelayLines()
        startFeeding(atSeconds: currentSec, rate: wasPlaying ? 1.0 : 0.0)
    }

    private func startFeeding(atSeconds seconds: Double, rate: Float) {
        let startTime = CMTime(seconds: seconds, preferredTimescale: CMTimeScale(max(1, Int32(fileSampleRate))))
        synchronizer.setRate(rate, time: startTime)

        let gen = generation
        renderer.requestMediaDataWhenReady(on: feedQueue) { [weak self] in
            self?.enqueueAvailableBuffers(expectedGeneration: gen)
        }
    }

    private func enqueueAvailableBuffers(expectedGeneration: Int) {
        guard generation == expectedGeneration, let file = audioFile else { return }

        let chunkFrames: AVAudioFrameCount = 2048
        guard let readFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: fileSampleRate,
            channels: 2,
            interleaved: false
        ),
        let pcmBuffer = AVAudioPCMBuffer(pcmFormat: readFormat, frameCapacity: chunkFrames)
        else { return }

        let use51 = (!activeSystemSpatial && activeSpatialMode == .dolbyAtmos)
        let widenStereo = (!activeSystemSpatial && activeSpatialMode == .spatialStereo)
        guard let formatDesc = use51 ? surround51FormatDesc : stereoFormatDesc else { return }

        while renderer.isReadyForMoreMediaData && generation == expectedGeneration {
            if nextFramePosition >= totalFrames {
                eofReached = true
                publishPlaybackSnapshot()
                renderer.stopRequestingMediaData()
                return
            }

            let framesLeft = AVAudioFrameCount(min(AVAudioFramePosition(chunkFrames), totalFrames - nextFramePosition))
            file.framePosition = nextFramePosition
            pcmBuffer.frameLength = 0

            do {
                try readIntoStereoFloatBuffer(file: file, dst: pcmBuffer, frames: framesLeft)
            } catch {
                eofReached = true
                publishPlaybackSnapshot()
                renderer.stopRequestingMediaData()
                return
            }

            let actualFrames = Int(pcmBuffer.frameLength)
            guard actualFrames > 0, let channelData = pcmBuffer.floatChannelData else {
                eofReached = true
                publishPlaybackSnapshot()
                renderer.stopRequestingMediaData()
                return
            }

            let leftPtr = channelData[0]
            let rightPtr = channelData[1]

            let params = dspLock.withLock { $0 }
            if params.eqEnabled {
                eqFilter.updateGainsIfNeeded(params.eqGains, sampleRate: fileSampleRate)
                eqFilter.processStereo(left: leftPtr, right: rightPtr, frameCount: actualFrames)
            }

            let pts = CMTime(value: nextFramePosition, timescale: CMTimeScale(max(1, Int32(fileSampleRate))))
            nextFramePosition += AVAudioFramePosition(actualFrames)

            let sampleBuffer: CMSampleBuffer?
            if use51 {
                sampleBuffer = make51SampleBuffer(
                    left: leftPtr,
                    right: rightPtr,
                    frameCount: actualFrames,
                    pts: pts,
                    formatDescription: formatDesc
                )
            } else {
                sampleBuffer = makeStereoSampleBuffer(
                    left: leftPtr,
                    right: rightPtr,
                    frameCount: actualFrames,
                    pts: pts,
                    formatDescription: formatDesc,
                    widenStereo: widenStereo
                )
            }

            if let sampleBuffer {
                renderer.enqueue(sampleBuffer)
            }
        }
    }

    private func readIntoStereoFloatBuffer(
        file: AVAudioFile,
        dst: AVAudioPCMBuffer,
        frames: AVAudioFrameCount
    ) throws {
        if file.processingFormat.channelCount == 2 && !file.processingFormat.isInterleaved && file.processingFormat.commonFormat == .pcmFormatFloat32 {
            try file.read(into: dst, frameCount: frames)
            return
        }
        guard let tempBuf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames) else {
            return
        }
        try file.read(into: tempBuf, frameCount: frames)
        let n = Int(tempBuf.frameLength)
        dst.frameLength = tempBuf.frameLength
        guard n > 0, let dstCh = dst.floatChannelData, let srcCh = tempBuf.floatChannelData else { return }
        if file.processingFormat.channelCount == 1 {
            dstCh[0].update(from: srcCh[0], count: n)
            dstCh[1].update(from: srcCh[0], count: n)
        } else {
            dstCh[0].update(from: srcCh[0], count: n)
            dstCh[1].update(from: srcCh[1], count: n)
        }
    }

    private func rebuildFormatDescriptions(sampleRate: Double) {
        stereoFormatDesc = createFormatDescription(
            sampleRate: sampleRate,
            channels: 2,
            layoutTag: kAudioChannelLayoutTag_Stereo
        )
        surround51FormatDesc = createFormatDescription(
            sampleRate: sampleRate,
            channels: 6,
            layoutTag: kAudioChannelLayoutTag_MPEG_5_1_A
        )
    }

    private func createFormatDescription(
        sampleRate: Double,
        channels: UInt32,
        layoutTag: AudioChannelLayoutTag
    ) -> CMAudioFormatDescription? {
        var asbd = AudioStreamBasicDescription(
            mSampleRate: sampleRate,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
            mBytesPerPacket: channels * 4,
            mFramesPerPacket: 1,
            mBytesPerFrame: channels * 4,
            mChannelsPerFrame: channels,
            mBitsPerChannel: 32,
            mReserved: 0
        )

        var layout = AudioChannelLayout()
        layout.mChannelLayoutTag = layoutTag

        var desc: CMAudioFormatDescription?
        let status = CMAudioFormatDescriptionCreate(
            allocator: kCFAllocatorDefault,
            asbd: &asbd,
            layoutSize: MemoryLayout<AudioChannelLayout>.size,
            layout: &layout,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &desc
        )
        return status == noErr ? desc : nil
    }

    private func makeStereoSampleBuffer(
        left: UnsafePointer<Float>,
        right: UnsafePointer<Float>,
        frameCount: Int,
        pts: CMTime,
        formatDescription: CMAudioFormatDescription,
        widenStereo: Bool
    ) -> CMSampleBuffer? {
        let byteCount = frameCount * 2 * MemoryLayout<Float>.size
        var interleaved = [Float](repeating: 0, count: frameCount * 2)
        if widenStereo {

            for i in 0..<frameCount {
                let l = left[i]
                let r = right[i]
                let mid = 0.5 * (l + r)
                let side = 0.5 * (l - r) * 1.32
                interleaved[i * 2] = softClip(mid + side)
                interleaved[i * 2 + 1] = softClip(mid - side)
            }
        } else {
            for i in 0..<frameCount {
                interleaved[i * 2] = softClip(left[i])
                interleaved[i * 2 + 1] = softClip(right[i])
            }
        }
        return wrapInterleavedPCM(
            samples: &interleaved,
            byteCount: byteCount,
            frameCount: frameCount,
            pts: pts,
            formatDescription: formatDescription
        )
    }

    private func make51SampleBuffer(
        left: UnsafePointer<Float>,
        right: UnsafePointer<Float>,
        frameCount: Int,
        pts: CMTime,
        formatDescription: CMAudioFormatDescription
    ) -> CMSampleBuffer? {
        let byteCount = frameCount * 6 * MemoryLayout<Float>.size
        var interleaved51 = [Float](repeating: 0, count: frameCount * 6)
        surroundUpmixer.upmix(left: left, right: right, frameCount: frameCount, output51: &interleaved51)
        return wrapInterleavedPCM(
            samples: &interleaved51,
            byteCount: byteCount,
            frameCount: frameCount,
            pts: pts,
            formatDescription: formatDescription
        )
    }

    private func wrapInterleavedPCM(
        samples: inout [Float],
        byteCount: Int,
        frameCount: Int,
        pts: CMTime,
        formatDescription: CMAudioFormatDescription
    ) -> CMSampleBuffer? {
        var blockBuffer: CMBlockBuffer?
        let allocStatus = CMBlockBufferCreateWithMemoryBlock(
            allocator: kCFAllocatorDefault,
            memoryBlock: nil,
            blockLength: byteCount,
            blockAllocator: kCFAllocatorDefault,
            customBlockSource: nil,
            offsetToData: 0,
            dataLength: byteCount,
            flags: 0,
            blockBufferOut: &blockBuffer
        )
        guard allocStatus == kCMBlockBufferNoErr, let blockBuffer else { return nil }

        let copyStatus = samples.withUnsafeBytes { rawPtr in
            CMBlockBufferReplaceDataBytes(
                with: rawPtr.baseAddress!,
                blockBuffer: blockBuffer,
                offsetIntoDestination: 0,
                dataLength: byteCount
            )
        }
        guard copyStatus == kCMBlockBufferNoErr else { return nil }

        var sampleBuffer: CMSampleBuffer?
        let createStatus = CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: kCFAllocatorDefault,
            dataBuffer: blockBuffer,
            formatDescription: formatDescription,
            sampleCount: frameCount,
            presentationTimeStamp: pts,
            packetDescriptions: nil,
            sampleBufferOut: &sampleBuffer
        )
        return createStatus == noErr ? sampleBuffer : nil
    }

    @inline(__always)
    private func softClip(_ x: Float) -> Float {
        if x > 0.96 || x < -0.96 {
            return tanhf(x)
        }
        return x
    }
}

private struct BiquadCoeffs {
    var b0: Float = 1
    var b1: Float = 0
    var b2: Float = 0
    var a1: Float = 0
    var a2: Float = 0
}

private struct BiquadState {
    var x1: Float = 0
    var x2: Float = 0
    var y1: Float = 0
    var y2: Float = 0
}

private struct SixBandBiquadEQ {
    private static let frequencies: [Double] = [60, 150, 400, 1000, 3500, 12000]
    private var coeffs: [BiquadCoeffs] = Array(repeating: BiquadCoeffs(), count: 6)
    private var leftStates: [BiquadState] = Array(repeating: BiquadState(), count: 6)
    private var rightStates: [BiquadState] = Array(repeating: BiquadState(), count: 6)
    private var lastGains: [Float] = [999, 999, 999, 999, 999, 999]
    private var lastSampleRate: Double = 0

    mutating func reset(sampleRate: Double) {
        lastSampleRate = 0
        clearDelayLines()
        updateGainsIfNeeded([0, 0, 0, 0, 0, 0], sampleRate: sampleRate)
    }

    mutating func clearDelayLines() {
        leftStates = Array(repeating: BiquadState(), count: 6)
        rightStates = Array(repeating: BiquadState(), count: 6)
    }

    mutating func updateGainsIfNeeded(_ gains: [Float], sampleRate: Double) {
        guard gains.count == 6 else { return }
        if gains == lastGains && sampleRate == lastSampleRate { return }
        lastGains = gains
        lastSampleRate = sampleRate

        for i in 0..<6 {
            let db = Double(max(-12, min(12, gains[i])))
            let freq = Self.frequencies[i]
            if i == 0 {
                coeffs[i] = Self.lowShelf(freq: freq, sampleRate: sampleRate, gainDB: db)
            } else if i == 5 {
                coeffs[i] = Self.highShelf(freq: freq, sampleRate: sampleRate, gainDB: db)
            } else {
                coeffs[i] = Self.peaking(freq: freq, sampleRate: sampleRate, q: 1.15, gainDB: db)
            }
        }
    }

    mutating func processStereo(left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, frameCount: Int) {

        if lastGains.allSatisfy({ abs($0) < 0.05 }) { return }

        for band in 0..<6 {
            let c = coeffs[band]
            var ls = leftStates[band]
            var rs = rightStates[band]

            for i in 0..<frameCount {
                let xl = left[i]
                let yl = c.b0 * xl + c.b1 * ls.x1 + c.b2 * ls.x2 - c.a1 * ls.y1 - c.a2 * ls.y2
                ls.x2 = ls.x1; ls.x1 = xl; ls.y2 = ls.y1; ls.y1 = yl
                left[i] = yl

                let xr = right[i]
                let yr = c.b0 * xr + c.b1 * rs.x1 + c.b2 * rs.x2 - c.a1 * rs.y1 - c.a2 * rs.y2
                rs.x2 = rs.x1; rs.x1 = xr; rs.y2 = rs.y1; rs.y1 = yr
                right[i] = yr
            }

            leftStates[band] = ls
            rightStates[band] = rs
        }
    }

    private static func peaking(freq: Double, sampleRate: Double, q: Double, gainDB: Double) -> BiquadCoeffs {
        if abs(gainDB) < 0.05 { return BiquadCoeffs() }
        let A = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * freq / max(1, sampleRate)
        let cosW0 = cos(w0)
        let alpha = sin(w0) / (2.0 * q)

        let b0 = 1.0 + alpha * A
        let b1 = -2.0 * cosW0
        let b2 = 1.0 - alpha * A
        let a0 = 1.0 + alpha / A
        let a1 = -2.0 * cosW0
        let a2 = 1.0 - alpha / A

        return BiquadCoeffs(
            b0: Float(b0 / a0), b1: Float(b1 / a0), b2: Float(b2 / a0),
            a1: Float(a1 / a0), a2: Float(a2 / a0)
        )
    }

    private static func lowShelf(freq: Double, sampleRate: Double, gainDB: Double) -> BiquadCoeffs {
        if abs(gainDB) < 0.05 { return BiquadCoeffs() }
        let A = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * freq / max(1, sampleRate)
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let alpha = sinW0 / 2.0 * sqrt(2.0)
        let twoSqrtAAlpha = 2.0 * sqrt(A) * alpha

        let b0 = A * ((A + 1) - (A - 1) * cosW0 + twoSqrtAAlpha)
        let b1 = 2 * A * ((A - 1) - (A + 1) * cosW0)
        let b2 = A * ((A + 1) - (A - 1) * cosW0 - twoSqrtAAlpha)
        let a0 = (A + 1) + (A - 1) * cosW0 + twoSqrtAAlpha
        let a1 = -2 * ((A - 1) + (A + 1) * cosW0)
        let a2 = (A + 1) + (A - 1) * cosW0 - twoSqrtAAlpha

        return BiquadCoeffs(
            b0: Float(b0 / a0), b1: Float(b1 / a0), b2: Float(b2 / a0),
            a1: Float(a1 / a0), a2: Float(a2 / a0)
        )
    }

    private static func highShelf(freq: Double, sampleRate: Double, gainDB: Double) -> BiquadCoeffs {
        if abs(gainDB) < 0.05 { return BiquadCoeffs() }
        let A = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * freq / max(1, sampleRate)
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let alpha = sinW0 / 2.0 * sqrt(2.0)
        let twoSqrtAAlpha = 2.0 * sqrt(A) * alpha

        let b0 = A * ((A + 1) + (A - 1) * cosW0 + twoSqrtAAlpha)
        let b1 = -2 * A * ((A - 1) + (A + 1) * cosW0)
        let b2 = A * ((A + 1) + (A - 1) * cosW0 - twoSqrtAAlpha)
        let a0 = (A + 1) - (A - 1) * cosW0 + twoSqrtAAlpha
        let a1 = 2 * ((A - 1) - (A + 1) * cosW0)
        let a2 = (A + 1) - (A - 1) * cosW0 - twoSqrtAAlpha

        return BiquadCoeffs(
            b0: Float(b0 / a0), b1: Float(b1 / a0), b2: Float(b2 / a0),
            a1: Float(a1 / a0), a2: Float(a2 / a0)
        )
    }
}

private struct StereoTo51Upmixer {
    private var lfeLP: BiquadCoeffs = BiquadCoeffs()
    private var lfeState: BiquadState = BiquadState()
    private var delayBufferL: [Float] = []
    private var delayBufferR: [Float] = []
    private var delayIdxL: Int = 0
    private var delayIdxR: Int = 0

    mutating func reset(sampleRate: Double) {

        let w0 = 2.0 * Double.pi * 95.0 / max(1, sampleRate)
        let cosW0 = cos(w0)
        let alpha = sin(w0) / sqrt(2.0)
        let b0 = (1.0 - cosW0) / 2.0
        let b1 = 1.0 - cosW0
        let b2 = (1.0 - cosW0) / 2.0
        let a0 = 1.0 + alpha
        let a1 = -2.0 * cosW0
        let a2 = 1.0 - alpha
        lfeLP = BiquadCoeffs(
            b0: Float(b0 / a0), b1: Float(b1 / a0), b2: Float(b2 / a0),
            a1: Float(a1 / a0), a2: Float(a2 / a0)
        )

        let lenL = max(64, Int(sampleRate * 0.013))
        let lenR = max(64, Int(sampleRate * 0.018))
        delayBufferL = [Float](repeating: 0, count: lenL)
        delayBufferR = [Float](repeating: 0, count: lenR)
        delayIdxL = 0
        delayIdxR = 0
        lfeState = BiquadState()
    }

    mutating func clearDelayLines() {
        for i in 0..<delayBufferL.count { delayBufferL[i] = 0 }
        for i in 0..<delayBufferR.count { delayBufferR[i] = 0 }
        lfeState = BiquadState()
    }

    mutating func upmix(
        left: UnsafePointer<Float>,
        right: UnsafePointer<Float>,
        frameCount: Int,
        output51: inout [Float]
    ) {
        let lenL = delayBufferL.count
        let lenR = delayBufferR.count
        let c = lfeLP
        var st = lfeState

        for i in 0..<frameCount {
            let l = left[i]
            let r = right[i]
            let mid = 0.5 * (l + r)
            let side = 0.5 * (l - r)

            let lfe = c.b0 * mid + c.b1 * st.x1 + c.b2 * st.x2 - c.a1 * st.y1 - c.a2 * st.y2
            st.x2 = st.x1; st.x1 = mid; st.y2 = st.y1; st.y1 = lfe

            let lsDelayed: Float
            if lenL > 0 {
                lsDelayed = delayBufferL[delayIdxL]
                delayBufferL[delayIdxL] = side * 0.72 + l * 0.14
                delayIdxL = (delayIdxL + 1) % lenL
            } else {
                lsDelayed = side
            }

            let rsDelayed: Float
            if lenR > 0 {
                rsDelayed = delayBufferR[delayIdxR]
                delayBufferR[delayIdxR] = -side * 0.72 + r * 0.14
                delayIdxR = (delayIdxR + 1) % lenR
            } else {
                rsDelayed = -side
            }

            let base = i * 6
            output51[base + 0] = clip(l * 0.76 + side * 0.18)
            output51[base + 1] = clip(r * 0.76 - side * 0.18)
            output51[base + 2] = clip(mid * 0.62)
            output51[base + 3] = clip(lfe * 0.65)
            output51[base + 4] = clip(lsDelayed * 0.65)
            output51[base + 5] = clip(rsDelayed * 0.65)
        }

        lfeState = st
    }

    @inline(__always)
    private func clip(_ x: Float) -> Float {
        if x > 0.96 || x < -0.96 { return tanhf(x) }
        return x
    }
}
