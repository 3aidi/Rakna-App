# Smart Parking Reservation

A lightweight Flutter project (`smart_parking`) structured as a **single Flutter codebase** containing **two completely separate applications** backed by a shared Firebase project and shared data layer:

- **Driver Mobile Application** (Flutter Android)
- **Admin Web Dashboard** (Flutter Web)

---

## Project Objectives

- Provide drivers with a dedicated mobile experience to browse parking areas, check space availability, reserve parking spaces, and manage active reservations.
- Provide administrators with a dedicated web dashboard to monitor parking operations, manage parking areas/spaces, and oversee reservations.
- Keep driver and admin interfaces, navigation, and entry points strictly isolated while sharing common data models, repository contracts, Firebase data sources, and authentication primitives.

---

## Application Architecture

This repository uses a lightweight, feature-organized architecture inside a single Flutter codebase:

- **Strict App Separation:** The Driver Mobile App and Admin Web Dashboard have independent entry points, root widgets, and routers. The admin interface is never embedded inside the driver application's navigation or UI.
- **Shared Core & Data Layer:** Both applications share `core/` utilities and `data/` models, repositories, and Firebase data sources.
- **Feature Isolation:** UI and feature logic are organized under `features/authentication/`, `features/driver/`, and `features/admin/`.

### Two Applications & Entry Points

| Application | Target Platform | Entry Point | Root Widget | Router |
| :--- | :--- | :--- | :--- | :--- |
| **Driver Mobile Application** | Android | `lib/main.dart` | `DriverApp` (`lib/app/driver_app.dart`) | `DriverRouter` (`lib/core/router/driver_router.dart`) |
| **Admin Web Dashboard** | Web | `lib/main_admin.dart` | `AdminApp` (`lib/app/admin_app.dart`) | `AdminRouter` (`lib/core/router/admin_router.dart`) |

Both `lib/main.dart` and `lib/main_admin.dart` initialize Firebase via `DefaultFirebaseOptions.currentPlatform` before launching `DriverApp` or `AdminApp`.

---

## Shared Firebase Backend

Both applications connect to the same Firebase project (`smart-parking-cbd24`) for authentication (`firebase_auth`) and database persistence (`cloud_firestore`, including the `spaces` and `reservations` collections) through the shared `lib/data/` layer.

- **Android Firebase Setup (Configured):** Configured in `firebase.json`, `android/app/google-services.json` (package `com.aidi.smart_parking`), `android/app/build.gradle.kts` (`ndkVersion = "28.2.13676358"`), and `lib/firebase_options.dart` (`DefaultFirebaseOptions.android`).
- **Web Firebase Setup (Configured):** Flutter `web/` platform files are generated and Web Firebase options are registered in `firebase.json` and `lib/firebase_options.dart` (`DefaultFirebaseOptions.web`).
- **Firestore Security Rules (Pending):** `firestore.rules` is not yet added to the repository or deployed.

---

## Folder Structure

Empty leaf directories contain `.gitkeep` files so the full structure is preserved in Git.

```text
lib/
├── main.dart
├── main_admin.dart
├── firebase_options.dart
│
├── app/
│   ├── driver_app.dart
│   └── admin_app.dart
│
├── core/
│   ├── constants/
│   ├── theme/
│   ├── router/
│   │   ├── driver_router.dart
│   │   └── admin_router.dart
│   ├── widgets/
│   └── utils/
│
├── data/
│   ├── models/
│   │   ├── user_model.dart
│   │   ├── area_model.dart
│   │   ├── space_model.dart
│   │   └── reservation_model.dart
│   ├── repositories/
│   │   ├── auth_repository.dart
│   │   ├── area_repository.dart
│   │   └── reservation_repository.dart
│   └── datasources/
│       └── firebase/
│
└── features/
    ├── authentication/
    │   ├── screens/
    │   ├── widgets/
    │   └── providers/
    ├── driver/
    │   ├── home/
    │   │   ├── screens/
    │   │   └── widgets/
    │   ├── parking/
    │   │   ├── screens/
    │   │   └── widgets/
    │   ├── booking/
    │   │   ├── screens/
    │   │   └── widgets/
    │   ├── reservations/
    │   │   ├── screens/
    │   │   └── widgets/
    │   └── profile/
    │       ├── screens/
    │       └── widgets/
    └── admin/
        ├── dashboard/
        │   ├── screens/
        │   └── widgets/
        ├── parking/
        │   ├── screens/
        │   └── widgets/
        └── reservations/
            ├── screens/
            └── widgets/
```

---

## Directory Responsibilities

| Path | Responsibility |
| :--- | :--- |
| `lib/main.dart`, `lib/main_admin.dart` | Application entry points for the Driver Mobile App and Admin Web Dashboard. |
| `lib/firebase_options.dart` | FlutterFire-generated Firebase configuration options for Android and Web. |
| `lib/app/` | Root `MaterialApp` configuration for each application (`DriverApp`, `AdminApp`). |
| `lib/core/` | Shared constants, theme configuration, reusable UI widgets, utility helpers, and separate app routers (`driver_router.dart`, `admin_router.dart`). |
| `lib/data/models/` | Shared domain data models (`UserModel`, `AreaModel`, `SpaceModel`, `ReservationModel`) aligned with Firestore collections. |
| `lib/data/repositories/` | Application-facing data access contracts (`AuthRepository`, `AreaRepository`, `ReservationRepository`). |
| `lib/data/datasources/firebase/` | Firebase-specific data source implementations (Firestore / Firebase Auth). |
| `lib/features/authentication/` | Authentication screens, widgets, and state/providers shared by both applications. |
| `lib/features/driver/` | Driver-facing features: `home`, `parking`, `booking`, `reservations`, and `profile`. |
| `lib/features/admin/` | Admin-facing features: `dashboard`, `parking`, and `reservations`. |

---

## Technology Stack

Based on the current `pubspec.yaml`:

- **Framework & SDK:** Flutter SDK, Dart SDK (`^3.14.0`)
- **Firebase:**
  - `firebase_core: ^5.2.0`
  - `firebase_auth: ^7.1.0`
  - `cloud_firestore: ^7.2.0`
- **UI & Icons:**
  - `material_ui: ^1.1.0`
  - `cupertino_icons: ^1.0.8`
- **Testing & Linting (`dev_dependencies`):**
  - `flutter_test` (Flutter SDK)
  - `flutter_lints: ^6.0.0`

---

## Development Setup & Run Commands

### Prerequisites

- Flutter SDK installed and configured (`flutter doctor`)
- Android SDK / emulator or physical Android device (with Android NDK `28.2.13676358` configured in `android/app/build.gradle.kts`)
- Chrome / Web tooling (for Admin Web Dashboard)

### Common Commands

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Run static analysis:**
   ```bash
   flutter analyze
   ```

3. **Run the Driver Mobile App (Android):**
   ```bash
   flutter run -t lib/main.dart
   ```

4. **Run the Admin Web Dashboard (Web):**
   ```bash
   flutter run -d chrome -t lib/main_admin.dart
   ```

---

## Current Implementation Status

> **Note:** This repository is currently at the **architecture scaffolding stage**. Application features and business logic have not been implemented yet.

### Already Configured
- Flutter project workspace and `pubspec.yaml` dependencies (`firebase_core`, `firebase_auth`, `cloud_firestore`, `material_ui`, `cupertino_icons`).
- Android platform configuration (`android/app/build.gradle.kts` pinned to `ndkVersion = "28.2.13676358"`) and Android Firebase integration (`smart-parking-cbd24`, `android/app/google-services.json`, `DefaultFirebaseOptions.android`).
- Flutter `web/` platform directory and Web Firebase integration (`DefaultFirebaseOptions.web` in `lib/firebase_options.dart`).
- Dual entry points (`lib/main.dart` and `lib/main_admin.dart`), root app shells (`DriverApp`, `AdminApp`), and isolated placeholder routers (`DriverRouter`, `AdminRouter`).
- Default Flutter counter demo and `test/widget_test.dart` removed.

### Architecture Prepared for Future Implementation
- Git-tracked folder skeleton (with `.gitkeep` placeholders) for `core/`, `data/` (`models/`, `repositories/`, `datasources/firebase/`), `features/authentication/`, `features/driver/`, and `features/admin/`.
- Minimal placeholder model and repository declarations (`UserModel`, `AreaModel`, `SpaceModel`, `ReservationModel`, `AuthRepository`, `AreaRepository`, `ReservationRepository`) aligned with Firestore `spaces` and `reservations` collections.

### Not Yet Implemented
- Authentication (sign-in, sign-up, role resolution, route guards).
- Parking area and space CRUD operations.
- Driver parking discovery, booking flow, reservation management, and profile screens.
- Admin dashboard analytics, parking management UI, and reservation oversight screens.
- Firestore queries and Firebase data source implementations.
- `firestore.rules` file and deployed Firestore security rules.
- Automated unit, widget, and integration tests.
