# InternInsight

InternInsight is a Flutter app where Sabancı University students share and explore internship experiences at companies, universities and research institutes. Students verify their internship first, then share a detailed review: role, dates, salary, interview process and technologies used.

**Course:** CS310 Mobile Application Development · **Group 41**

**Team:** Ali Kaan Koç (33832), Efe Osmanağaoğlu (33979), Selin İldeniz (35847)

- **Step 1 coordinator:** Ali Kaan Koç
- **Step 2 coordinator:** Efe Osmanağaoğlu
- **Step 3 coordinator:** Selin İldeniz
- **Step 4 coordinator:** Selin İldeniz
- **Step 5 coordinator:** Ali Kaan Koç

## Current status: Step 5 (final build, version 1.0.0)

- **Firebase Authentication:** sign up, log in, log out, password reset email, and a session that is kept after the app restarts
- **Cloud Firestore:** create, read, update and delete for experiences, with live updates and an offline copy on the device
- **Offline support:** saved data stays visible, a banner shows how old it is, and changes made offline are sent later
- **Local persistence:** search filters, last selected tab and unfinished experience form are restored for each user
- **Loading, empty and error states:** shown on every screen that loads data

The Android APK is attached to the [v1.0 release](https://github.com/AliKaanKoc2/InternInsight/releases/tag/v1.0).

## Flutter version

- Flutter **3.47.9** (stable channel)
- Dart **3.13.7**

## How to run

1. Install Flutter 3.47.9 and start an **Android emulator** (minSdk 23). Firebase is configured for Android only, so Chrome, iOS and desktop targets will not connect.
2. In the project folder run:

```
flutter pub get
flutter run
```

3. Create an account with an `@sabanciuniv.edu` email, or use the test accounts listed in our Step 5 PDF.

The Firebase config files (`android/app/google-services.json`, `lib/firebase_options.dart`) are in the repository, so no extra setup is needed. These files hold only public client identifiers. No passwords, service-account keys or other secrets are committed.

### Tests

```
flutter analyze
flutter test
```

The tests use fake services and in-memory storage, so they need no Firebase connection or network.

### Release APK

```
flutter build apk --release
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the default debug key.

## Data source setup

The app uses our Firebase project, so there is nothing to set up. To use your own project:

1. Create a Firebase project, enable **Email/Password** sign-in and create a **Cloud Firestore** database.
2. Run `flutterfire configure` in the project folder.
3. Publish `firestore.rules` in the Firestore Rules tab.
4. Add documents to the `organizations` collection with `name`, `type`, `industry`, `location` and `logoUrl`.

## Main flow

1. **Sign up / log in:** `AuthWrapper` opens Login or the main app depending on the Firebase session.
2. **Verify an internship:** Profile → Internship verification. The student picks an organization and submits a request (status `Pending`).
3. **Admin review:** an admin (Profile → Admin verification) approves the request, or rejects it with a reason.
4. **Share an experience:** the Add tab only lists organizations whose verification is approved. The form has 4 parts: Internship, Review, Interview and Tech.
5. **Explore:** Home feed, Search with filters and sorting, organization pages with average rating and interview summary, saved experiences and followed organizations.
6. **Edit / delete:** the author can edit or delete their own experiences from Profile → My experiences.

Admins are set only from the Firebase console, by adding a document to the `admins` collection whose ID is the user's UID.

## Architecture

```
Screen  →  Provider (ChangeNotifier)  →  Service  →  Firebase
  ↑             │
  └─ context.watch / notifyListeners
```

- **Models** convert Firestore data with `fromMap` / `toMap`.
- **Services** are the only classes that talk to Firebase.
- **Providers** hold the state (data, loading, error) and call `notifyListeners()`.
- **Screens and widgets** read from providers with `context.watch` and call provider methods with `context.read`.

## Persistence and offline support

| Data | Where it is kept | Class |
|------|------------------|-------|
| Experiences, organizations, saved, followed, own requests | Firestore's offline copy on the device | the Firestore services |
| Time of the last update from the server | Shared Preferences | `SyncTimeStore` |
| Search filters and sort order | Shared Preferences | `SearchPreferences` |
| Last selected tab | Shared Preferences | `TabPreferences` |
| Unfinished experience form | Shared Preferences (JSON) | `ExperienceDraftStore` |

- **Offline:** lists that were loaded before stay visible, and a banner shows when they were last updated.
- **Changes made offline:** Firestore applies them to its local copy at once and sends them when the connection is back. The app waits 5 seconds for the server, then tells the user that the change will be sent later.
- **Back online:** Firestore reconnects by itself, the lists refresh and the banner disappears.
- **Separate users:** every Shared Preferences key contains the user's UID, private Firestore data is only read from the signed-in user's own path or query, and providers clear their data on logout.
- **Invalid data:** missing or damaged values become defaults. Passwords are never stored by the app.

## Project structure

```
lib/
├── core/
│   ├── routes/        named routes (AppRoutes)
│   └── theme/         colors, spacing, text styles, app theme
├── data/models/       Experience, Organization, VerificationRequest, StudentProfile
├── services/          Firebase access (auth, experiences, organizations,
│                      verification, admin, saved/followed) and local storage
│                      (search filters, last tab, form draft, last update time)
├── providers/         Auth, Experience, Organization, Verification, Admin,
│                      Search, SavedExperiences, FollowedOrganizations
├── screens/           one folder per feature (auth, home, search, organizations,
│                      experience, saved, profile, verification, admin)
├── widgets/           cards, logo, offline banner, loading/empty/error views
├── firebase_options.dart
└── main.dart          Firebase init, MultiProvider, AuthWrapper
firestore.rules        Firestore security rules
test/                  unit and widget tests
```

## Firestore data

| Collection | Contents |
|------------|----------|
| `users/{uid}` | Student profile: name, email, major, graduation year |
| `users/{uid}/savedExperiences` | Bookmarked experiences |
| `users/{uid}/followedOrganizations` | Followed organizations |
| `organizations` | Companies, universities and research institutes (read-only in the app) |
| `experiences` | Shared internship experiences |
| `verificationRequests` | Internship verification requests and their status |
| `admins/{uid}` | Admin accounts (managed from the console) |

`firestore.rules` makes sure that users can only change their own data. Only the author can edit or delete an experience. Only admins can approve or reject verification requests, and only while a request is still `Pending`. Organizations and the admin list cannot be written from the app.

## Tech stack

- **Frontend:** Flutter & Dart
- **Backend:** Firebase Authentication and Cloud Firestore (Spark plan, region `eur3`)
- **State management:** Provider
- **Local storage:** Shared Preferences

The Python/MySQL backend in our Step 1 proposal is left as future work. We used Firebase because it gives authentication, a real-time database and security rules without running our own server.

## Known limitations

- Logging in and signing up need a connection. A user who is already signed in can use the app offline.
- Organization logos are not saved on the device, so a building icon is shown when they cannot be loaded.
- Verification documents are not uploaded, because file storage is not part of the free Firebase plan. The form uses a sample document name.
- An approved verification unlocks the organization, not one specific internship. The role in the experience is not compared with the request.
