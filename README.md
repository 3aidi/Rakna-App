# Rakna — Smart Parking Reservation

A Flutter project (`smart_parking`) structured as a **single Flutter codebase** containing **two separate applications** backed by a shared Firebase project and shared data layer:

- **Driver Mobile Application** (Flutter Android)
- **Admin Web Dashboard** (Flutter Web)

---

## Project Objectives

- Provide drivers with a mobile experience to discover nearby parking areas on an interactive map, check real-time space availability, reserve parking spots in advance (Pay at Parking in EGP), and manage active reservations.
- Provide administrators with a dedicated web dashboard to sign in with role-verified admin access and manage parking areas, coordinates, status, and hourly EGP rates.
- Keep driver and admin interfaces, navigation, and entry points strictly isolated while sharing core constants, widgets, utilities, data models, and Firestore repositories.

---

## Application Architecture

This repository uses a clean, feature-organized Flutter architecture inside a single codebase:

- **Strict App Separation:** The Driver Mobile App and Admin Web Dashboard have independent entry points, root widgets, and routers. The admin interface is never embedded inside the driver app.
- **Shared Core & Data Layer:** Both applications share `core/` constants, reusable widgets, and utilities alongside `data/` domain models and Cloud Firestore repositories.
- **Feature Isolation:** UI screens and feature widgets are organized under `features/authentication/`, `features/driver/`, and `features/admin/`.

### Two Applications & Entry Points

| Application | Target Platform | Entry Point | Root Widget | Router |
| :--- | :--- | :--- | :--- | :--- |
| **Driver Mobile Application** | Android | `lib/main.dart` | `DriverApp` (`lib/app/driver_app.dart`) | `DriverRouter` (`lib/core/router/driver_router.dart`) |
| **Admin Web Dashboard** | Web | `lib/main_admin.dart` | `AdminApp` (`lib/app/admin_app.dart`) | `AdminRouter` (`lib/core/router/admin_router.dart`) |

Both `lib/main.dart` and `lib/main_admin.dart` initialize Firebase via `DefaultFirebaseOptions.currentPlatform` before launching `DriverApp` or `AdminApp`.

---

## Shared Firebase Backend

Both applications connect to the same Firebase project (`smart-parking-cbd24`) for authentication (`firebase_auth`) and database persistence (`cloud_firestore`) through `lib/data/`.

- **Collections (`lib/core/constants/firestore_constants.dart`):**
  - `users/{uid}` — Driver profile documents (`displayName`, `email`, timestamps)
  - `admins/{uid}` — Authorized admin role lookup documents
  - `parking_areas/{areaId}` — Parking area records with geohash coordinates, hourly rate in minor units (`EGP`), and status
  - `parking_areas/{areaId}/spaces/{spaceId}` — Individual numbered parking spaces
  - `parking_areas/{areaId}/space_locks/{spaceId}` — Transaction-guarded active time-slot locks preventing double bookings
  - `reservations/{reservationId}` — Driver booking records (`startTime`, `endTime`, `totalPriceMinorUnits`, `status`)
- **Android & Web Firebase Setup:** Configured in `firebase.json`, `android/app/google-services.json`, `android/app/build.gradle.kts` (`ndkVersion = "28.2.13676358"`), and `lib/firebase_options.dart`.
- **Firestore Security Rules & Indexes:** Defined in `firestore.rules` and `firestore.indexes.json`.

---

## Folder Structure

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
│   │   ├── app_colors.dart
│   │   ├── app_dimensions.dart
│   │   ├── app_strings.dart
│   │   ├── firestore_constants.dart
│   │   └── map_constants.dart
│   ├── router/
│   │   ├── driver_router.dart
│   │   └── admin_router.dart
│   ├── utils/
│   │   ├── booking_utils.dart
│   │   ├── geohash_utils.dart
│   │   └── location_service.dart
│   └── widgets/
│       └── status_views.dart
│
├── data/
│   ├── models/
│   │   ├── area_model.dart
│   │   ├── model_parsing.dart
│   │   ├── reservation_model.dart
│   │   ├── space_model.dart
│   │   └── user_model.dart
│   └── repositories/
│       ├── admin_area_repository.dart
│       ├── area_repository.dart
│       ├── auth_repository.dart
│       ├── reservation_repository.dart
│       └── space_repository.dart
│
└── features/
    ├── authentication/
    │   ├── screens/
    │   │   ├── admin_login_screen.dart
    │   │   ├── forgot_password_screen.dart
    │   │   ├── login_screen.dart
    │   │   └── register_screen.dart
    │   └── widgets/
    │       ├── auth_primary_button.dart
    │       └── auth_text_field.dart
    ├── admin/
    │   ├── dashboard/
    │   │   └── screens/
    │   │       └── admin_dashboard_screen.dart
    │   └── parking/
    │       ├── screens/
    │       │   └── admin_areas_screen.dart
    │       └── widgets/
    │           └── area_form_dialog.dart
    └── driver/
        ├── shell/
        │   └── widgets/
        │       ├── greeting_header.dart
        │       └── home_bottom_navigation.dart
        ├── onboarding/
        │   └── screens/
        │       └── onboarding_screen.dart
        ├── home/
        │   ├── home_map_helpers.dart
        │   ├── screens/
        │   │   └── home_screen.dart
        │   └── widgets/
        │       ├── home_map_overlays.dart
        │       ├── parking_details_card.dart
        │       ├── parking_marker.dart
        │       ├── parking_search_bar.dart
        │       └── search_suggestions_panel.dart
        ├── booking/
        │   └── widgets/
        │       ├── booking_bottom_sheet.dart
        │       ├── booking_confirmed_step.dart
        │       ├── booking_review_step.dart
        │       ├── booking_sheet_widgets.dart
        │       ├── booking_spaces_step.dart
        │       └── booking_time_step.dart
        ├── reservations/
        │   └── widgets/
        │       ├── my_bookings_view.dart
        │       └── reservation_card.dart
        └── profile/
            ├── screens/
            │   └── profile_screen.dart
            └── widgets/
                ├── edit_profile_dialog.dart
                ├── profile_about_section.dart
                ├── profile_header.dart
                ├── profile_menu_item.dart
                └── profile_menu_section.dart
```

---

## Directory Responsibilities

| Path | Responsibility |
| :--- | :--- |
| `lib/main.dart`, `lib/main_admin.dart` | Application entry points for the Driver Mobile App and Admin Web Dashboard. |
| `lib/firebase_options.dart` | FlutterFire-generated Firebase configuration options for Android and Web. |
| `lib/app/` | Root `MaterialApp` shells and auth-state listeners (`DriverApp`, `AdminApp`). |
| `lib/core/` | Shared color/dimension/string/Firestore/map constants, routers, reusable status views, and pure-Dart utilities (`BookingUtils`, `GeohashUtils`, `LocationService`). |
| `lib/data/models/` | Immutable domain models (`UserModel`, `AreaModel`, `SpaceModel`, `ReservationModel`) and shared Firestore parsing helpers. |
| `lib/data/repositories/` | Cloud Firestore and Firebase Auth repositories (`AuthRepository`, `AreaRepository`, `AdminAreaRepository`, `SpaceRepository`, `ReservationRepository`). |
| `lib/features/authentication/` | Shared sign-in, sign-up, password reset, and admin login screens and form widgets. |
| `lib/features/driver/` | Driver-facing features: `shell`, `onboarding`, `home`, `booking`, `reservations`, and `profile`. |
| `lib/features/admin/` | Admin-facing web features: `dashboard` and `parking` area management. |

---

## Implemented Features

### Driver Mobile Application
- **Onboarding & Authentication:** Welcome screen, email/password sign-in, driver registration with Firestore user profile creation, and password reset.
- **Interactive Map Discovery:** OpenStreetMap (`flutter_map`) discovery with GPS centering, geohash-bounded Firestore viewport queries, name search with nearby suggestions, and floating parking details cards.
- **Concurrency-Safe Booking Flow:** Multi-step bottom sheet for date/time/duration selection (1–10 hours), live space availability grid backed by `space_locks`, booking review with EGP pricing, and atomic Firestore transaction booking.
- **My Bookings & Profile:** View reservation history with status badges, cancel upcoming reservations before start time, edit display name, and sign out.

### Admin Web Dashboard
- **Role-Verified Access:** Dedicated admin sign-in screen backed by Firestore `admins/{uid}` verification and route guards in `AdminRouter`.
- **Dashboard & Parking Area Management:** Admin overview dashboard and full parking areas CRUD screen (list, add, edit, status toggle, and guarded delete with automatic geohash encoding).

---

## Technology Stack

Based on `pubspec.yaml`:

- **Framework & SDK:** Flutter SDK, Dart SDK (`^3.14.0`)
- **Firebase:**
  - `firebase_core: ^5.2.0`
  - `firebase_auth: ^7.1.0`
  - `cloud_firestore: ^7.2.0`
- **Maps, Location & Formatting:**
  - `flutter_map: ^8.4.0`
  - `latlong2: ^0.10.1`
  - `geolocator: ^14.1.2`
  - `intl: ^0.20.3`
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

5. **Build the Admin Web Dashboard for Firebase Hosting:**
   ```bash
   flutter build web --release -t lib/main_admin.dart
   ```
