# ESI ERP (`hr_app`)

Flutter client for the Openbravo ERP.

The app opens on a **Dashboard** after sign-in. The dashboard has a blue hero
header, a floating quick-action card, a week calendar, an attendance card, four
pastel summary cards for the month, an announcements section and a bottom bar
with a scan button. **Pengajuan Cuti** in the quick actions opens the leave-request
page; **Profil Saya** is a pushed page on top of the dashboard, with a menu into
**Informasi pribadi** and three editable forms (Data pribadi, Kontak & alamat
pribadi, Kontak darurat). Opening Profil Saya calls `GET /api/profile/me` and
hydrates the shared profile; the login identity (`Nama lengkap`, `Email`,
`AD_User_ID`) is the fallback while it loads and if the request fails. The UI is
Indonesian, uses the bundled Inter typeface. Password reset
and change-password are not available until the middleware exposes endpoints, so
the app says so instead of simulating them. Android and iOS use the supplied
ESI ERP logo as the launcher icon, and the same branding appears on login and
the splash. The dashboard bell keeps an in-app notification history.

## Running

Configuration comes from a local `.env` file; no host is compiled into the app.
Copy the template once:

```bash
cp .env.example .env
```

```dotenv
ERP_BASE_URL=https://erp.example.com/btv

# Either a full middleware URL...
# API_BASE_URL=http://10.0.0.5:8081
# ...or its parts.
API_SCHEME=http
API_HOST=10.0.0.5
API_PORT=8081
```

Then pass it to every run and build:

```bash
flutter run --dart-define-from-file=.env
```

`.env` is gitignored and its values are embedded in the binary, so never commit
credentials. A build without `.env` starts on a **Configuration missing** screen
that names the missing keys, instead of failing later with network errors.

| Key | Purpose |
|---|---|
| `ERP_BASE_URL` | ERP instance; needed only for `ERP_AUTH_MODE=session` |
| `API_BASE_URL` | Full middleware URL; wins over the parts below |
| `API_SCHEME` / `API_HOST` / `API_PORT` | Compose the middleware URL |
| `ERP_USERNAME` / `ERP_PASSWORD` | Optional prefill + static Basic credentials |
| `ERP_AUTH_MODE` | `basic` (default), or `session` for form login + `JSESSIONID` |

Only the middleware host is mandatory: basic authentication goes to
`/api/auth/login` and later requests carry its token, so the ERP host is read
only by the form-login path. A build without it starts normally; with
`ERP_AUTH_MODE=session` it reports the missing key instead.

Endpoints are absolute and live per domain under `lib/core/network/endpoints/`,
so the host is visible at the call site:

```dart
AnnouncementEndpoints.detail(id) // {API_BASE_URL}/api/announcements/{id}
```

`ApiFacade` (`lib/core/config/api_facade.dart`) is the only code that reads the
configured host. It hides where the base URL comes from and how a path is
joined to it, so the domain modules only ask the facade for a URL.

Build an installable debug APK without a device attached:

```bash
flutter build apk --debug --dart-define-from-file=.env
# → build/app/outputs/flutter-apk/app-debug.apk
```

Release signing is not configured; `flutter build apk --release` needs a keystore
in `android/app/build.gradle.kts` first.

## iOS build

`.github/workflows/ios-build.yml` builds an **unsigned** IPA on a GitHub-hosted
macOS runner, on every push to `main` or from *Actions → Build iOS IPA → Run
workflow*. The hosts come from dispatch inputs, then repository variables, then
the committed `.env.example` (middleware host only). A run with no middleware
host fails with a message naming the missing key; `ERP_BASE_URL` is never
required, because basic authentication does not use it. When the middleware is
reached over plain HTTP, the job adds an ATS exception for that exact host to
`Info.plist` at build time, which iOS 17+ requires for IP addresses.

The artifact cannot be installed on a phone by itself: iOS needs an Apple ID
signature. With only Linux and an iPhone, sign and install it with
[iLoader](https://iloader.site) and a free Apple ID:

```bash
sudo apt install usbmuxd libimobiledevice6 libimobiledevice-utils libfuse2
sudo systemctl enable --now usbmuxd
chmod +x iloader-linux-amd64.AppImage && ./iloader-linux-amd64.AppImage
# sign in, select the device, Install IPA → app-unsigned.ipa
```

Enable *Settings → Privacy & Security → Developer Mode* on iOS 16+, then trust the
certificate under *Settings → General → VPN & Device Management*. A free signature
lasts **7 days**: re-run iLoader to renew, or install SideStore once and refresh
from the phone. A paid Apple Developer account is only needed for TestFlight.


## Architecture

Feature-first, with `presentation / domain / data` inside every feature.

```text
lib/
├── main.dart                 # runApp only
├── app/                      # composition root: router, theme, bootstrap
│   ├── bootstrap.dart        # builds the runtime before the first frame
│   ├── providers.dart        # app-wide provider accessors
│   ├── router/               # `/`, `/leave`, `/profile`, `/profile/personal/...`
│   ├── theme/
│   ├── lifecycle_gate.dart   # revalidates the session on resume
│   └── pages/splash_page.dart
├── core/                     # infrastructure, imports no feature
│   ├── config/               # env + ApiFacade
│   ├── error/                # Failure types + Dio error mapping
│   ├── l10n/                 # Indonesian copy (AppStrings)
│   ├── network/              # Dio, interceptors, envelope parsing
│   ├── storage/              # preferences, secure store, keys
│   ├── lifecycle/            # SessionReset (the single logout path)
│   ├── runtime/              # AppRuntime (built once, injected)
│   └── widgets/              # generic UI primitives
├── features/
│   ├── auth/                 # login and session restore
│   ├── dashboard/            # signed-in landing page + quick actions
│   ├── leave/                # leave list, form, detail, PDF documents
│   ├── notifications/        # in-app list and bell
│   └── profile/              # Profil saya and personal forms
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

## Navigation

Routes:

| Route | Screen |
|---|---|
| `/splash` | brief startup frame, never a destination |
| `/login` | sign-in |
| `/` | **Dashboard** (signed-in root) |
| `/leave` | Pengajuan cuti, pushed over the dashboard |
| `/leave/create` | Ajukan cuti baru form |
| `/leave/:id` | Detail pengajuan cuti |
| `/overtime` | Lembur, pushed over the dashboard |
| `/overtime/create` | Ajukan lembur baru form |
| `/overtime/:id` | Detail pengajuan lembur |
| `/attendance` | Presensi manual history, pushed over the dashboard |
| `/attendance/create` | Buat pengajuan presensi manual form |
| `/profile` | Profil Saya, pushed over the dashboard |
| `/profile/employment` | Data kepegawaian read-only page |
| `/profile/bank` | Rekening bank form |
| `/profile/personal` | Informasi pribadi hub |
| `/profile/personal/data` | Data pribadi form |
| `/profile/personal/contact` | Kontak & alamat pribadi form |
| `/profile/personal/emergency` | Kontak darurat form |
| `/downloads` | Unduhan: files saved through the app |
| `/connecting` | legacy route, redirects to `/` |
| `/settings` | legacy route, redirects to `/` |

The redirect always resolves `/splash`: a restored session goes to `/`, a
missing session goes to `/login`, and a fresh sign-in goes straight to `/`.
Login is a `POST http://192.168.242.47:8081/api/auth/login` with a JSON body
(`{"username": ..., "password": ...}`). The middleware answers with
`{"status":"SUCCESS","data":{...}}`, whose `userId`, `username` and `name` become
the session. The display name comes from the JWT `name` claim first, then
`data.name`, then the username. That identity seeds the profile, so the
dashboard, Profil saya, Data pribadi and Slip Gaji all start from the same name
as the token; editing `Nama lengkap` on Data pribadi updates them all.
Restoring a session refreshes that identity from the token, so old stored
sessions are corrected without a new login. A non-`SUCCESS` status or
`400/401/403` shows the middleware's own `message` in the red inline warning
under the fields; there is no failure popup, and the banner only clears when
**Masuk** is pressed again. If the server sends no message, the client falls
back to a short local sentence. Session restore is
bounded to 8 seconds, so a stuck platform channel opens the login screen instead
of spinning forever.

That host is reached over plain HTTP on the office LAN, so
`android/app/src/main/res/xml/network_security_config.xml` permits cleartext for
`192.168.242.47` only. Every other host, including the ERP, stays HTTPS-only.
`currentUser()` revalidates a restored session. With a middleware token it
refreshes the identity from the token; without one it reads the ERP's `ADUser`
endpoint with the Basic credentials kept in the Keystore.

All persisted material (preferences, keystore credentials, cookies, image
cache) lives in app-private storage, so an uninstall removes it. Cloud backup
and device transfer are disabled in the manifest, so a reinstall starts clean
instead of restoring an old session.

The login screen follows the ESI ERP visual design: a white page, a language
chip, the hero (shield badge, logo, and the **Satu akun. Semua terhubung.**
pill) over a blue orb with two concentric rings and accent dots, filled rounded
fields, and a blue gradient **Masuk** button. The orb, rings and dots are drawn
in Flutter: their radii, colours and stroke width are constants at the top of
`login_page.dart`, so they can be changed with a hot reload — no image to
regenerate. The form is a plain scroll page:
**Masuk** sits at the end of the content, so when the keyboard opens the page
scrolls to it. The keyboard starts closed and opens only when a field is
tapped, and tapping outside closes it. The password toggle uses the supplied
`assets/icons/` glyphs, tinted to the field colour: a plain eye while the
password is hidden and an eye-with-slash while it is visible. Its
**Ingat saya** checkbox is visual only: it is not persisted and does not change
how the session is stored. The warning stays while the fields are edited and
clears only when **Masuk** is pressed again.

### Password reset (not available)

There is no reset or OTP endpoint in the middleware yet, so **Lupa Password?**
on the login screen only shows a small inline “Fitur ini belum tersedia.” note
(no popup). It does not simulate
an OTP, collect a new password, or post security notifications. The
**Keamanan akun** profile row behaves the same way until a change-password
endpoint exists.

### Dashboard

The dashboard has:

- a blue gradient header with the initials avatar, the real display name, the
  signed-in `AD_User_ID` as **ID Karyawan**, and a notification bell with a live
  unread badge and an in-app list; the avatar opens the Profil Saya / Keluar menu;
- a floating white card with eight quick actions over the header
  (Pengajuan Cuti, Slip Gaji, Lembur, Aktivitas, Presensi Manual, Pengumuman,
  *blank*, Lainnya). The **Kalender** tile was removed for every account.
  Approver accounts (`syahono`, `sambal`, `haras`) and users
  with pending/processed approvals get **Persetujuan** in place of **Aktivitas**
  (opening the leave approval queue) and an **Aktivitas** tile in the old
  Kalender slot that opens the approval history (`/approvals/history`). Other
  accounts get an empty slot there, so the 2×4 grid stays aligned;
- a week calendar that selects the day shown in the attendance card; **Lihat
  detail** is a placeholder until the full attendance calendar exists;
- an attendance card with the selected date in full (`Selasa, 10 November 2026`)
  and Jam masuk / Jam pulang placeholders (`—`) until an attendance endpoint
  exists;
- **Ringkasan bulan ini** with four pastel cards (Saldo cuti, Hari kerja,
  Pending approval, Sisa medical). Every value is `—`: there is no summary
  endpoint yet, so the app does not invent numbers;
- the latest **Pengumuman** from `GET /api/announcements` (up to three), with
  **Lihat detail** opening the full list at `/announcements` and each card
  opening its detail page;
- a bottom bar with Beranda, Aplikasi, a scan button, Aktivitas and Profil.
  Profil opens `/profile`; the rest show "Fitur ini belum tersedia."
There is no drawer. The quick actions come from
`features/dashboard/presentation/data/dashboard_fixtures.dart`; the summary
values are neutral placeholders. A real repository can replace them without a
UI rewrite.

### Pengajuan cuti

The **Pengajuan Cuti** quick action opens `/leave`, pushed over the dashboard
without the bottom bar. The page has the blue header, a balance card, **Status**
and **Bulan tahun** dropdown filters, and one card per request with a status
pill (Disetujui, Ditolak or Menunggu). The list comes from
`GET /api/leave/my`; the balance card shows `—` because there is no balance
endpoint. The status and month filters combine. Only rows whose `adUserId`
matches the signed-in `AD_User_ID` are shown, and the list refetches when a
different account signs in, so a previous account's cached rows never leak.

The floating **+** button opens `/leave/create`, which mirrors the mock: a
`Formulir pengajuan` card with a leave-type sheet, two `DD/MM/YYYY` date pickers,
an optional delegation sheet, a reason textarea and a file picker for the
supporting document. The picker accepts PDF, PNG and JPG up to 5 MB; a larger or
unsupported file is rejected with a SnackBar. Submitting validates the required
fields and the date order, posts to `POST /api/leave`, and returns to the list,
which refetches and shows the middleware's own `message` instead of a local
“berhasil” sentence. When the server sends no message, no success text is
invented. Tapping a request opens `/leave/:id`. The detail card shows the submitted date
and title, **Informasi pengajuan** (dates, total days, delegation, reason),
**Persetujuan pengajuan** (small status badge, approver name, decision time with a
three-letter month such as `10:15 - 28 Nov 2026`) and **Lampiran**
(name, size and a download icon). The bottom **Download** button builds a PDF of
the card data with the bundled Inter font. The lampiran download saves the
original uploaded bytes or fetches the middleware file from
`GET /api/files/{fileName}`. The file name is taken from the attachment (or the
last segment of `attachmentUrls`) and always requested from the configured
middleware host, so an absolute URL for another host cannot break the download.
Names are URL-encoded, and a JSON/HTML error body is rejected instead of being
saved as a corrupt document. An attachment with no bytes, device copy or file
name shows “File lampiran tidak tersedia.”; nothing is invented. Files go to
`Download/` on Android 10+ and desktop when available; Android 9 and below, iOS,
and any failed Downloads write use the system save dialog. The macOS
entitlements include `com.apple.security.files.downloads.read-write` and
`com.apple.security.files.user-selected.read-write`, and the iOS `Info.plist`
enables file sharing so saved documents appear in the Files app.

While a server file downloads, Android shows an **Unduhan File** notification
with the file name and a progress bar (indeterminate when the server sends no
`Content-Length`). It is replaced by **Unduhan selesai** or **Unduhan gagal**
when the fetch ends. The channel is low-importance: no sound or heads-up
banner. This is visual feedback only, not a foreground service, so the app must
stay alive until the download finishes. Android 13+ asks for notification
permission once; Android 11 and older do not prompt, and MIUI may require the
user to allow notifications for the app manually. The in-app SnackBar still
reports success or failure, and a blocked notification never affects the
download itself.

Tapping **Unduhan selesai** or **Unduhan gagal** opens `/downloads`, an in-app
list of files saved through the app (newest first, de-duplicated by location,
capped at 50). It is also reachable during a cold start, before the restored
session resolves, so the tap never bounces through the login screen. Tapping a
row asks Android to open the saved `content://` URI in a viewer; when no app can
handle it, the system Downloads screen opens. The history lives in
`SharedPreferences` (`downloads.history`), not in the network layer, so it keeps
working offline. A saved file is recorded by `AttachmentDownloader` after the
write succeeds; a history failure is logged and never turns a successful
download into a failure.

### Lembur

The **Lembur** tile opens `/overtime`, which lists the signed-in employee's
requests from `GET /api/overtime/my` with **Status** and **Bulan tahun** filters.
Tapping a row opens `/overtime/:id` with the request information, approval chain,
attachments and a **Download** PDF button. The detail splits the API totals back
into **Setelah sift** / **Istirahat** and **Sebelum sift** / **Istirahat**; a
zero duration is shown as `-` instead of `00 Jam 00 Menit`. A real approver note
appears in its own **Catatan** block below the approval chain.

The **Ajukan lembur** form at `/overtime/create` matches the mock: **Tanggal
pengajuan**, then **Lembur setelah sift** / **Istirahat** and **Lembur sebelum
sift** / **Istirahat** as four `HH:MM Jam` boxes, followed by **Judul lembur**,
**Alasan lembur** and optional attachments. Tapping any box opens hour (`00–23`)
and minute (`00–59`) scroll wheels with blue selection lines; the box updates
only after **Simpan**. At least one of the two overtime durations is required,
and each **Istirahat** cannot exceed its own overtime. **Judul lembur** is
required and posted as `title`, because `POST /api/overtime` requires it.

The filled sides are posted separately: **setelah sift** sends
`afterScheduleOut` (work time plus break) and `afterScheduleOutBreak`, while
**sebelum sift** sends `beforeScheduleIn` and `beforeScheduleBreak`. A side is
omitted when its overtime is zero. The before-schedule create fields are not
listed in the middleware's `OvertimeCreateDto` even though the response exposes
them, so a submit that only fills **sebelum sift** still needs live
verification. A successful submit returns to the list with the middleware's own
`message`.

### Presensi manual

The **Presensi Manual** tile opens `/attendance`, pushed over the dashboard. The
page shows **Riwayat pengajuan** for the selected **Bulan tahun**, a summary of
the month (`N pengajuan` and `M menunggu persetujuan`), and one card per request
with the attendance date, status pill (Menunggu, Disetujui or Ditolak), the
`Masuk` and `Pulang` clocks in `HH:mm WIB`, the clock-in reason and a footer.
The approved footer shows the decision date and time; the rejected footer shows
the approver's note when it is a real note rather than the automatic
"Disetujui oleh …" text. The list comes from
`GET /api/attendance/manual/my?month=MM&year=YYYY`; approved and rejected rows
also load `GET /api/attendance/manual/{id}/approval-history`, and a failed
history call falls back to the plain status footer.

**Buat pengajuan baru** opens `/attendance/create`, which matches the mock:
**Tanggal mulai** (`DD/MM/YYYY`), **Jam masuk** and **Jam pulang** as `HH:mm WIB`
boxes, and an **Alasan masuk** / **Alasan pulang** text area with a live `0/500`
counter. Every field is required and the clock-out must be after the clock-in.
Submitting posts `POST /api/attendance/manual` with `jamMasuk`, `jamKeluar`,
`reason` and `catatanMasuk` (the clock-in reason) plus `catatanKeluar` (the
clock-out reason). A successful submit returns to the history focused on the
new request's month and shows the middleware's own `message`.

### Persetujuan cuti (approver)

The **Persetujuan** tile opens `/approvals`, which reads
`GET /api/approval/pending/leave`. Three accounts are on the local allowlist
because the backend does not return a role yet: `syahono` (level 1), `sambal`
(level 2) and `haras` (level 3 / HR). Any other account is still detected from a
non-empty queue or history.

The page has two tabs — **Menunggu (n)** and **Riwayat** — with **Pengajuan
tim**, a **Terbaru** sort label, and the **Status** / **Bulan tahun** filters.
The month filter applies to the submission date, so a November filter can show
October leave dates. Pending cards show the requester, leave type, date range,
day count, submission date and an amber **Menunggu** pill.

The detail page (`/approvals/:id`) follows the Atasan/HR mocks: submitted date,
centered leave type and requester, **Rincian pengajuan**, **Alasan cuti**,
**Lampiran pendukung (opsional)**, and a note field labelled **Catatan atasan**
or **Catatan HR** for `haras`. **Setujui** posts to
`/api/approval/{historyId}/approve`; **Tolak** posts to `.../reject` and
requires a note. The optional `ApprovalActionDto.notes` body carries the typed
note. The backend owns the chain: approving activates the next level, the final
approval sets AP, and a rejection cancels the remaining levels and sets RJ. After
a decision both lists are invalidated, the document leaves Menunggu and appears
in Riwayat via `GET /api/approval/history`. The SnackBar after a decision shows
the backend `message` (envelope first, then `data.message`); no local
“disetujui/ditolak” text is generated.

The `/approvals/history` deep link opens the same page with Riwayat selected.

### Profil Saya, personal details and account settings

The main profile page has a blue gradient header, a floating identity card
(initials, display name, the employee number from `GET /api/profile/me` as
**ID Karyawan**, falling back to the signed-in `AD_User_ID`, and an “Akun
aktif” pill), three grouped menu cards and a soft-red **Keluar akun** button.
The shared bottom bar keeps **Profil** selected on every profile screen.

| Row | Behaviour |
|---|---|
| Informasi pribadi | opens the hub at `/profile/personal` |
| Data kepegawaian | opens the read-only employment page at `/profile/employment` |
| Rekening bank | opens the payroll bank form at `/profile/bank` |
| Keamanan akun | “belum tersedia” SnackBar until a change-password endpoint exists |
| Notifikasi | opens the in-app notification sheet |
| Pusat bantuan | “belum tersedia” SnackBar |
| Tentang aplikasi | `showAboutDialog` |
| Keluar akun | existing confirmation, then the single sign-out path |

The hub opens three forms: **Data pribadi**, **Kontak & alamat pribadi** and
**Kontak darurat**. Their values are inline editable; text fields are
borderless to match the design, and date/enum rows open a date picker or an
option sheet. Every visible field is required. Names accept letters and spaces
only, while NPWP and phone fields accept digits only. The restrictions apply
while typing and again on save. Tapping **Simpan perubahan** with an empty
field marks it red, shows “Belum diisi”, and opens the custom **Gagal** dialog
with the pale-pink target illustration and a blue **Tutup** pill. A complete
form is committed to `ProfileController` and shows “Perubahan berhasil
disimpan.” for the rest of the app session.

Opening Profil Saya starts `GET http://192.168.242.47:8081/api/profile/me`. The
response is mapped to `EmployeeProfile` and hydrates the shared
`ProfileController`, so the identity card, every profile form, the dashboard
header and the generated Slip Gaji PDFs read the same values. The forms show a
spinner until the first load finishes. If it fails, the session/local values
stay on screen and the middleware `message` appears in a red banner with
**Coba lagi**; the banner does not block the form. Pull-to-refresh on Profil
Saya revalidates the session and reloads the profile. The endpoint is read-only
(`GET`), so **Simpan perubahan** still commits in memory for the rest of the
app session.

| API field | Shown as |
|---|---|
| `username` | Data pribadi → ID Pengguna |
| `idKaryawan` | Data kepegawaian → ID Karyawan |
| `namaLengkap` (or `firstname` + `lastname`) | Nama lengkap |
| `nik`, `npwp`, `tempatLahir`, `tanggalLahir` | NIK, NPWP, Tempat lahir, Tanggal lahir |
| `jenisKelamin`, `agama`, `golonganDarah` | Jenis kelamin, Agama, Golongan darah |
| `emailPerusahaan` | Email (Data pribadi) and Email Perusahaan (Kontak) |
| `nomorTelepon`, `alamatDomisili` | Nomor telepon, Alamat domisili |
| `jabatan`, `departemen`, `statusKepegawaian`, `tanggalBergabung`, `atasanLangsung` | Data kepegawaian |
| `namaBank`, `nomorRekening`, `namaPemilikRekening` | Rekening bank |

`jenisKelamin`, `agama` and `golonganDarah` accept case-insensitive labels and
the short ERP codes (`L` → Laki-laki, `P` → Perempuan, `0` → O); other values
are kept as received. The endpoint has no personal-email, KTP-address,
emergency-contact or work-location field, so those stay manual/blank and keep
any value already in the controller. `bpartnerId` is internal and not shown.

The **Rekening bank** page at `/profile/bank` follows its own mock: boxed
fields, a bank picker, a digits-only account number with a show/hide toggle, and
the account holder name prefilled from the employee name. All three fields are
required, and an incomplete save opens the same **Gagal** dialog. The bundled
`AppStrings.bankOptions` list covers the common Indonesian payroll banks; it
will be replaced by a server response plus cache later.

The **Data kepegawaian** page at `/profile/employment` is read-only. It shows
ID Karyawan, Jabatan, Departemen, Lokasi kerja, Status kepegawaian, Tanggal
bergabung and Atasan langsung. All but Lokasi kerja come from
`GET /api/profile/me`; Lokasi kerja has no API field and shows a neutral `—`.
Until the load finishes, or when it fails, ID Karyawan falls back to the
signed-in `AD_User_ID` from the login response/JWT. The light-blue HRD panel and
the outlined **Hubungi HRD** button follow. The button is a placeholder
SnackBar until a contact channel is defined.

Password reset and change-password are not available yet, so **Keamanan akun**
does not open a simulated form. It shows “Fitur ini belum tersedia.” instead.
When the middleware exposes the endpoints, the direct change-password page can
be restored behind that row.

The profile pages read through `ProfileController`. It starts from the login
identity (`Nama lengkap`, `Email`, `AD_User_ID`) and is then hydrated with
`GET /api/profile/me`; because the middleware exposes no update endpoint, form
saves are committed in memory for the app session. When an update endpoint
exists, save through the controller — the pages do not need to change.

Android back at the dashboard root or on the login screen asks "Keluar dari ESI
ERP?" before closing; from Profil Saya it simply pops back.

## Storage and session

| Data | Where | Lifetime |
|---|---|---|
| Session identity | `SharedPreferences` (`session.*`) | until sign-out |
| Credentials (Basic mode) | Android Keystore via `flutter_secure_storage` | until sign-out |
| `JSESSIONID` | `PersistCookieJar` in the app-support dir | server-defined expiry |
| Decoded images | Flutter in-memory image cache | cleared on sign-out |

Startup reads credentials from the Keystore in the background; the network layer
waits for `CredentialStore.ready` before attaching the Basic header.

There are no data caches. The dashboard keeps only neutral placeholders while
its endpoints are missing, so there is nothing to snapshot; keeping an HTTP cache
for `currentUser()` could even hide a revoked session until the cache expired.

Sign-out goes through exactly one place — `SessionReset` — which clears the
cookie jar, secure store, the `session.*` preference keys, and the in-memory
image cache.

## Logging

Logging follows the `logging` package pattern from
<https://dart.dev/learn/tutorial/logging>: one root logger, hierarchical names
(`hr.auth`, `hr.http`, `hr.bootstrap`, ...), and a single `onRecord` listener in
`lib/core/logging/app_log.dart` that formats each record once.

| Piece | File |
|---|---|
| Logger setup, levels, formatting | `lib/core/logging/app_log.dart` |
| Rotating file sink | `lib/core/logging/log_store.dart` |
| Request/response logging (redacted) | `lib/core/network/interceptors/log_interceptor.dart` |
| In-app viewer | `lib/core/logging/log_viewer.dart` |

Levels: a debug build keeps `Level.ALL`; a release build keeps `Level.WARNING`
and above. Every record is also echoed with `debugPrint`, so
`adb logcat -s flutter` still works.

### Where the file lives

The log is written **on the phone**, inside the app sandbox:

```
/data/user/0/com.example.hr_app/files/logs/hr_app_2026_11_16.log
```

`/data/data/...` resolves to the same place. It is not on the SD card, not in
`Download/`, and not visible to a file manager or another app. It is removed
when the app is uninstalled.

Files roll at 512 KB (`hr_app_2026_11_16.1.log`, ...) and the five newest are
kept.

### How to read it

Debug build — `run-as` is only allowed on debuggable packages:

```bash
adb shell run-as com.example.hr_app ls -l files/logs
adb exec-out run-as com.example.hr_app cat files/logs/hr_app_2026_11_16.log
adb exec-out run-as com.example.hr_app cat files/logs/hr_app_2026_11_16.log > ~/hr_app.log
```

Release build — `run-as` is refused, so use the app: long-press the ESI ERP logo
on the login screen. The dialog shows the log path and contents, and offers
**Salin** (clipboard), **Ekspor** (saves a `.log` through the system save
dialog) and **Hapus**.

Live console, no file involved:

```bash
adb logcat -s flutter
```

### What is never logged

The `Authorization` header (a Basic header is only base64 of
`username:password`) and every cookie header are written as `<redacted>`.
Request and response bodies are not logged. Login attempts record the username
and the outcome only — never the password.

## Startup

The first frame is the splash route and only needs the cookie directory, so
`bootstrap()` keeps the pre-frame work to the minimum:

- the cookie-directory lookup is awaited;
- the Keystore credentials read starts in the background — `AuthInterceptor`
  awaits `credentials.ready` before the first authenticated request, so no
  request can race the read and trigger a spurious sign-out;
- the local session restore is **not awaited** before `runApp`; the router keeps
  `/splash` on screen until `AuthController` resolves, then redirects to the
  dashboard or login. A signed-in user still never sees a login flash.

The splash is branded: a pale blue wash (`#F7FAFF` → white), a soft glow, two
thin rings, two accent dots and the ESI ERP wordmark. Flutter renders
`assets/branding/splash_art.png`; Android uses the same art for its launch
window and a masked orb/wordmark for the Android 12+ system splash; iOS uses the
same art over a gradient launch background. On Android 12+ the system only
allows a flat background and a centred icon, so the full rings appear as soon as
Flutter draws. The splash stays up only while the session resolves — there is no
artificial delay. There is no dark variant: the splash stays light even when
Android is in dark mode.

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

- **First launch:** with Android in dark mode, the native splash, login page and
  dashboard all stay light. The splash shows the ESI ERP mark, not the Flutter
  logo, and the status-bar icons are dark.
- **Sign-in:** correct credentials go straight to the dashboard; a wrong
  password shows the **Gagal masuk** card (red X badge and blue **Tutup**),
  then one red message and red outlines on both fields after it closes. The
  message survives typing and clears only on the next **Masuk** tap.
- **Login layout:** the keyboard stays closed on launch and opens only when a
  field is tapped. While it is open the full hero stays visible and the page
  scrolls normally to **Masuk**; tapping outside closes the keyboard.
- **Dashboard:** name and date are real; the summary values and clock times are
  neutral `—` placeholders; the avatar menu opens instantly and the calendar
  changes the attendance date; **Lihat detail** shows a placeholder SnackBar and
  the announcements section shows the latest API rows.
- **Launcher icon:** reinstall the app after building; Android and iOS should
  show the ESI ERP logo instead of the Flutter mark.
- **Quick action / bottom bar:** Pengajuan Cuti opens `/leave`, Presensi Manual
  opens `/attendance`, Pengumuman opens `/announcements`, and Profil opens
  `/profile`; back returns to the dashboard. Slip Gaji, Lembur, Aktivitas,
  Kalender, Lainnya, Aplikasi, scan and Aktivitas show "Fitur ini belum
  tersedia." The **Aktivitas** tile becomes **Persetujuan** for `syahono`,
  `sambal`, `haras`, or any account with approval data, and opens `/approvals`.
- **Pengajuan cuti:** the balance card shows `—` and the list comes from
  `GET /api/leave/my`; an empty API response shows the empty message. Only the
  signed-in account's rows appear: log out, sign in as another account, and
  reopen the page to confirm the previous list is gone. The **+** button opens
  the form; an empty submit marks the required fields, an end date before the
  start date is rejected, and a file over 5 MB is refused. A valid submit posts
  the request and returns to the list, which refetches immediately and resets
  the month to the new request so its row is visible. **Download** saves the
  card PDF and the lampiran icon saves the attachment to `Download/`; while it
  downloads, the **Unduhan File** notification shows progress and ends as
  **Unduhan selesai** or **Unduhan gagal**.
- **Lembur:** the list comes from `GET /api/overtime/my`. In the
  **Ajukan lembur baru** form, tap a `Jam` or `Menit` box to confirm the scroll
  wheel opens with `00–23` or `00–59` and updates the box after **Simpan**.
  Submit without **Judul lembur** to confirm the form blocks it; a complete
  submit sends `title` and returns to the list with the middleware message.
- **Presensi manual:** the history comes from
  `GET /api/attendance/manual/my?month=MM&year=YYYY`. Change the month and
  confirm the rows, the `N pengajuan` / `M menunggu persetujuan` summary and the
  bottom note follow it. Approved and rejected cards show the decision date or
  the rejection note; a row without history still shows the plain status
  footer. **Buat pengajuan baru** opens the form: an empty submit marks every
  field, a clock-out before the clock-in is rejected, the text areas stop at
  500 characters, and a valid submit returns to the history month with the
  middleware message.
- **Profile:** opening Profil Saya loads `GET /api/profile/me`; the identity card
  and the profile forms show the API values. Pull to refresh reloads the profile
  and keeps the current values plus the middleware message on failure. Informasi
  pribadi opens the hub; Data kepegawaian and Rekening bank open their own
  pages. All profile screens keep the bottom bar with **Profil** highlighted.
- **Data kepegawaian:** ID Karyawan, Jabatan, Departemen, Status kepegawaian,
  Tanggal bergabung and Atasan langsung come from the API; Lokasi kerja has no
  API field and stays `—` in gray. Until the load succeeds, ID Karyawan is the
  session's `AD_User_ID`. Tapping **Hubungi HRD** shows the placeholder SnackBar.
- **Keamanan akun:** tapping the row shows “Fitur ini belum tersedia.” because
  there is no change-password endpoint yet.
- **Rekening bank:** tap **Simpan rekening** with an empty form — the fields turn
  red and the **Gagal** dialog appears. Pick a bank, enter a digits-only account
  number (the eye toggles visibility), save, and confirm the SnackBar; reopening
  the page shows the saved values.
- **Personal forms:** clear any field and tap **Simpan perubahan** — the field
  turns red, says “Belum diisi”, and the **Gagal** dialog appears. Try digits or
  punctuation in a name field, and letters in NPWP or phone — the invalid
  characters are blocked. Fill it again, save, and the success SnackBar appears;
  reopening the form shows the edited values.
- **Back button:** Profil Saya → dashboard; Informasi pribadi, Data
  kepegawaian, Rekening bank and each personal form → one level up; dashboard
  root → exit dialog; login → exit dialog.
- **Password reset:** **Lupa Password?** on login only shows “Fitur ini belum
  tersedia.”; no OTP screen exists.
- **Session persistence:** sign in, force-stop, relaunch — still signed in, no
  login flash.
- **Background:** sign in, switch to another app, return — still signed in; pull
  to refresh revalidates the identity.
- **Offline resume:** enable airplane mode and return to the app — the stored
  identity stays; no forced logout.
- **Sign-out hygiene:** sign in as A, sign out, sign in as B — no A data remains,
  including the notification list.

## Known limits

- Dashboard summary values and clock times are neutral placeholders; wiring
  them requires the ERP endpoints for those modules. Announcements already come
  from the middleware.
- Approver detection uses the local three-account allowlist (`syahono`,
  `sambal`, `haras`) plus the non-empty queue/history fallback because the
  middleware exposes no role or reporting-line field. The approval chain itself
  is backend-owned; the app never advances levels locally, which means a queue
  stays empty until the backend creates the step.
- The approver detail cannot show the requester's position because neither
  `PendingLeaveApprovalDto` nor `LeaveResponseDto` carries one.
- `/api/approval/history` returns only `action`, `stepLevel`, `notes`,
  `actionAt` and the document id, so Riwayat uses the compact status rows. It
  would need `requesterName`, `title`, `startDate`, `endDate` and `submittedAt`
  to use the same cards as Menunggu.
- Pengajuan cuti is API-backed through `GET /api/leave/my`. The balance card has
  no endpoint yet, so it shows `—`; the client keeps only rows whose `adUserId`
  matches the signed-in `AD_User_ID` and drops rows without one, as a safety net
  when the middleware ignores the token scope. The same rule applies to
  `/api/overtime/my`, and both lists rebuild when the account changes. PDFs are
  generated on the device with the bundled Inter font.
- Presensi manual uses the same owner guard as leave/overtime, but keeps a row
  with no `adUserId` instead of dropping it. The list response carries no
  decision data, so the card footer for each approved/rejected row needs one
  `GET /api/attendance/manual/{id}/approval-history` call; a failed call falls
  back to the plain status footer. The form has no attachment field because the
  mock does not show one.
- Profil Saya is read from `GET /api/profile/me`, which is read-only. The forms
  still commit in memory, so edits do not survive a sign-out or app restart;
  saving them needs an update endpoint from the middleware. Personal email, KTP
  address, emergency contact and work location have no API field and stay
  manual/blank, and the response's `bpartnerId` is internal and not shown.
- Data kepegawaian is read-only. All values except Lokasi kerja come from
  `GET /api/profile/me`; **ID Karyawan** falls back to the session's
  `AD_User_ID` until the load succeeds, and **Hubungi HRD** is still a
  placeholder.
- Pusat bantuan and the avatar edit action are placeholders until their screens
  exist.
- Bank options are bundled constants; switching to a server-driven list only
  needs to replace `AppStrings.bankOptions` and the picker source.
- Password reset and change-password are unavailable: **Lupa Password?** and
  **Keamanan akun** show “Fitur ini belum tersedia.” until the ERP exposes the
  endpoints and a real delivery channel (email/SMS) exists. No OTP is simulated.
- Notifications are local: the running app posts them, so nothing arrives while
  the app is closed. Server-delivered push would need a backend plus FCM (or
  another push provider).
- The ERP does not send CORS headers, so the **web** target cannot call the API
  directly. Android/iOS/desktop are unaffected.
- `_where` filtering assumes Openbravo's JSON REST dialect. If a deployment uses
  `$filter`, change `AuthRemoteDataSource` — it is the only caller.
- `ERP_AUTH_MODE=session` is not usable yet: `AuthRemoteDataSource.formLogin`
  deliberately throws until the Dio form-post path is fixed. `basic` is the
  supported mode.
