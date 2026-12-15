<div align="center">

<img src="assets/icon/rakna_logo.png" alt="Rakna logo" width="120" />

# Rakna — Smart Parking Reservation

**Find a parking spot on the map, check live availability, and reserve it before you arrive.**

A Flutter driver app for Android + a Flutter Web admin dashboard,
sharing one Firebase backend. Built as university project **P23** at
King Salman International University (KSIU).

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.14-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)](#-try-the-demo)
[![Web](https://img.shields.io/badge/Web-4285F4?style=for-the-badge&logo=googlechrome&logoColor=white)](#-admin-dashboard)
[![Version](https://img.shields.io/badge/version-1.0.0-blue?style=for-the-badge)](https://github.com/3aidi/Rakna-App/releases)
[![Status](https://img.shields.io/badge/status-demo-orange?style=for-the-badge)](#-try-the-demo)

[📱 Download the demo APK](https://github.com/3aidi/Rakna-App/releases/download/v1.0.0/app-release.apk) ·
[✨ Features](#-features) ·
[📸 Screenshots](#-screenshots) ·
[🚀 Getting started](#-getting-started) ·
[🏗️ Architecture](#️-architecture) ·
[🗺️ Roadmap](#️-roadmap)

</div>

---

## 📱 Try the demo

> **Rakna is a working demo / university project — not a production service.**
> Parking areas, prices, and bookings are sample data. Payment is
> "pay at the parking" (EGP); no real money moves in the app.

1. Download **[app-release.apk](https://github.com/3aidi/Rakna-App/releases/download/v1.0.0/app-release.apk)** (v1.0.0) from GitHub Releases.
2. Open it on an Android phone and allow installs from your browser/files app if asked.
3. Create an account, verify your email, and book a spot. 🅿️

<!-- TODO (Mahmoud): confirm the live admin URL and replace this placeholder.
     The admin dashboard auto-deploys to Firebase Hosting on every push to
     `main`, but no public URL is recorded in the repo. -->
**Admin dashboard:** _live URL to be added_ (deployed to Firebase Hosting via CI on every push to `main`).

---

## ✨ Features

Two separate applications, one codebase, one shared backend — the admin
interface is never embedded inside the driver app.

### 🚗 Driver app (Android)

| | Feature | Details |
| :--- | :--- | :--- |
| 🗺️ | **Map-first discovery** | Interactive map (flutter_map + MapTiler tiles) centred on your GPS location, with parking-area pins and a floating details card |
| 🔎 | **Search** | Find parking areas by name with live suggestions |
| 🅿️ | **Live availability** | Per-space availability grid for your chosen date, start time, and duration (1–10 hours) |
| 🔒 | **No double-booking** | Reservations are written in a Firestore transaction guarded by per-space time-slot locks (`space_locks`), so two drivers can never book the same space at the same time |
| 💵 | **Transparent pricing** | Hourly rate in EGP, total shown before you confirm — pay at the parking |
| 📋 | **My Bookings** | Upcoming / past tabs, live status pills (Confirmed → **Active** while running → Completed), cancel before start time |
| 🔐 | **Accounts** | Email/password sign-up with email verification (required before booking), password reset, profile editing |

### 🛠️ Admin dashboard (Web)

| | Feature | Details |
| :--- | :--- | :--- |
| 🛡️ | **Role-verified access** | Dedicated admin sign-in; access is checked against `admins/{uid}` in Firestore and enforced by security rules, not just UI |
| 📊 | **Overview dashboard** | Today's bookings, revenue chart, recent bookings, occupancy at a glance |
| 🅿️ | **Parking management** | Full CRUD for parking areas and spaces — name, map coordinates, hourly EGP rate, active/inactive status |
| 📋 | **Reservations** | Searchable reservations table with status filters (Upcoming / Active / Completed / Cancelled) |
| ✉️ | **Auth email pages** | Admin forgot-password page and email-link action page (reset password / verify email) |
| 🚀 | **Auto-deploy** | Every push to `main` builds and deploys the dashboard to Firebase Hosting via GitHub Actions |

---

## 📸 Screenshots

<!-- TODO (Mahmoud): add real screenshots at these paths, then this table renders.
     Suggested: driver home map, booking sheet, my bookings, admin dashboard.
     Keep phone shots ~1080×2400 PNG; admin shot ~1600×1000 PNG. -->

| Driver — Home map | Driver — Booking | Driver — My Bookings |
| :---: | :---: | :---: |
| ![Home map](docs/screenshots/driver-home.png) | ![Booking flow](docs/screenshots/driver-booking.png) | ![My Bookings](docs/screenshots/driver-my-bookings.png) |

| Admin — Dashboard | Admin — Reservations |
| :---: | :---: |
| ![Admin dashboard](docs/screenshots/admin-dashboard.png) | ![Admin reservations](docs/screenshots/admin-reservations.png) |

---

## 🧰 Tech stack

| Layer | Technology |
| :--- | :--- |
| Framework | [Flutter](https://flutter.dev) (Dart SDK `^3.14.0`), Material 3 via `material_ui` |
| Platforms | Android (driver) · Web (admin) |
| Auth | Firebase Authentication (email/password + email verification) |
| Database | Cloud Firestore, with security rules (`firestore.rules`) and composite indexes |
| Hosting / CI | Firebase Hosting + GitHub Actions (admin web deploys on push to `main`) |
| Maps | `flutter_map` + MapTiler raster tiles, `latlong2`, `geolocator` |
| UI | `google_fonts` (Inter), `lucide_icons_flutter`, `fl_chart`, `toastification`, `flutter_snake_navigationbar` |
| Formatting | `intl` (dates, EGP currency) |

---

## 🏗️ Architecture

Strict app separation with a shared core and data layer: independent entry
points, root widgets, and routers per app; shared constants, theme, models,
and Firestore repositories.

```mermaid
flowchart LR
    subgraph Driver["🚗 Driver app — Android"]
        D1["lib/main.dart<br/>DriverApp + DriverRouter"]
    end
    subgraph Admin["🛠️ Admin dashboard — Web"]
        A1["lib/main_admin.dart<br/>AdminApp + AdminRouter"]
    end
    subgraph Shared["Shared core + data layer"]
        S1["core/ — theme, constants,<br/>routers, utils, widgets"]
        S2["data/ — models +<br/>Firestore repositories"]
    end
    subgraph Firebase["☁️ Firebase (smart-parking-cbd24)"]
        F1["Firebase Auth"]
        F2["Cloud Firestore<br/>users · admins · parking_areas<br/>spaces · space_locks · reservations"]
        F3["Firebase Hosting<br/>(admin web)"]
    end
    M["🗺️ MapTiler tiles"]

    D1 --> S1 & S2
    A1 --> S1 & S2
    S2 --> F1 & F2
    D1 --> M
    A1 --> M
    A1 -. deployed to .-> F3
```

**Booking integrity:** creating a reservation runs a Firestore transaction
that re-reads the area, space, and its `space_locks` document, prunes expired
slots, checks for time overlap, prices from the live hourly rate, and writes
the reservation + lock atomically. Firestore rules additionally enforce
ownership, exact fields, 1–10 whole hours, EGP pricing, and admin-only writes.

### Project structure

```text
lib/
├── main.dart                  # Driver app entry point (Android)
├── main_admin.dart            # Admin dashboard entry point (Web)
├── firebase_options.dart      # FlutterFire-generated config
├── app/                       # Root shells: DriverApp, AdminApp
├── core/
│   ├── constants/             # Colors, dimensions, strings, Firestore, map
│   ├── router/                # DriverRouter, AdminRouter
│   ├── theme/                 # Material 3 theme (single source of truth)
│   ├── utils/                 # Booking, geohash, location helpers
│   └── widgets/               # Shared widgets (buttons, status views…)
├── data/
│   ├── models/                # User, Area, Space, Reservation
│   └── repositories/          # Auth, areas, spaces, reservations (Firestore)
└── features/
    ├── authentication/        # Sign-in, register, verify email, reset
    ├── driver/                # Onboarding, home map, booking, my bookings, profile
    └── admin/                 # Dashboard, parking areas, reservations
```

---

## 🚀 Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`flutter doctor` clean)
- Android SDK + emulator or a physical Android device (driver app)
- Chrome (admin web dashboard)

### Run it

```bash
git clone https://github.com/3aidi/Rakna-App.git
cd Rakna-App
flutter pub get

# Driver app (Android)
flutter run -t lib/main.dart

# Admin dashboard (Web)
flutter run -d chrome -t lib/main_admin.dart
```

### Build

```bash
# Demo APK (driver)
flutter build apk --release -t lib/main.dart
# → build/app/outputs/flutter-apk/app-release.apk

# Admin web (what CI deploys to Firebase Hosting)
flutter build web --release -t lib/main_admin.dart
```

### Configuration notes

- **Firebase:** the repo is wired to the project's own Firebase project
  (`smart-parking-cbd24`) via `lib/firebase_options.dart`,
  `android/app/google-services.json`, and `firebase.json`. To run against
  your own backend, create a Firebase project, enable Email/Password auth and
  Cloud Firestore, run `flutterfire configure`, deploy `firestore.rules` +
  `firestore.indexes.json`, and add your uid as a document in `admins/`.
- **Map tiles:** MapTiler raster tiles; the key lives in one constant
  (`MapConstants.maptilerKey`) and can be overridden at build time:
  `--dart-define=MAPTILER_KEY=your_key`.

---

## 🗺️ Roadmap

- [ ] Real screenshots + demo GIF in this README
- [ ] Server-side email-verification enforcement in Firestore rules
- [ ] Push notifications for booking reminders
- [ ] Online payment (currently pay-at-parking)
- [ ] iOS build
- [ ] Arabic localization

---

## 🤝 Contributing

Issues and pull requests are welcome. For anything beyond a small fix, please
open an issue first so we can agree on the approach. Keep the driver/admin
separation intact: shared code goes in `core/` or `data/`, app-specific code
stays under its feature folder.

---

## 👤 Author

**Mahmoud** ([@3aidi](https://github.com/3aidi)) — student at King Salman
International University (KSIU). Rakna is university project **P23 – Smart
Parking Reservation**.

---

## 📄 License

<!-- TODO (Mahmoud): no LICENSE file exists in the repo yet. Pick one
     (MIT is the usual choice for a student project) and add the file,
     then replace this note. -->
No license has been chosen yet — all rights reserved by the author for now.

<div align="center">

**Rakna** · ركنة — *park it, book it, done.* 🅿️

</div>
