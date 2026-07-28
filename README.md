# Kardo Contact Scanner

Flutter mobile app for scanning business cards, reviewing extracted contact data, saving to device contacts, syncing to Google Contacts, and suggesting likely LinkedIn profiles.

## Product Scope

- Capture or import a business card image
- Run OCR locally on-device
- Parse contact fields for review
- Save to phone contacts
- Sync to Google Contacts with user-provided Google OAuth app credentials
- Suggest likely LinkedIn profiles using search/deep-link flows

## Compliance Position

This build is compliant with the boss request **if we describe LinkedIn correctly**:

- supported: LinkedIn search suggestions and deep links
- not promised: direct LinkedIn profile enrichment through restricted APIs
- not allowed: scraping or unofficial profile extraction

## Stack

- Flutter
- Riverpod
- GoRouter
- SQLite via `sqflite`
- Image intake via `image_picker`
- Google Sign-In via `google_sign_in`
- Google People API via direct REST + `http`
- Apple Vision OCR on iOS
- ML Kit Text Recognition v2 on Android
- External links via `url_launcher`
- Planned native integrations:
  - Device contacts via `flutter_contacts`

## Current Status

Current baseline includes:

- app theme
- tabbed dashboard
- overview, scans, contacts, and settings screens
- persisted scan repository with SQLite
- scan draft seeding and state management via Riverpod
- camera and gallery intake that immediately create persisted scan drafts
- OCR service abstraction backed by native platform OCR
- business card parser heuristics for name, title, company, email, phone, website, and address
- scan review route with editable extracted fields and raw OCR text
- duplicate detection scoring based on email, phone, name, company, and website
- merge review route to consolidate duplicate scans before sync
- phone contacts save/update flow with runtime permission handling
- strong duplicate matches block phone sync until reviewed
- Google OAuth flow via `google_sign_in`
- Google Contacts create/update flow via People API
- persisted Google contact resource metadata for later updates
- LinkedIn suggestion open-in-browser flow
- top LinkedIn suggestion can be launched directly from the contacts list
- settings screen now shows Google OAuth configuration status
- Google session disconnect action for auth recovery
- human-readable Google auth and People API failure messages
- network timeout and offline handling for Google sync
- sync buttons now disable when strong duplicates or missing Google setup would make the action fail
- domain models for scans, contacts, sync states, and LinkedIn suggestions
- iOS camera and photo library usage descriptions
- iOS contacts usage description
- Android contacts permissions
- iOS deployment target raised for Vision-compatible simulator and device support

## Google Setup

Google sync is **BYO OAuth configuration**, not a runtime API key field.

Required:

1. Create Google Cloud OAuth clients for Android, iOS, and Web
2. Enable the Google People API
3. Pass these build-time values:
   - `KARDO_GOOGLE_SERVER_CLIENT_ID`
   - `KARDO_GOOGLE_IOS_CLIENT_ID`
   - `KARDO_GOOGLE_IOS_REVERSED_CLIENT_ID`
4. Add the reversed iOS client ID as a URL scheme in `ios/Runner/Info.plist`

Android note:
- If you do not use `google-services.json`, the server client ID must be supplied at runtime via `KARDO_GOOGLE_SERVER_CLIENT_ID`

## Remaining Polish

1. Real-device verification for Android and iOS Google OAuth setup
2. OCR quality tuning against a representative business-card dataset
3. Final app-store quality copy and empty-state polish
