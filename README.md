# 🎵 Offline Mobile Music Player with AI DJ & Real-Time Mixer

A high-performance, fully offline mobile music player for Android and iOS with a sleek dark UI, a dual-deck audio engine for DJ-style crossfading, and an offline AI DJ that delivers live voiceovers between tracks — no internet connection required.

[![Flutter](https://img.shields.io/badge/Flutter-3.0%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-informational)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

---

## 📸 Preview

> Screenshots coming soon — add real captures to `/assets/screenshots` and reference them here, e.g.:
> `![Dark theme UI](assets/screenshots/ui-dark-theme.png)`

| Dark Theme UI | Dual-Deck Crossfade |
| :---: | :---: |
| *screenshot placeholder* | *screenshot placeholder* |

---

## 🌟 Key Features

- **📱 Sleek Dark UI** — minimalist design with a pure black palette (`#121212`), green accent (`#1DB954`), dynamic album art, and persistent bottom playback controls.
- **📁 Local Media Scanner** — automatically scans and indexes local storage (`.mp3`, `.m4a`, `.flac`) for metadata, duration, artist info, and embedded artwork.
- **🎛️ Dual-Deck Crossfading** — two parallel audio players (Deck A / Deck B) handle automated volume interpolation, beat-matched fades, and gapless transitions.
- **🎙️ Offline AI DJ Voice** — an on-device text-to-speech engine announces upcoming tracks and artist transitions over ducked audio channels, fully offline.
- **🔊 Custom EQ & FX** — native 3-band/5-band equalizer for manual bass, mid, and treble tuning.

---

## 🏗️ Architecture

```text
[ Local Storage / Media Scan ]
              │
              ├──► [ Deck A (AudioPlayer 1) ] ──┐
              │                                 ├──► [ Master EQ & FX ] ──► [ Output ]
              └──► [ Deck B (AudioPlayer 2) ] ──┘
                                                 │
[ Offline TTS Engine (Voice DJ) ] ── (audio ducking) ┘
```

---

## 🛠️ Tech Stack

| Layer | Technology | Purpose |
|---|---|---|
| Framework | Flutter (Dart) | Cross-platform mobile app development |
| Audio Engine | `just_audio` / `just_audio_background` | Dual-deck background playback & lock-screen controls |
| Media Indexing | `on_audio_query` | Local media scanning & artwork extraction |
| Permissions | `permission_handler` | Cross-platform storage/media permissions |
| Voice Engine | `flutter_tts` | Offline voice commentary generation |

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK ≥ 3.0.0
- Android Studio or Xcode
- Android 8.0+ device/emulator, or an iOS device/simulator

### Installation

```bash
git clone https://github.com/your-username/offline-spotify-ai-dj.git
cd offline-spotify-ai-dj
flutter pub get
```

### Permissions

- **Android** — add `READ_MEDIA_AUDIO` and `READ_EXTERNAL_STORAGE` to `android/app/src/main/AndroidManifest.xml`.
- **iOS** — add `NSAppleMusicUsageDescription` to `ios/Runner/Info.plist`.

### Run

```bash
flutter run
```

---

## 🕹️ How It Works

### Dual-Deck Crossfade Engine
Two player instances eliminate latency when pre-loading the next track:
1. 6 seconds before the current track ends, the inactive deck pre-loads the next song at `0.0` volume.
2. Over the next 4 seconds, a timer interpolates volume — Deck A fades `1.0 → 0.0` while Deck B fades `0.0 → 1.0`.

### Offline AI DJ Voice Interruption
When DJ Mode is enabled:
1. The active track ducks to 20% volume during transitions.
2. The on-device TTS engine plays a short intro (e.g. *"Up next, switching it up with [Artist Name]..."*).
3. Once the snippet finishes, the next track crossfades back up to full volume.

---

## 📄 License

Licensed under the [MIT License](LICENSE).
