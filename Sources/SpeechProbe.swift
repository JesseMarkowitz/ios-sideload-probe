import AVFoundation
import Speech

/// Checks speech recognition availability and Apple's text-to-speech,
/// including speaking while another app is in front.
final class SpeechProbe: ObservableObject {
    @Published var recognitionPermission = "not asked"
    @Published var onDeviceRecognition = "-"
    @Published var voices = "-"
    @Published var speakStatus = ""

    private let synthesizer = AVSpeechSynthesizer()

    func check() {
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        let enhanced = english.filter { $0.quality == .enhanced }.count
        let premium = english.filter { $0.quality == .premium }.count
        voices = "\(english.count) English (\(enhanced) enhanced, \(premium) premium)"

        SFSpeechRecognizer.requestAuthorization { status in
            let text: String
            switch status {
            case .authorized: text = "granted"
            case .denied: text = "denied"
            case .restricted: text = "restricted"
            case .notDetermined: text = "not determined"
            @unknown default: text = "unknown"
            }
            DispatchQueue.main.async {
                self.recognitionPermission = text
                if let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")) {
                    self.onDeviceRecognition = recognizer.supportsOnDeviceRecognition ? "yes" : "no"
                } else {
                    self.onDeviceRecognition = "no en-US recognizer"
                }
            }
        }
    }

    /// Speaks a test sentence after a delay, so there is time to switch to
    /// another app (Maps) and hear whether speech still comes through.
    func speak(after seconds: Double) {
        speakStatus = seconds > 0 ? "Speaking in \(Int(seconds)) s…" : "Speaking…"
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            let utterance = AVSpeechUtterance(
                string: "This is the sideload probe. If you can hear this while another app is in front, background speech works.")
            self.synthesizer.speak(utterance)
            self.speakStatus = "Spoke at \(Date().formatted(date: .omitted, time: .standard))"
        }
    }
}
