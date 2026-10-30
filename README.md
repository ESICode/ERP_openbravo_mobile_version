# ESI ERP (`hr_app`)

Flutter client for the Openbravo ERP at `erp.edifly-dev.com/btv`.

The app opens on a **Dashboard** after sign-in. The dashboard shows the
authenticated user, today's date, attendance shortcuts, summary cards, quick
actions, a dummy announcement and recent activity. **Profil Saya** and
**Pengaturan** are pushed pages on top of it. The UI is Indonesian, and a
locally simulated password-reset flow is available from login and Profil Saya.
The dashboard bell keeps an in-app notification history for that flow, and the
same events are posted as Android notifications.

## Running

```bash
flutter run
```

Credentials are passed at build time (they are embedded in the binary, so never
commit them):

```bash
flutter run \
  --dart-define=ERP_USERNAME=you \
  --dart-define=ERP_PASSWORD=secret
```

| Flag | Default | Purpose |
|---|---|---|
| `ERP_BASE_URL` | `https://erp.edifly-dev.com/btv` | ERP instance |
| `ERP_USERNAME` / `ERP_PASSWORD` | empty | Prefill + static Basic credentials |
| `ERP_AUTH_MODE` | `basic` | `basic` = Authorization header per request; `session` is reserved for form login + `JSESSIONID` |

Build an installable debug APK without a device attached:

```bash
flutter build apk --debug \
  --dart-define=ERP_USERNAME=you \
  --dart-define=ERP_PASSWORD=secret
# → build/app/outputs/flutter-apk/app-debug.apk
```

Release signing is not configured; `flutter build apk --release` needs a keystore
in `android/app/build.gradle.kts` first.

## Architecture

Feature-first, with `presentation / domain / data` inside every feature.

```text
lib/
├── main.dart                 # runApp only
├── app/                      # composition root: router, theme, bootstrap
│   ├── bootstrap.dart        # builds the runtime before the first frame
│   ├── providers.dart        # app-wide provider accessors
│   ├── router/               # `/`, `/profile`, `/settings`
│   ├── theme/
│   ├── lifecycle_gate.dart   # revalidates the session on resume
│   └── pages/splash_page.dart
├── core/                     # infrastructure, imports no feature
│   ├── config/               # env
│   ├── error/                # Failure types + Dio error mapping
│   ├── l10n/                 # Indonesian copy (AppStrings)
│   ├── network/              # Dio, interceptors, envelope parsing
│   ├── storage/              # preferences, secure store, keys
│   ├── lifecycle/            # SessionReset (the single logout path)
│   ├── runtime/              # AppRuntime (built once, injected)
│   └── widgets/              # generic UI primitives
├── features/
│   ├── auth/                 # login, reset flow, session restore, profile
│   ├── dashboard/            # signed-in landing page + demo fixtures
│   └── settings/             # appearance + about
└── shared/                   # intentionally absent
```

**Boundary rules**

1. `domain/` is pure Dart — no Flutter, no Dio, no storage.
2. `data/` implements `domain/` contracts and owns all serialization.
3. `presentation/` talks to `domain/` only, plus `core/widgets/`.
4. Authentication is the one global concern other features may read through
   `currentSessionProvider`; the dashboard also reuses the auth account menu and
   logout confirmation so there is exactly one sign-out path.
5. `core/` never imports `features/`.

Dependencies point inward; the only outward hop is `bootstrap.dart`, which is
allowed to know everything because that is its job.

## State management

Riverpod 3, **without code generation**. Providers live next to the layer they
serve:

- repositories and data sources → providers in each feature's `*_providers.dart`
- screen state → `AsyncNotifier` under `presentation/state/`

```bash
# no build_runner, no .g.dart files
flutter run
```

## Language

The UI is Indonesian:

- all screen copy lives in `lib/core/l10n/app_strings.dart` (plain const strings,
  no ARB/code generation);
- `flutter_localizations` supplies Indonesian Material/Widgets/Cupertino
  localizations for built-in UI such as back tooltips and dialogs;
- dates are formatted with the Indonesian month names (`29 Oktober 2026`).

If the app ever needs more than one language, `AppStrings` can move behind
`gen_l10n` without changing the screens' structure.

## Navigation and appearance

Routes:

| Route | Screen |
|---|---|
| `/splash` | brief startup frame, never a destination |
| `/login` | sign-in |
| `/` | **Dashboard** (signed-in root) |
| `/profile` | Profil Saya, pushed over the dashboard |
| `/settings` | Pengaturan, pushed over the dashboard |
| `/forgot-password` | Lupa Kata Sandi, pushed from login or Profil Saya |
| `/forgot-password/otp` | Verifikasi OTP; guarded by an active reset request |
| `/forgot-password/reset` | Atur Ulang Kata Sandi; guarded by a verified OTP |
| `/connecting` | legacy route, redirects to `/` |

The redirect always resolves `/splash`: a restored session goes to `/`, a
missing session goes to `/login`, and a fresh sign-in goes straight to `/`.
Login succeeds only when the authenticated `ADUser` request returns a 2xx
response with a valid user row; `401/403` stay on the red login error. Session
restore is bounded to 8 seconds, so a stuck platform channel opens the login
screen instead of spinning forever.

### Simulated password reset

`Lupa kata sandi?` on the login screen and **Atur Ulang Kata Sandi** under
**Keamanan** on Profil Saya open the same three-step flow:

1. enter a username or email (validated locally);
2. verify a 6-digit OTP;
3. set a new password.

The OTP is typed Dart data in
`features/auth/presentation/data/password_reset_fixtures.dart`. The current code
is shown in an in-app simulation card and as a SnackBar when it is sent or
resent. Codes are valid for **5 minutes**, resend is allowed after **30 seconds**
and rotates to the next fixture code, and **5** wrong attempts require a resend.

This flow never contacts the ERP. The new password is validated and discarded;
the real ERP password and the saved credentials are unchanged. A success dialog
then returns login-origin users to `/login` and profile-origin users to the
dashboard.

Sending an OTP, resending one, and completing the reset also add entries to the
in-app notification list. The dashboard bell shows the unread count; opening the
bell marks everything read. In-app entries are held in memory and cleared on
sign-out, so one account's reset details never appear for the next user. Entries
read “OTP kamu adalah …” and “Kamu berhasil mengganti kata sandi.”

The same three events are posted to the Android notification shade through
`flutter_local_notifications`:

- channel `hr_security` / **Keamanan Akun**, high importance, so it shows as a
  heads-up notification.
- **Kode OTP dikirim** — `OTP kamu adalah 246810. Kode ini berlaku selama 5 menit.`
- **Kode OTP baru dikirim** — `OTP baru kamu adalah 135790. Kode ini berlaku
  selama 5 menit.`
- **Kata sandi berhasil diubah** — `Kamu berhasil mengganti kata sandi.`

These are **local** notifications: the app posts them itself, so no Firebase
account, `google-services.json`, or FCM sender is involved. They are Android-only;
on web and desktop the in-app bell and SnackBars still work. The Android 13+
runtime permission is requested the first time a notification is posted; if it is
denied, the flow continues silently and only the in-app feedback remains. On MIUI,
notifications and floating notifications must be enabled for **ESI ERP** in the
phone settings.

The dashboard has:

- a drawer (Profil Saya, Pengaturan, Keluar) and an avatar account menu with the
  same destinations;
- a notification bell with a live unread badge and an in-app list;
- a welcome banner with the real display name, today's date and placeholder
  attendance times;
- four summary cards, eight quick actions, an announcement and recent activity.
  Only **Profil** navigates; the rest show "Fitur ini belum tersedia."

Dashboard content comes from `features/dashboard/presentation/data/dashboard_fixtures.dart`
(typed Dart constants). There is no dashboard API yet, so only the user name and
date are live; the numbers, times and cards are demo values. Keeping them in one
fixture file means a real repository can replace them without a UI rewrite.

Appearance (Sistem / Terang / Gelap) is stored under `pref.themeMode`, read
during bootstrap and injected as `AppRuntime.initialThemeMode`, so the very first
frame after a restart already uses the chosen theme. A fresh install defaults to
Sistem. Theme survives sign-out on purpose.

Android back at the dashboard root or on the login screen asks "Keluar dari HR
Portal?" before closing; from Profil Saya or Pengaturan it simply pops back.

## Storage and session

| Data | Where | Lifetime |
|---|---|---|
| Session identity | `SharedPreferences` (`session.*`) | until sign-out |
| Credentials (Basic mode) | Android Keystore via `flutter_secure_storage` | until sign-out |
| `JSESSIONID` | `PersistCookieJar` in the app-support dir | server-defined expiry |
| Theme / prefs | `SharedPreferences` (`pref.*`) | forever |
| Decoded images | Flutter in-memory image cache | cleared on sign-out |

Startup reads credentials from the Keystore in the background; the network layer
waits for `CredentialStore.ready` before attaching the Basic header.

There are no data caches. The dashboard uses local fixtures, so there is nothing
to snapshot; keeping an HTTP cache for `currentUser()` could even hide a revoked
session until the cache expired.

Sign-out goes through exactly one place — `SessionReset` — which clears the
cookie jar, secure store, the `session.*` preference keys, and the in-memory
image cache. Theme survives on purpose.

## Startup

The first frame is the splash route and only needs the stored theme, so
`bootstrap()` keeps the pre-frame work to the minimum:

- the theme read and the cookie-directory lookup start **in parallel**;
- the Keystore credentials read starts in the background — `AuthInterceptor`
  awaits `credentials.ready` before the first authenticated request, so no
  request can race the read and trigger a spurious sign-out;
- the local session restore is **not awaited** before `runApp`; the router keeps
  `/splash` on screen until `AuthController` resolves, then redirects to the
  dashboard or login. A signed-in user still never sees a login flash.

The native splash uses the same colour as `ColorScheme.surface`, including the
dark variant and the Android 12+ system splash, so the hand-off to Flutter's
first frame is invisible.

Measure startup on a **profile or release** build — debug uses JIT and the
numbers are meaningless:

```bash
flutter build apk --profile --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-profile.apk
for i in 1 2 3 4 5; do
  adb shell am force-stop com.example.hr_app
  sleep 1
  adb shell am start -W -n com.example.hr_app/.MainActivity | grep -E "TotalTime|WaitTime"
done
flutter run --profile --trace-startup -d <device-id>   # writes build/start_up_info.json
```

## Background behaviour

Switching apps or moving the window does **not** sign the user out; nothing in
the app closes the session on pause. On resume, `LifecycleGate` revalidates the
session:

- a network failure keeps the stored identity (offline is not a logout);
- only an explicit `401/403` clears the session and returns to login.

Android may still kill a backgrounded process when memory is tight. That cannot
be prevented, so state is restorable instead:

- `MaterialApp.router(restorationScopeId:)` + `GoRouter(restorationScopeId:)`
  persist the navigation stack.
- Durable state is written when it changes, never on pause — `detached` is not
  guaranteed to run.
- The next launch restores the session from disk and lands directly on the
  dashboard, without a login flash.

No foreground service or persistent notification is used.

## Verify

```bash
flutter pub get   # flutter_localizations + flutter_local_notifications
flutter analyze   # clean
flutter test      # unit + widget
```

Manual checks worth running on a device:

- **First launch:** theme follows the phone; pick Gelap, force-stop, relaunch —
  no light flash.
- **Sign-in:** correct credentials go straight to the dashboard; a wrong
  password shows one red message and red outlines on both fields, which clear as
  soon as you type; signing in again retries.
- **Dashboard:** name and date are real; the other values are fixtures; the
  avatar menu and drawer open instantly.
- **Quick action:** Profil opens `/profile`; back returns to the dashboard.
- **Back button:** Profil/Pengaturan → dashboard; dashboard root → exit dialog;
  login → exit dialog.
- **Password reset:** open it from login and from Profil Saya; try a wrong OTP,
  an expired OTP, resend, and the success dialog. Confirm the demo code in the
  simulation card matches the fixture.
- **Notifications:** after sending/resending an OTP and after a successful
  reset, check the Android shade for the matching notification, then the bell
  badge; opening the in-app list shows the entries and clears the badge.
- **Session persistence:** sign in, force-stop, relaunch — still signed in, no
  login flash.
- **Background:** sign in, switch to another app, return — still signed in; pull
  to refresh revalidates the identity.
- **Offline resume:** enable airplane mode and return to the app — the stored
  identity stays; no forced logout.
- **Sign-out hygiene:** sign in as A, sign out, sign in as B — no A data remains,
  including the notification list.

## Known limits

- Dashboard numbers, clock times, announcements and activity are demo values;
  wiring them requires the ERP endpoints for those modules.
- Password reset is a local simulation: no OTP is delivered outside the app, and
  the ERP password is not changed. Wiring it up needs the ERP reset endpoints and
  a real delivery channel (email/SMS).
- Notifications are local: the running app posts them, so nothing arrives while
  the app is closed. Server-delivered push would need a backend plus FCM (or
  another push provider). The OTP is also shown in the notification body for this
  demo, which a real build must not do.
- The ERP does not send CORS headers, so the **web** target cannot call the API
  directly. Android/iOS/desktop are unaffected.
- `_where` filtering assumes Openbravo's JSON REST dialect. If a deployment uses
  `$filter`, change `AuthRemoteDataSource` — it is the only caller.
- `ERP_AUTH_MODE=session` is not usable yet: `AuthRemoteDataSource.formLogin`
  deliberately throws until the Dio form-post path is fixed. `basic` is the
  supported mode.
