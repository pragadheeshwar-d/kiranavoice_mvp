# KiranaVoice — Free MVP

A local-first Tamil + Tanglish kirana shop ledger for Android and Web.

## Included in this starter

- Customer directory
- Udhaar (credit) entries
- Payment entries
- Customer outstanding balances
- Product inventory and low-stock status
- Restock list
- Voice input with `speech_to_text`
- Spoken confirmations with `flutter_tts`
- Local persistence using `shared_preferences`
- No paid APIs, API keys, cloud database, or mandatory hosting

## Requirements

- Flutter stable (Dart 3.3+)
- Android Studio / Android SDK for Android builds
- Chrome for Web development

Check your setup:

```bash
flutter doctor
```

## Quick Start

Platform scaffolding for Android and Web is already included in this repository.

1. Install dependencies:
```bash
flutter pub get
```

2. Run on Web:
```bash
flutter run -d chrome
```

3. Run on Android:
```bash
flutter run -d <device-id>
```

4. **Try Demo Data**: In the app's top-right menu (⋮), tap **Load Demo Data** to immediately populate sample customers (Ramesh, Suresh, Priya), inventory (Rice, Tata Salt, Sugar), and ledger entries to test voice commands!

## Run with Docker (One-Command Start)

You can launch the web application in a container with a single command:

```bash
docker compose up
```

Or build and run using Docker CLI:

```bash
docker build -t kiranavoice .
docker run -p 8080:80 kiranavoice
```

Open `http://localhost:8080` in your web browser.

## Run on Android

Enable USB debugging or start an Android emulator:

```bash
flutter pub get
flutter devices
flutter run -d <device-id>
```

## Build

```bash
flutter build apk --release
flutter build web --release
```

Web output is generated in `build/web/`. APK output is generated under
`build/app/outputs/flutter-apk/`.

## Voice commands (Tamil / Tanglish examples)

The command parser supports simple, predictable patterns. Examples:

- `Ramesh ku 240 rooba udhaar add pannu`
- `Ramesh-kku 240 kadan add pannu`
- `Ramesh paid 100`
- `Ramesh 100 rooba kuduthaar`
- `Ramesh balance evlo`
- `rice stock evlo`
- `rice stock 20 add pannu`
- `Tata salt restock add pannu`

Tap the microphone, speak one command, then tap **Process command**.
If the transcript or extracted amount/name is wrong, edit the transcript before
processing. Financial entries are never silently inferred from an unclear command.

## Data and privacy

Data is stored on the device/browser profile. This MVP does not sync between
devices, send WhatsApp messages, or back up data to a server. Clearing browser
site data or uninstalling the app may remove local data. Export/backup and
multi-device sync should be added before using this for important business
records.

## Speech recognition notes

`speech_to_text` uses platform/browser speech recognition. Tamil locale support
and offline recognition depend on the device, installed speech services, and
browser. The app's ledger functions remain usable without speech recognition.

## Project structure

```text
lib/
  main.dart
  models/
    customer.dart
    product.dart
    ledger_entry.dart
  services/
    local_store.dart
    command_parser.dart
    voice_service.dart
  screens/
    home_screen.dart
```

## Important MVP boundaries

- Currency is stored as integer paise.
- A payment reduces outstanding balance; it does not delete old credit.
- Stock changes are explicit.
- Restock reminders do not increase current stock.
- The parser is intentionally conservative. Review the transcript and
  confirmation before saving any financial transaction.
