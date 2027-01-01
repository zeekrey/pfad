import AVFoundation
import Foundation

@MainActor
@Observable
final class VoiceRecorder {
    var isRecording = false
    var audioLevel: Float = 0
    var recentLevels: [Float] = Array(repeating: 0.12, count: 16)
    var elapsedSeconds: TimeInterval = 0
    var errorMessage: String?

    private var recorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var meterTimer: Timer?
    private var startedAt: Date?

    func startRecording() async -> Bool {
        if isRecording { return true }
        errorMessage = nil

        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else {
            errorMessage = "Microphone permission is required. Enable it in Settings → Privacy & Security → Microphone."
            return false
        }

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetoothHFP]
            )
            try audioSession.setActive(true)
        } catch {
            errorMessage = "Could not configure audio session: \(error.localizedDescription)"
            return false
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("pfad-voice-\(UUID().uuidString).wav")

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16_000.0,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        do {
            let rec = try AVAudioRecorder(url: tempURL, settings: settings)
            rec.isMeteringEnabled = true
            guard rec.record() else {
                deactivateSession()
                errorMessage = "Could not start microphone recording."
                return false
            }

            self.recorder = rec
            self.recordingURL = tempURL
            self.startedAt = Date()
            self.isRecording = true
            self.elapsedSeconds = 0
            self.recentLevels = Array(repeating: 0.14, count: 16)

            self.meterTimer?.invalidate()
            self.meterTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, let rec = self.recorder, rec.isRecording else { return }
                    rec.updateMeters()
                    let power = rec.averagePower(forChannel: 0)
                    let normalized = max(0.08, min(1.0, (power + 48) / 42))
                    self.audioLevel = normalized
                    self.recentLevels.removeFirst()
                    self.recentLevels.append(normalized)
                    if let startedAt = self.startedAt {
                        self.elapsedSeconds = Date().timeIntervalSince(startedAt)
                    }
                }
            }
            return true
        } catch {
            deactivateSession()
            errorMessage = "Recording error: \(error.localizedDescription)"
            return false
        }
    }

    func stopRecording() -> (data: Data, duration: TimeInterval)? {
        let duration = startedAt.map { Date().timeIntervalSince($0) } ?? elapsedSeconds
        meterTimer?.invalidate()
        meterTimer = nil
        recorder?.stop()
        recorder = nil
        startedAt = nil
        isRecording = false
        elapsedSeconds = 0
        audioLevel = 0
        recentLevels = Array(repeating: 0.12, count: 16)
        deactivateSession()

        guard let url = recordingURL else { return nil }
        defer {
            try? FileManager.default.removeItem(at: url)
            recordingURL = nil
        }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return (data, duration)
    }

    func cancelRecording() {
        _ = stopRecording()
    }

    private func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
