# Store Readiness

Everything needed to publish the CodeBro client, and who must do it. Status: prepared, not
submitted (store accounts and signing keys belong to the human owner).

## Metadata

| Field | Value |
| --- | --- |
| App name | CodeBro |
| Package / bundle id | `com.codebro.tango` (flavors: `.dev`, `.staging`) |
| Version | From `pubspec.yaml` (`1.1.0+2`) |
| Category | Education |
| Contact | GitHub: yassinalkhulaqi |

## Permissions review

| Platform | Permission | Why | User-facing? |
| --- | --- | --- | --- |
| Android | `INTERNET` | Talks to the CodeBro API | No prompt |
| iOS | None beyond defaults | No camera, mic, location, contacts or tracking | - |

Rules to keep it this way: no advertising SDKs, no analytics, no location, no contacts, no push
provider yet. Any new plugin that adds a permission must be reviewed here first.

## Privacy and data safety

The authoritative data inventory is [`docs/PRIVACY.md`](../PRIVACY.md).

- Data collected: account details (email, display name, optional avatar link/bio, locale),
  learning progress and quiz attempts, XP/streaks/badges, user-created social content,
  notifications, hashed session/reset tokens.
- Not collected: location, contacts, payment data, health, browsing history, advertising id.
- Data is not sold and not shared for advertising.
- In-app account deletion and data export exist (Security centre).
- Privacy policy URL: the published copy of `docs/PRIVACY.md` (the human must host it).

### Google Play data safety (suggested answers)

| Question | Answer |
| --- | --- |
| Does your app collect or share user data? | Collects data, does not share it |
| Data types | Personal info (email, name); App activity (in-app actions, learning progress) |
| Purpose | App functionality, account management, security |
| Encrypted in transit | Yes (HTTPS in release builds) |
| Users can request deletion | Yes - in-app |
| Data sold | No |

### App Store privacy (suggested answers)

- Data linked to the user: contact info (email), user content, identifiers (account id),
  usage data (progress). Purpose: app functionality.
- No tracking, no advertising data, no location, no purchases.

## Release artifacts

```bash
flutter build appbundle --release --flavor prod --dart-define=FLAVOR=prod
flutter build ipa --release --flavor prod --dart-define=FLAVOR=prod
flutter build web --release --dart-define=FLAVOR=prod \
  --dart-define=API_BASE_URL=https://api.codebro.dev/api/v1
```

- Android signing: `android/key.properties` + keystore (git-ignored; the human owns it).
- iOS: Xcode signing team, App Store Connect record.
- API base URL must be HTTPS for release builds.

## Manual steps required from the human

1. Create the Play Console and App Store Connect entries.
2. Host the privacy policy and terms at public URLs.
3. Produce the release keystore / signing certificates.
4. Take real screenshots on a device (none are committed - do not fabricate them).
5. Fill the store listings, content rating questionnaire and data-safety forms with the answers above.
6. Upload and submit.

## Pre-submission checklist

- [ ] `flutter analyze`, `flutter test` and the CI workflows are green on the release commit
- [ ] Version and build number bumped in `pubspec.yaml`
- [ ] `CHANGELOG.md` has an entry for the release
- [ ] Release build points at the production HTTPS API
- [ ] Privacy policy and terms pages reachable in-app
- [ ] No debug banners, demo credentials or placeholder content in release
- [ ] Data safety / privacy forms match `docs/PRIVACY.md`
- [ ] Screenshots and listing copy ready
