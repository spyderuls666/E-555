# E-555

Voice-Activated Profit and Loss Tracking for Micro-Entrepreneurs in Samarahan.

## Project Information
- Course: KMK3323 Human-Computer Interaction
- University: Universiti Malaysia Sarawak (UNIMAS)
- Framework: Flutter
- Language: Dart
- UI Design: FlutterFlow

## Development Environment
- Flutter 3.47.8
- Dart 3.13.7
- Java 17
- Gradle 8.14
- Android SDK 36
- Android NDK 28.2.13676358

## Getting Started

1. Clone this repository.
2. Open the project in Visual Studio Code.
3. Run flutter pub get.
4. Run flutter devices.
5. Run flutter run.

## Current Status
- UI implementation completed.
- Web and Android debug builds successful.
- Application functionality under development.

## Collaboration
- Use individual feature branches.
- Submit pull requests for integration.
- Do not push directly to main.
- Do not commit credentials or local configuration files.

## Final Functional Release - V9

E-555 is an offline-first financial tracking
application for micro-entrepreneurs.

### Features
- Offline Malay speech recognition
- Automatic transaction classification
- Automatic profit and loss calculation
- Manual transaction entry
- Transaction history and editing
- Daily, weekly and monthly reports
- PDF report generation
- Audio summary using Android TTS
- Adjustable font size
- Dark mode and anti-glare mode
- Daily closing reminders
- Optional user profile
- Draft recovery
- Local backup and restoration

### Technology
- Flutter and Dart
- FlutterFlow
- SQLite
- Sherpa-ONNX
- Kotlin
- SharedPreferences

### Build Instructions

1. Install Flutter and the Android SDK.
2. Run: flutter pub get
3. Ensure assets/offline_voice_ms contains all
   eight required model files.
4. Run: flutter build apk --release

Offline audio summaries require compatible
Malay voice data on the Android device.

### Third-Party Speech Recognition Model

Model: Tiny Malaysian STT Transducer
Publisher: Scicom-intl
License: Apache License 2.0
Source:
https://huggingface.co/Scicom-intl/Tiny-Malaysian-STT-Transducer

Model files are renamed locally for live and
final recognition. See LICENSE_MALAYSIAN_MODEL.txt.

### Testing

58 Dart/Flutter automated checks passed.
Four additional profile widget checks were
not completed.
Android release APK built successfully.

See README_V9_COMPLETE.txt for implementation
details.

