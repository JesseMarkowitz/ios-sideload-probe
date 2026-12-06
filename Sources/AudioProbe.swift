import AVFoundation
import UIKit

/// Checks the microphone, echo cancellation, the audio route, and whether
/// audio keeps arriving while the app is in the background.
///
/// Audio is reduced to a loudness level and buffer timestamps. Nothing is
/// stored or sent anywhere.
final class AudioProbe: ObservableObject {
    @Published var micPermission = "not asked"
    @Published var voiceProcessing = "not tried"
    @Published var route = "-"
    @Published var level: Float = 0
    @Published var running = false
    @Published var interruptions = 0
    @Published var backgroundReport = "No background test yet."
    @Published var lastError = ""

    private let engine = AVAudioEngine()
    private let lock = NSLock()
    private var lastBufferTime: CFAbsoluteTime = 0
    private var backgroundStart: CFAbsoluteTime?
    private var buffersInBackground = 0
    private var longestGapInBackground: Double = 0
    private var observers: [NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.enteredBackground() })
        observers.append(center.addObserver(
            forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.enteredForeground() })
        observers.append(center.addObserver(
            forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.updateRoute() })
        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.interruptions += 1 })
        updateRoute()
    }

    func requestPermission() {
        AVAudioApplication.requestRecordPermission { granted in
            DispatchQueue.main.async {
                self.micPermission = granted ? "granted" : "denied"
            }
        }
    }

    func start() {
        lastError = ""
        let session = AVAudioSession.sharedInstance()
        do {
            // The same kind of session a voice assistant would use:
            // two-way audio, Bluetooth headsets and cars allowed.
            try session.setCategory(
                .playAndRecord, mode: .voiceChat,
                options: [.allowBluetooth, .defaultToSpeaker])
            try session.setActive(true)
        } catch {
            lastError = "Audio session: \(error.localizedDescription)"
            return
        }

        let input = engine.inputNode
        do {
            try input.setVoiceProcessingEnabled(true)
            voiceProcessing = "on"
        } catch {
            voiceProcessing = "failed: \(error.localizedDescription)"
        }

        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.handle(buffer)
        }
        do {
            try engine.start()
        } catch {
            lastError = "Audio engine: \(error.localizedDescription)"
            input.removeTap(onBus: 0)
            return
        }
        running = true
        updateRoute()
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        running = false
        level = 0
        updateRoute()
    }

    private func handle(_ buffer: AVAudioPCMBuffer) {
        guard let samples = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        var sum: Float = 0
        for i in 0..<count { sum += samples[i] * samples[i] }
        let rms = count > 0 ? (sum / Float(count)).squareRoot() : 0

        let now = CFAbsoluteTimeGetCurrent()
        lock.lock()
        if backgroundStart != nil {
            buffersInBackground += 1
            if lastBufferTime > 0 {
                longestGapInBackground = max(longestGapInBackground, now - lastBufferTime)
            }
        }
        lastBufferTime = now
        lock.unlock()

        let shown = min(1, rms * 10)
        DispatchQueue.main.async { self.level = shown }
    }

    private func enteredBackground() {
        lock.lock()
        backgroundStart = CFAbsoluteTimeGetCurrent()
        buffersInBackground = 0
        longestGapInBackground = 0
        lock.unlock()
    }

    private func enteredForeground() {
        lock.lock()
        let start = backgroundStart
        let buffers = buffersInBackground
        let gap = longestGapInBackground
        backgroundStart = nil
        lock.unlock()

        guard let start else { return }
        let seconds = CFAbsoluteTimeGetCurrent() - start
        guard running else {
            backgroundReport = String(
                format: "Away %.0f s, but the microphone wasn't running. Start it first.", seconds)
            return
        }
        let verdict = (buffers > 0 && gap < 2) ? "PASS" : "FAIL"
        backgroundReport = String(
            format: "%@: away %.0f s, %d audio buffers arrived, longest gap %.1f s.",
            verdict, seconds, buffers, gap)
    }

    private func updateRoute() {
        // Port types only (e.g. BluetoothHFP); port names can contain personal names.
        let current = AVAudioSession.sharedInstance().currentRoute
        let inputs = current.inputs.map { $0.portType.rawValue }.joined(separator: ", ")
        let outputs = current.outputs.map { $0.portType.rawValue }.joined(separator: ", ")
        route = "in: \(inputs.isEmpty ? "-" : inputs); out: \(outputs.isEmpty ? "-" : outputs)"
    }
}
