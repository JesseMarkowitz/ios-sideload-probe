import SwiftUI

@main
struct ProbeApp: App {
    @StateObject private var audio = AudioProbe()
    @StateObject private var speech = SpeechProbe()

    var body: some Scene {
        WindowGroup {
            ContentView(audio: audio, speech: speech)
        }
    }
}
