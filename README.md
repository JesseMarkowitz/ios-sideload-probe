# iOS Sideload Probe

A throwaway iPhone app for one question: **can an iPhone app be written on Linux, built in
GitHub Actions, and sideloaded with a free Apple ID, and what does it get to do once it's
there?**

There's no Mac in the loop. GitHub's macOS runners build the app; the IPA is sideloaded from Windows
or Linux.

## What the app checks

| Check | What it tells you |
| --- | --- |
| It runs at all | The free-Apple-ID install worked: Developer Mode could be turned on, and nothing on the phone (such as a management profile) blocked it |
| Microphone permission and level | The microphone works in a sideloaded app |
| Echo cancellation | Apple's voice processing (needed to talk over a voice reply) is available |
| Audio route | Where audio goes: speaker, headphones, Bluetooth hands-free (`BluetoothHFP`), CarPlay |
| Background audio | Whether the microphone keeps delivering audio while another app is in front or the screen is locked |
| Speech recognition | Permission, and whether recognition can run on the device |
| Voices | How many English voices are installed, and how many are enhanced or premium |
| Speaking in the background | Whether the app can still speak while another app is in front |

**Privacy:** the app makes no network connections. Microphone audio is reduced to a loudness level and
buffer timings in memory, and is never stored or sent. The report lists only the iOS version, the
hardware model (such as `iPhone16,1`, not the device's name), audio port types (not names) and the
results.

## How it's built

`.github/workflows/build.yml` runs on every push to `main` on the `macos-26` runner:

1. Installs [XcodeGen](https://github.com/yonaskolb/XcodeGen) and generates the Xcode project from
   `project.yml`. The project file isn't committed.
2. Builds an **unsigned** Release app for iPhone and zips it into `SideloadProbe-<run>.ipa`.
   Sideloading signs it with your Apple ID.
3. Builds for the simulator, launches it, and takes a screenshot.
4. Uploads two artifacts: the IPA, and the build logs plus the screenshot.

The simulator can't test the microphone, background audio or Bluetooth. Only a real phone can.

## Installing it on a phone

1. Download `SideloadProbe-ipa-<run>` from the workflow run's **Artifacts** and unzip it to get the `.ipa`.
2. Sideload it with [Sideloadly](https://sideloadly.io/) (Windows or macOS):
   - connect the iPhone by USB;
   - drop in the IPA;
   - enter an Apple ID.

   A separate Apple ID made only for sideloading keeps your main one out of the tool.
3. On the iPhone, trust the developer: **Settings → General → VPN & Device Management**, under the
   Apple ID's developer app.
4. Turn on **Settings → Privacy & Security → Developer Mode**, then restart. The switch appears only
   after a developer-signed app has been installed. If it's missing or greyed out, that's a result
   too: something on the phone is blocking it.

Apps signed with a free Apple ID stop opening after 7 days. Sideload again to renew.

## The test, in order

1. Open the app. The **Install** section filling in means the install worked.
2. Allow the microphone. Tap **Start microphone** and speak: the bar should move.
3. Note **Echo cancellation** and **Route**.
4. **Background:**
   - with the microphone running, switch to Maps (or lock the screen) for about a minute;
   - come back and read the line under the button.

   PASS means audio kept arriving the whole time.
5. Tap **Check speech** and allow recognition. Note the results.
6. **Speaking in the background:** tap **Speak in 15 seconds**, then switch to Maps. You should hear
   the sentence.
7. Repeat steps 4 and 6 in the car over Bluetooth or CarPlay, if you can.
8. Tap **Copy report** and paste it wherever you're collecting results.

Separately, **Settings → General → VPN & Device Management → (the management profile)** shows what
that profile can see and restrict on the phone.
