import SwiftUI
import UIKit

struct ContentView: View {
    @ObservedObject var audio: AudioProbe
    @ObservedObject var speech: SpeechProbe
    @State private var copied = false

    var body: some View {
        NavigationStack {
            List {
                Section("Install") {
                    row("Runs", "yes: the install worked")
                    row("iOS", UIDevice.current.systemVersion)
                    row("Model", Self.modelIdentifier)
                    row("Build", Self.build)
                }

                Section("Microphone and background audio") {
                    row("Permission", audio.micPermission)
                    row("Echo cancellation", audio.voiceProcessing)
                    row("Route", audio.route)
                    row("Interruptions", "\(audio.interruptions)")
                    ProgressView(value: Double(audio.level))
                    Button(audio.running ? "Stop microphone" : "Start microphone") {
                        if audio.running { audio.stop() } else { audio.start() }
                    }
                    Text(audio.backgroundReport).font(.footnote)
                    if !audio.lastError.isEmpty {
                        Text(audio.lastError).font(.footnote).foregroundStyle(.red)
                    }
                }

                Section("Speech") {
                    row("Recognition permission", speech.recognitionPermission)
                    row("On-device recognition", speech.onDeviceRecognition)
                    row("Voices", speech.voices)
                    Button("Check speech") { speech.check() }
                    Button("Speak now") { speech.speak(after: 0) }
                    Button("Speak in 15 seconds") { speech.speak(after: 15) }
                    if !speech.speakStatus.isEmpty {
                        Text(speech.speakStatus).font(.footnote)
                    }
                }

                Section("Report") {
                    Button(copied ? "Copied to clipboard" : "Copy report") {
                        UIPasteboard.general.string = report()
                        copied = true
                    }
                }
            }
            .navigationTitle("Sideload Probe")
        }
        .onAppear { audio.requestPermission() }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
    }

    private func report() -> String {
        """
        Sideload Probe report
        Build: \(Self.build)
        iOS: \(UIDevice.current.systemVersion)
        Model: \(Self.modelIdentifier)
        Mic permission: \(audio.micPermission)
        Echo cancellation: \(audio.voiceProcessing)
        Route: \(audio.route)
        Interruptions: \(audio.interruptions)
        Background test: \(audio.backgroundReport)
        Recognition permission: \(speech.recognitionPermission)
        On-device recognition: \(speech.onDeviceRecognition)
        Voices: \(speech.voices)
        Speak test: \(speech.speakStatus.isEmpty ? "not run" : speech.speakStatus)
        """
    }

    static var build: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let number = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(number))"
    }

    /// Hardware model such as "iPhone16,1". Not the device's name.
    static var modelIdentifier: String {
        var info = utsname()
        uname(&info)
        return withUnsafePointer(to: &info.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
    }
}
