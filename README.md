# Kardo

Kardo is a Flutter mobile app for turning business cards into saved contacts.

Right now the app is built around a phone-first flow:

- capture a card with the camera or import one from the photo library
- store the image in app-owned local storage
- run OCR on-device
- parse the extracted text into contact fields
- let the user review and edit the result
- save or update the contact in the device address book
- open an exact LinkedIn profile URL when the card contains one, or fall back to a LinkedIn search

## What Is Live Today

- Flutter app with four main areas: Home, Scans, Contacts, and Settings
- Camera capture and gallery import
- Immediate persisted scan drafts backed by SQLite
- App-owned copy of picked images so scan files do not disappear from temp storage
- Native OCR:
  - iOS: Apple Vision
  - Android: ML Kit Text Recognition
- Local parsing for:
  - full name
  - company
  - job title
  - email
  - phone
  - website
  - address
  - exact LinkedIn profile URL when present on the card
- Optional AI parsing in Settings using either:
  - OpenAI
  - Gemini
  - Claude
- Secure local storage for AI settings and API keys with `flutter_secure_storage`
- Hybrid parsing flow:
  - OCR happens locally on-device
  - AI is only used for text parsing after OCR, and only when enabled
- Auto-read on first open after a new image is captured or imported
- Manual review and field editing on the scan detail screen
- Duplicate detection before saving
- Merge flow for duplicate scans
- Save to phone contacts with permission handling
- Update an existing phone contact after a scan was already saved
- Search on both the Scans and Contacts screens
- Swipe-to-delete and batch selection/delete on the Scans screen
- LinkedIn behavior that is honest:
  - exact profile URL opens directly when available
  - otherwise the app opens a LinkedIn search
  - no fake LinkedIn match percentages

## What Is Not Live Right Now

- Google Contacts sync is not active in the live UI
- Google-related code is still in the codebase, but it is commented out and parked for later work
- There is no live app-owned Google OAuth flow yet
- There is no real LinkedIn API enrichment or profile lookup integration
- AI does not perform OCR; OCR stays native and on-device

## Current User Flow

1. Open `Scans`
2. Use the camera or import a card image
3. Kardo creates a local scan draft immediately
4. On the review screen, Kardo auto-attempts the first read
5. OCR extracts raw text on-device
6. Parsing fills contact fields using local logic or optional AI parsing
7. The user reviews or edits the result
8. If Kardo detects a likely duplicate, the user can merge before saving
9. The contact can then be saved to the phone address book

## LinkedIn Behavior

Kardo does not pretend to know a person's LinkedIn profile unless it actually has a profile URL.

- If the card text contains a LinkedIn profile URL, Kardo stores it and opens that exact profile
- If there is no exact profile URL, Kardo can open a LinkedIn search based on the parsed contact details
- The app does not show fake confidence chips or fake profile-match scores

## AI Parsing

AI parsing is optional and configured in `Settings`.

- supported providers: OpenAI, Gemini, and Claude
- OCR still runs locally on-device first
- when AI is enabled and a key is present, Kardo sends OCR text to the selected provider for parsing
- when AI is disabled or unavailable, Kardo uses the local parser
- when AI fails, Kardo falls back to the local parser

Default models currently used:

- OpenAI: `gpt-4o-mini`
- Gemini: `gemini-2.5-flash`
- Claude: `claude-3-haiku-20240307`

## Storage

- scan records are stored locally in SQLite
- scan images are copied into the app documents directory
- AI settings are stored locally in secure storage

## Tech Stack

- Flutter
- Riverpod
- GoRouter
- `sqflite`
- `image_picker`
- `path_provider`
- `flutter_secure_storage`
- `flutter_contacts`
- `permission_handler`
- `url_launcher`
- `http`
- Heroicons Flutter

## Platform Notes

- iOS and Android are both supported in the codebase
- iOS contact saving treats both `granted` and `limited` permission as authorized
- secure AI settings storage includes a retry path for iOS Keychain duplicate-item failures

## Development

```bash
flutter pub get
flutter run
dart analyze
flutter test
```

Android release build:

```bash
flutter build apk --release
```

Expected APK output:

`build/app/outputs/flutter-apk/app-release.apk`
