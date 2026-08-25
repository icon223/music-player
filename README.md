

---

## 📸 Interface & Concepts

| Dark Theme UI Layout | DJ Crossfading Hardware Logic |
| :---: | :---: |
| <Image src="image_agent_tag_7132531590506772186" alt="Spotify UI mobile dark theme interface mockup" caption="Spotify-Inspired Interface" /> | <Image src="image_agent_tag_7132531590506771115" alt="Hardware DJ crossfader console" caption="Dual-Deck Crossfade Controller" /> |

---

## 🌟 Key Features

* **📱 Spotify-Inspired Dark UI:** Minimalist, sleek design featuring a pure black palette (`#121212`), Spotify Green accents (`#1DB954`), dynamic album art, and persistent bottom playback controls.
* **📁 Local Media Scanner:** Automatically scans, parses, and indexes local device storage (`.mp3`, `.m4a`, `.flac`) for track metadata, duration, artists, and embedded artwork.
* **🎛️ Seamless Dual-Deck DJ Crossfading:** Uses two parallel audio players (`Deck A` and `Deck B`) to execute automated volume interpolation, beat-matched fades, and gapless transitions.
* **🎙️ Offline Voice AI DJ:** An integrated Text-to-Speech (TTS) engine that announces upcoming tracks and artist transitions over dynamic audio-ducking channels—100% offline.
* **🔊 Custom EQ & FX Controls:** Native 3-band/5-band Equalizer controls for manual tuning of bass, mid, and treble frequencies.

---

## 🏗️ Architecture & Flow

<Image src="image_agent_tag_7132531590506773257" alt="Application Architecture Diagram showing storage, processing, and UI flow" caption="Mobile App Architectural Data Flow" />

```text
[ Local Storage / Media Scan ]
              │
              ├───► [ Deck A (AudioPlayer 1) ] ───┐
              │                                   ├───► [ Master Equalizer & FX ] ──► [ Output ]
              └───► [ Deck B (AudioPlayer 2) ] ───┤
                                                  │
[ Offline TTS Engine (Voice DJ) ] ── (Audio Ducking) ┘

🛠️ Tech Stack
| Layer | Technology | Purpose |
|---|---|---|
| Framework | Flutter (Dart) | Cross-platform mobile application development |
| Audio Engine | just_audio & just_audio_background | Dual-deck background playback & lock-screen controls |
| Media Queries | on_audio_query | Efficient local media indexing & artwork extraction |
| Permissions | permission_handler | Cross-platform storage and media permissions management |
| Voice Engine | flutter_tts | Offline voice commentary generation |
🚀 Getting Started
Prerequisites
 * Flutter SDK (>=3.0.0)
 * Android Studio or Xcode setup for mobile development.
 * Android device (Android 8.0+) or iOS physical/simulator device.
Installation
 * Clone the repository:
   git clone [https://github.com/your-username/offline-spotify-ai-dj.git](https://github.com/your-username/offline-spotify-ai-dj.git)
cd offline-spotify-ai-dj

 * Install dependencies:
   flutter pub get

 * Configure Permissions:
   * Android: Ensure READ_MEDIA_AUDIO and READ_EXTERNAL_STORAGE permissions are set in android/app/src/main/AndroidManifest.xml.
   * iOS: Include NSAppleMusicUsageDescription in ios/Runner/Info.plist.
 * Run the App:
   flutter run

🕹️ Configuration & Features Breakdown
1. Dual-Deck Crossfade Engine
The application initializes two separate player instances to eliminate latency when pre-loading the next track:
 * At 6 seconds before track end, the inactive deck pre-loads the next song at 0.0 volume.
 * Over 4 seconds, an automated timer interpolates volume on Deck A (1.0 -> 0.0) while fading in Deck B (0.0 -> 1.0).
2. Offline AI DJ Voice Interruption
When DJ Mode is enabled:
 * The active playing track automatically ducks to 20% volume during transitions.
 * The device's local TTS engine triggers dynamic intro commentary (e.g., "Up next, switching it up with [Artist Name]...").
 * Upon snippet conclusion, the next track crossfades smoothly up to full volume.
📄 License
This project is licensed under the MIT License — see the LICENSE file for details.

