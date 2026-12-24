# Snapmap

Snapmap is an Android app for finding photogenic places near you, seeing the
photos other people took there, and sharing your own. It is the Software
Engineering course project of the team **"Prof. Lo'ai's Fans"**, built with
**Flutter** and **Supabase**.

| | |
|---|---|
| Platform | Android 8.0+ with Google Play services |
| App | Flutter 3.50 (Dart 3.14), Material Design 3 |
| Backend | Supabase: PostgreSQL + PostGIS, Auth, Storage, Row Level Security |
| Map | Google Maps SDK for Android (`google_maps_flutter`) |

## Features

- **Explore** – a Google map with the places around you (10 km by default,
  or 1 / 5 / 25 km), coloured by category, with a circle for the search
  radius. A list in a draggable sheet shows the same places, 20 at a time,
  sorted by nearest, newest or most photos. Filter by category chips and
  search by name.
- **Place page** – category, description, who added it, and its photos in a
  grid with a full-screen viewer (swipe and pinch to zoom).
- **Accounts** – sign up with a display name, sign in, sign out, and reset a
  forgotten password by email. The session is kept in encrypted storage.
- **Add a place** – from your current location or a pin you place on the
  map, with a warning when a place with a similar name is within 50 m.
- **Share photos** – up to 10 photos per post from the camera or gallery.
  Photos are resized to at most 2048 px and saved without EXIF data, so the
  exact GPS position where a photo was taken is never uploaded.
- **Report** a place or a photo (once per item).
- **Profile** – your photos, edit your name and bio, sign out, and delete
  your account (places you added stay on the map without your name).
- **Welcome screen** on the first launch that explains why the app needs
  your location ("while using the app" only). Guests can explore without an
  account; Add and Profile ask them to sign in.

## Project structure

```
lib/
  main.dart            start-up: Supabase, providers (dependency injection)
  app.dart             theme, session, first screen
  config/env.dart      Supabase URL and key, read from env.json
  models/              plain data classes (NearbyPoi, PoiDetails, GeoPoint…)
  data/                repositories: an interface + a Supabase implementation
  services/            location (GPS), photo picker, secure session storage
  controllers/         screen state (ChangeNotifier): Explore, Session
  screens/             one file per screen (auth/ for sign-in screens)
  widgets/             reusable widgets (map, list tile, report sheet…)
  utils/               formatting, validation, map zoom maths
supabase/
  migrations/          the database as SQL files, run in order
  seed/demo_data.sql   10 demo places in Jordan
test/                  unit and widget tests (fakes in test/support/)
docs/                  user guide and project documentation
```

The app uses a layered design: **screens → controllers → repositories /
services → Supabase**. Screens never call Supabase directly; they use
interfaces such as `PoiRepository`, so the tests can replace Supabase, the
GPS and the camera with fakes.

## Run it on your phone

1. Install Flutter 3.50 or newer and Android Studio (for the Android SDK),
   and turn on USB debugging on an Android phone.
2. Get the packages:
   ```
   flutter pub get
   ```
3. Copy `env.example.json` to `env.json` and put in the Supabase project URL
   and the **publishable** key (never the secret key). `env.json` is ignored
   by Git.
4. Add the Google Maps key to `android/local.properties` (also ignored by Git):
   ```
   MAPS_API_KEY=your-key
   ```
   The key is restricted to the package `com.snapmap.snapmap` and to each
   developer's debug SHA-1. Get yours with:
   ```
   keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
   ```
5. Run:
   ```
   flutter run --dart-define-from-file=env.json
   ```
   In VS Code, F5 does the same (see `.vscode/launch.json`).

## Database setup

Run the files in `supabase/migrations` in order in the Supabase SQL editor:

| File | What it creates |
|---|---|
| `0001_initial_schema.sql` | tables, PostGIS indexes, Row Level Security, `nearby_pois`, `similar_pois`, `create_poi`, the `photos` bucket and its policies, the categories |
| `0002_delete_account.sql` | `delete_my_account()` for the Delete account feature |
| `0003_poi_details.sql` | `poi_details()` for the place page |

`supabase/seed/demo_data.sql` adds demo places. Auth settings: email
confirmation is off for the demo (Supabase's built-in email service sends
only a few emails per hour), and `com.snapmap.snapmap://login-callback/` is
an allowed redirect URL so the password reset email opens the app.

## Tests

```
flutter analyze
flutter test
flutter test --coverage
```

40 automated tests (unit and widget) pass. They cover the Explore screen and
its controller, sign-in, sign-up, password reset, profile, adding a place,
the duplicate warning, uploading photos, reporting, search and the welcome
screen. The SQL migrations were also tested on PostgreSQL 16 + PostGIS with
a Supabase-like setup (Row Level Security, storage folder rules, account
deletion). See `docs/PROJECT_DOCUMENTATION.md` (section 7) for the results.

## Build an APK for the demo

```
flutter build apk --release --dart-define-from-file=env.json
```

The APK is at `build/app/outputs/flutter-apk/app-release.apk`. It is signed
with the debug key, which is enough for installing on the team's phones.

## Team

| Member | Role |
|---|---|
| Hamza Motasem Ahmed Abu Saa' | Project Manager + Developer |
| Husam Ibrahim Yousef Alkhatib | Mobile Lead (Flutter) |
| Abdallah Khaled Abdel Karim Khwaileh | Backend Lead (Supabase) |
| Saed Mohammad Abedalfattah Al Wriekat | Frontend & UI/UX Lead |
| Hamzeh Abdulsalam Lutfi Al Foudeh | QA, Testing & Integration Lead |

Roles show who coordinates each area; all five members design, build,
test and review together.

## Documentation

- [User guide](docs/USER_GUIDE.md)
- [Project documentation](docs/PROJECT_DOCUMENTATION.md): problem, scope and
  timeline, requirements and architecture, organization, approach and UML,
  software engineering processes, QA and test results, lessons learnt.
