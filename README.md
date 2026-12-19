# InternInsight

InternInsight is a Flutter app where Sabancı University students share and explore internship experiences at companies, universities and research institutes. Students verify their internship first, then share a detailed review: role, dates, salary, interview process and technologies used.

**Course:** CS310 Mobile Application Development · **Group 41**

**Team:** Ali Kaan Koç (33832), Efe Osmanağaoğlu (33979), Selin İldeniz (35847)

- **Step 1 coordinator:** Ali Kaan Koç
- **Step 2 coordinator:** Efe Osmanağaoğlu
- **Step 3 coordinator:** Selin İldeniz

## Current status: Step 3 (Firebase app)

The app now runs on real data. Mock data has been removed.

- **Firebase Authentication:** sign up, log in, log out, and a session that is kept after the app restarts
- **Cloud Firestore:** create, read, update and delete for experiences, plus live updates through streams
- **Provider:** state management; screens never call Firebase directly
- **Shared Preferences:** search filters and sort order are saved per user and restored on app start
- **Loading, empty and error states:** shown on every screen that loads data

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

3. Create an account with an `@sabanciuniv.edu` email, or use the test accounts listed in our Step 3 PDF.

The Firebase config files (`android/app/google-services.json`, `lib/firebase_options.dart`) are in the repository, so no extra setup is needed. These files hold only public client identifiers. No passwords, service-account keys or other secrets are committed.

To run the unit and widget tests:

```
flutter test
```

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

## Project structure

```
lib/
├── core/
│   ├── routes/        named routes (AppRoutes)
│   └── theme/         colors, spacing, text styles, app theme
├── data/models/       Experience, Organization, VerificationRequest, StudentProfile
├── services/          Firebase access (auth, experiences, organizations,
│                      verification, admin, saved/followed, search preferences)
├── providers/         Auth, Experience, Organization, Verification, Admin,
│                      Search, SavedExperiences, FollowedOrganizations
├── screens/           one folder per feature (auth, home, search, organizations,
│                      experience, saved, profile, verification, admin)
├── widgets/           ExperienceCard, OrganizationCard, loading/empty/error views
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
