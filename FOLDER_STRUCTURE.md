# `Field_Service_App` — Architecture & Folder Structure Guide

This document defines the feature-first, presentation-focused folder structure for **`Field_Service_App`** (Flutter / Riverpod / GoRouter / Dio). It is designed so UI, state management, and API communication are cleanly separated, reusable components are shared across all roles, and **zero secrets or authorization logic** live on the client.

---

## 1. How the Application Is Managed

### Core Architectural Flow
```text
Presentation (Screens & Widgets)
  │  Displays UI, validates forms for UX, reacts to AsyncValue<T> states
  ▼
Application (Riverpod Notifiers / Providers)
  │  Manages loading / data / error state & coordinates user actions
  ▼
Data (Repositories & DTO Models)
  │  Maps JSON <-> Dart models and calls ApiClient
  ▼
Core Network (Dio ApiClient + AuthInterceptor)
  │  Injects Bearer JWT, refreshes expired tokens on 401, maps structured API errors
  ▼
FastAPI Backend (Field_Service_API)
```

### Key Management Principles
1. **Presentation-Only Frontend:** Flutter never stores database credentials, private API keys, or authorization rules. The backend (`Field_Service_API`) is the single authority for RBAC, team isolation, and business calculations.
2. **Feature-First Organization:** Each business module (`auth`, `dashboard`, `customers`, `visits`, `leads`, etc.) is self-contained under `lib/features/<feature>/` with three clear sub-layers: `data/`, `application/`, and `presentation/`.
3. **Shared Reusable Core (`lib/core/`):** Design tokens (`AppColors`, `AppTextStyles`), reusable widgets (`FsButton`, `FsCard`, `FsTextField`, `FsAvatar`), networking (`ApiClient`), secure token storage (`SecureStorageService`), and error handling (`ApiException`) live in `lib/core/` so features never duplicate boilerplate.
4. **Role-Aware UX Without Duplication:** Shared screens (e.g., `CustomersScreen`, `ReportsScreen`) adapt their layout based on `authProvider`'s verified `UserRole`, while role-specific home views (`AdminDashboardView`, `SupervisorDashboardView`, `ExecutiveDashboardView`) live cleanly inside `features/dashboard/`.

---

## 2. Folder & File Structure

> **Legend:** `[Phase 1]` = Implemented & verified | `[Planned]` = Target Phase 2–5 modules

```text
Field_Service_App/
├── env/                                     # Public settings per device, for --dart-define-from-file (see RUN_GUIDE.md)
├── web_dev_config.yaml                      # Fixed port of `flutter run -d chrome`
├── assets/
│   ├── images/                              # [Planned] App logos & static illustrations
│   └── lang/                                # [Planned] Localization JSONs (eng.json, hin.json)
│
├── lib/
│   ├── main.dart                            # [Phase 1] Entry point, WidgetsFlutterBinding, ProviderScope
│   ├── app.dart                             # [Phase 1] MaterialApp.router, AppTheme, GoRouter wiring
│   │
│   ├── core/                                # [Reusable] Shared infrastructure, theme, and UI kit
│   │   ├── config/
│   │   │   └── app_config.dart              # [Phase 1] Non-sensitive config via --dart-define (API_BASE_URL, APP_ENV)
│   │   ├── constants/
│   │   │   └── api_endpoints.dart           # [Phase 1] Centralized REST endpoint path constants
│   │   ├── errors/
│   │   │   └── api_exception.dart           # [Phase 1] Typed API/network exception model
│   │   ├── localization/                    # [Planned] LocalizationService & translation loaders
│   │   ├── network/
│   │   │   ├── api_client.dart              # [Phase 1] Dio wrapper (GET/POST/PATCH + error mapping)
│   │   │   └── auth_interceptor.dart        # [Phase 1] Bearer token injection & 401 refresh flow
│   │   ├── providers/
│   │   │   └── core_providers.dart          # [Phase 1] Riverpod providers for SecureStorageService & ApiClient
│   │   ├── storage/
│   │   │   └── secure_storage.dart          # [Phase 1] Encrypted JWT access/refresh token storage
│   │   ├── theme/
│   │   │   ├── palettes/                    # Colour values, one file per theme version (V1 locked)
│   │   │   ├── theme_version.dart           # The versions and the APP_THEME flag
│   │   │   ├── theme_controller.dart        # Changes the theme while the app runs
│   │   │   ├── app_colors.dart              # Colour names; values come from the theme in use
│   │   │   ├── app_text_styles.dart         # [Phase 1] Reusable typography scale
│   │   │   └── app_theme.dart               # [Phase 1] Material 3 ThemeData
│   │   └── widgets/                         # [Reusable] Shared UI components (Fs* design system)
│   │       ├── fs_avatar.dart               # [Phase 1] Initials avatar widget
│   │       ├── fs_button.dart               # [Phase 1] Primary / Secondary / Danger button with loading state
│   │       ├── fs_card.dart                 # [Phase 1] Standardized card container
│   │       ├── fs_text_field.dart           # [Phase 1] Labeled form field with password toggle
│   │       ├── main_shell_layout.dart       # [Planned] Unified AppBar, role-aware Drawer & BottomNav
│   │       └── state_views.dart             # [Planned] Reusable loading, empty, and retry error widgets
│   │
│   ├── routing/
│   │   └── app_router.dart                  # [Phase 1] GoRouter configuration & auth/role redirects
│   │
│   └── features/                            # Feature-first business modules
│       ├── auth/
│       │   ├── data/
│       │   │   ├── auth_models.dart         # [Phase 1] UserRole, UserProfile, AuthSession DTOs
│       │   │   └── auth_repository.dart     # [Phase 1] Login, restoreSession, logout via ApiClient
│       │   ├── application/
│       │   │   └── auth_notifier.dart       # [Phase 1] AsyncNotifier<UserProfile?> session state
│       │   └── presentation/
│       │       └── login_screen.dart        # [Phase 1] Sign-in UI (validated form + loading state)
│       │
│       ├── dashboard/
│       │   └── presentation/
│       │       └── dashboard_screen.dart    # [Phase 1] Role-aware workspace shell (Admin/Supervisor/Exec)
│       │
│       ├── admin/                           # [Planned] Users, teams, sales config & audit logs (Admin only)
│       ├── team/                            # [Planned] Assigned team & executive performance (Supervisor)
│       ├── customers/                       # [Planned] Customer directory, add/edit, & 360 profile
│       ├── visits/                          # [Planned] Journey plan, log visit (GPS), follow-ups, route map
│       ├── leads/                           # [Planned] Lead pipeline & sample trials
│       ├── invoices_payments/               # [Planned] Invoices, PDF download, payments & aging buckets
│       ├── complaints/                      # [Planned] Complaint logging, media upload & resolution
│       ├── reports/                         # [Planned] EOD reports, market intel, expense claims, analytics
│       ├── work_reports/                    # Automatic daily report per executive: list, detail, remark
│       ├── dealers/                         # [Planned] Dealer targets & achievements
│       ├── notifications/                   # [Planned] Notification inbox & read-state sync
│       └── profile/                         # [Planned] Profile view, change password, language & logout
│
├── test/
│   ├── unit/                                # [Planned] Repository, model, & notifier unit tests
│   └── widget_test.dart                     # [Phase 1] Auth redirect & role-based dashboard widget tests
│
├── analysis_options.yaml                    # [Phase 1] Strict Flutter lint rules
└── pubspec.yaml                             # [Phase 1] Dependencies (flutter_riverpod, go_router, dio, etc.)
```

---

## 3. Folder Responsibilities & Dependency Rules

| Folder | Why It Exists | Owns | Must NOT Contain | Allowed Dependencies |
|---|---|---|---|---|
| `lib/core/config/` & `constants/` | Centralizes non-sensitive build config and API paths | `--dart-define` URLs, env names, endpoint strings | Secrets, private API keys, DB credentials | None |
| `lib/core/network/` & `storage/` | Handles HTTP transport, JWT refresh, and secure token persistence | `Dio` client, `AuthInterceptor`, `FlutterSecureStorage` | UI widgets, `BuildContext`, business rules | `dio`, `flutter_secure_storage`, `core/errors/` |
| `lib/core/theme/` & `widgets/` | Enforces visual consistency and eliminates UI duplication | Colors, text styles, `FsButton`, `FsCard`, `FsTextField`, `MainShellLayout` | API calls, Riverpod feature state | `flutter/material.dart`, `core/theme/` |
| `lib/routing/` | Centralizes navigation and UX-level route guards | `GoRouter` routes, auth redirect, role-based UX guards | Business logic or security enforcement (handled by API) | `go_router`, `features/*/presentation/`, `authProvider` |
| `features/<name>/data/` | Translates between API JSON and Dart models | `fromJson`/`toJson` DTOs, `Repository` calling `ApiClient` | UI widgets, `BuildContext`, `ScaffoldMessenger` | `core/network/`, `core/constants/` |
| `features/<name>/application/` | Holds reactive presentation state for a feature | Riverpod `Notifier` / `AsyncNotifier` managing loading/error/data | Direct `Dio` calls (must go through `data/`) | `flutter_riverpod`, `features/<name>/data/` |
| `features/<name>/presentation/` | Renders screens and collects user input | `ConsumerWidget` / `ConsumerStatefulWidget`, form UX validation | Direct HTTP calls, raw token handling, role-escalation UI | `application/`, `core/widgets/`, `core/theme/` |

---

## 4. How to Add a New Feature Module (Reusable Blueprint)

When adding a new feature (e.g., `customers`):
1. **Create 3 subfolders** under `lib/features/customers/`: `data/`, `application/`, `presentation/`.
2. **Data (`data/`):** Add `customer_models.dart` (`fromJson`/`toJson`) and `customer_repository.dart` (injecting `ApiClient` from `coreProviders`).
3. **Application (`application/`):** Add `customers_notifier.dart` using `AsyncNotifier` / `FutureProvider` to expose `AsyncValue<List<Customer>>`.
4. **Presentation (`presentation/`):** Build screens using `FsCard`, `FsButton`, `FsTextField`, and `AppColors` from `lib/core/`. Never call `ApiClient` directly from a widget.
5. **Routing (`lib/routing/app_router.dart`):** Register the new `GoRoute` with appropriate UX role checks.
6. **Tests (`test/`):** Add widget tests overriding the feature's Riverpod provider with fake data, and verify `flutter analyze` passes with zero issues.

---

## 5. Colour Themes (V1, V2, V3...)

Colour values are written only in `lib/core/theme/palettes/`. Screens use `AppColors`, `AppTextStyles`, `AppShadows` and `FsTone`, and never know which version is on.

**Choosing the theme**

| Where | How |
|---|---|
| Release | `AppThemeVersion.standard` in `theme_version.dart` |
| Your PC | `"APP_THEME": "v1"` in the `env/*.json` file you run with |
| One build | `--dart-define=APP_THEME=v2` |
| Compare while running | Profile > Theme, only when `APP_ENV` is `development` |

The backend reads the same `APP_THEME` for its PDF and Excel files (`app/reports/palette.py`).

**Rules**

1. Never edit a released version. V1 is locked by `test/design_system/theme_versions_test.dart`; lock V2 the same way when it is released.
2. To change a colour, name it in the newest `palette_v*.dart`. Everything else stays as in the version it is based on.
3. A new version needs its palette file, a name in `AppThemeVersion`, and its line in `palette`.
4. A colour that does not exist yet becomes a `required` field of `AppPalette`. In V1 give it the colour that place shows today.
5. No `if (theme == v2)` in a widget: the difference belongs in the palette. Layout, fonts and shapes are shared by all versions.
6. Gradients belong in `AppPalette` and are nullable (`usesGradients` turns them off for flat themes like V2). Screens supply both the flat surface colour (`brandSurface` / `heroSurface`) and the nullable gradient.
7. Colours are not `const`. Read them in `build`; do not keep one in a field.

**Change these together**

| Changed | Look at these too |
|---|---|
| `primary` | `primaryDark`, `textPrimary`, `shadow`, `shadowStrong` |
| `accent` | `accentBright`, `accentDark`, `accentLight` |
| `teal` | `tealLight` |
| `primary`, `primaryDark` or `teal` | `splashGlow`, `extrusionNear`, `extrusionFar` |

**Outside Flutter, to be changed by hand when another version is released:** the launch screens (`launch_background.xml` in `drawable` and `drawable-v21`, `LaunchScreen.storyboard`), `web/index.html`, `web/manifest.json`, the logo and the app icon.
