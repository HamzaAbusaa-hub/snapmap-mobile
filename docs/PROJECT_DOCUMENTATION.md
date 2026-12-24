# Snapmap – project documentation

Team **"Prof. Lo'ai's Fans"** · Software Engineering course project · Android
app built with Flutter and Supabase.

This document follows the eight items the course asks for. The SRS (v4.0) and
the SPMP (IEEE 1058) are the reference documents; this file explains what we
built, how, and what we learnt.

## Contents

1. [Problem identification](#1-problem-identification)
2. [Scope and timeline](#2-scope-and-timeline)
3. [Requirements and architecture](#3-requirements-and-architecture)
4. [Organizational structure](#4-organizational-structure)
5. [Planned and implemented approach](#5-planned-and-implemented-approach)
6. [Software engineering processes](#6-software-engineering-processes)
7. [QA plan, system testing and results](#7-qa-plan-system-testing-and-results)
8. [Recommendations and lessons learnt](#8-recommendations-and-lessons-learnt)

---

## 1. Problem identification

People who enjoy photography, travellers and students often do not know
where the good photo spots are in their own city, or in a city they visit.
The information is scattered: social media posts rarely say exactly where a
photo was taken, map apps list shops and services rather than views, and
there is no simple way to see what a place looks like before going there.

**Snapmap** solves this with a map of points of interest (POIs) that the
community creates. Anyone can open the app and see the places around them,
with photos other people took there. Registered users add new places and
share their photos, and anyone signed in can report bad content.

The SRS states the purpose in two parts: bring the joy of photography to
everyone, whatever their skill or age, and help people find new and
exciting spots in their hometown or abroad.

## 2. Scope and timeline

### 2.1 In scope (first release)

| Area | What the app does |
|---|---|
| Explore | Map and list of POIs around the user (1, 5, 10 or 25 km), category filters, sort, search by name, pages of 20 |
| POI details | Category, description, creator, photos, full-screen viewer |
| Accounts | Sign up, sign in, sign out, password reset by email, profile, delete account |
| Create POI | From the GPS position or a pin on the map, with a duplicate warning (50 m) |
| Photos | Up to 10 per post from the camera or gallery, resized and without EXIF |
| Moderation | Report a POI or a photo, once per user and item |
| Privacy | Location only "while using the app", explained on a welcome screen; encrypted session |

### 2.2 Out of scope

- iOS and web versions (Flutter makes an iOS build possible later).
- Publishing on Google Play: the team agreed to demo with APK builds.
- Likes and following other users (removed in SRS v2.0).
- A moderator dashboard: reports are stored in the database and reviewed in
  the Supabase dashboard.
- Full offline mode: the app keeps what it already loaded and offers Retry.

### 2.3 Timeline

The SPMP planned **one planning week and five sprints from 8 Nov 2026 to
14 Jan 2027**, with Sprint 3 (13–24 Dec) at reduced load because of the
second exam period (12–26 Dec) and no development during the finals.

| Milestone | Planned (SPMP) | What happened |
|---|---|---|
| SRS v4.0 (Android + Flutter) and SPMP | Planning week | Done in November 2026 |
| Development environment, repository, app shell | Sprint 1 | 23 Dec 2026 |
| Prototype 1 (map + list of POIs) | about 24 Dec 2026 | 24 Dec 2026 |
| All features | 7 Jan 2027 | 24 Dec 2026 |
| Presentation upload | set by the instructor | due 30 Dec 2026, 11:59 PM |
| Demo readiness | by 14 Jan 2027 | before the presentation |

The instructor set the presentation upload for 30 December, earlier than the
SPMP's demo date. The SPMP's re-planning rule for an earlier presentation
applied: we moved all development into one intensive build, merged feature
by feature through pull requests (see section 6), and kept the remaining
days for testing on phones, the demo video and the presentation.

## 3. Requirements and architecture

### 3.1 Stakeholders

| Stakeholder | Interest |
|---|---|
| Guest users | Find places and see photos without an account |
| Registered users | Add places, share photos, manage their profile, report content |
| The team (5 students) | Deliver a working, documented app on time, with no budget |
| The instructor | Evaluates the SRS, SPMP, the app, the documentation and the presentation |
| Supabase, Google Maps Platform | Service providers: backend and map (free tiers) |
| People shown or affected by content | Protected by reporting and by removing photo location data |

### 3.2 Functional requirements and where they are implemented

| SRS requirement | Implemented in | Tested by |
|---|---|---|
| Location permission on first launch, explained (2.1.2, 3.2.1.1) | `screens/onboarding_screen.dart` | `test/onboarding_test.dart` |
| Map with POIs around the user, 10 km by default (3.2.1) | `widgets/poi_map.dart`, `controllers/explore_controller.dart`, SQL `nearby_pois` | `explore_screen_test`, `explore_controller_test` |
| Default city when location is denied (3.2.1.1) | `ExploreController.defaultCenter` (Amman) | `explore_screen_test` |
| Radius 1/5/10/25 km, sort, pages of 20 (3.2.1.3) | `explore_screen.dart` sheet header, `loadMore()` | `explore_screen_test`, `explore_controller_test` |
| Category filters and search by name (3.2.3) | `_CategoryBar`, search field, `p_search` | `explore_screen_test`, `places_test` |
| POI details with photos (3.2.1.2) | `poi_details_screen.dart`, `photo_viewer_screen.dart`, SQL `poi_details`, view `poi_photos` | `places_test` |
| Sign up / sign in / reset password (3.2.2) | `screens/auth/*`, `data/auth_repository.dart` | `auth_test` |
| Display name at sign-up (3.2.2) | `sign_up_screen.dart`, trigger `handle_new_user` | `auth_test` |
| Profile with own posts (3.2.2) | `profile_screen.dart` (`_MyPosts`) | `auth_test` |
| Delete account, POIs stay without creator (3.2.2) | `ProfileRepository.deleteAccount`, SQL `delete_my_account` | `auth_test`, SQL test |
| Create POI from GPS or a pin, duplicate warning (3.2.4) | `add_screen.dart`, `pick_location_screen.dart`, SQL `create_poi`, `similar_pois` | `places_test`, SQL test |
| Upload up to 10 photos, camera or gallery (3.2.5) | `upload_post_screen.dart`, `services/photo_picker.dart`, `data/post_repository.dart` | `places_test` |
| Report a POI or photo once (3.2.6) | `widgets/report_sheet.dart`, `data/report_repository.dart` | `places_test`, SQL test |

### 3.3 Non-functional requirements

| Requirement | How it is met |
|---|---|
| Security: Row Level Security on every table (3.5.2) | Policies in `0001_initial_schema.sql`: public read; users change only their own rows; photos only in their own posts |
| Security: encrypted session (3.5.2) | `services/secure_session_storage.dart` (Android Keystore) |
| Privacy: photo GPS data removed (3.5.2) | `DevicePhotoPicker` re-encodes JPEGs without EXIF |
| Privacy: location only while in use (3.5.2) | Only foreground location permissions in `AndroidManifest.xml` |
| Security: restricted Maps key (3.5.2) | Key limited to `com.snapmap.snapmap` + SHA-1 and to the Maps SDK for Android |
| Secrets not in the code | `env.json` and `android/local.properties` are ignored by Git; only the publishable key is used |
| Performance: fast distance queries | PostGIS GiST index on `pois.location`, results in pages of 20 |
| Performance and data: small photos | Max 2048 px, JPEG quality 85, thumbnails decoded at reduced size |
| Usability (3.1.1) | Material 3, 48 dp touch targets, loading, empty and error states with Retry |
| Reliability | Errors show a message and keep the data already loaded; a slow old search never replaces a newer one |
| Maintainability | Layered design, interfaces and fakes, 40 automated tests, SQL migrations in the repository |
| Portability | One Flutter code base; platform settings kept in configuration files |

### 3.4 Architecture

**Deployment.** There are no servers for the team to run: the app talks to
Supabase Cloud over HTTPS and to Google Maps through the Maps SDK.

```mermaid
flowchart LR
  subgraph phone["Android phone"]
    app["Snapmap app (Flutter)"]
    dev["GPS, camera, gallery"]
    ks[("Android Keystore: encrypted session")]
  end
  subgraph supa["Supabase Cloud"]
    auth["Auth (JWT sessions)"]
    rest["REST API (PostgREST)"]
    pg[("PostgreSQL + PostGIS, RLS")]
    st[("Storage: photos bucket")]
  end
  maps["Google Maps Platform"]
  app -- "HTTPS + JWT" --> rest --> pg
  app -- "HTTPS" --> auth
  app -- "HTTPS" --> st
  app -- "Maps SDK for Android" --> maps
  app --- dev
  app --- ks
```

**Layers inside the app.** Screens show data and react to taps.
Controllers hold the state of a screen. Repositories and services are
interfaces; the Supabase, GPS and camera implementations are chosen in
`main.dart`, and the tests give fakes instead.

```mermaid
flowchart TB
  ui["Screens and widgets<br/>explore, place page, add place, upload, auth, profile"]
  ctrl["Controllers (ChangeNotifier)<br/>ExploreController, SessionController, AppEvents"]
  repo["Repositories and services (interfaces)<br/>PoiRepository, PostRepository, AuthRepository,<br/>ProfileRepository, ReportRepository, LocationService, PhotoPicker"]
  impl["Implementations<br/>Supabase, geolocator, image_picker + flutter_image_compress"]
  fakes["Test fakes (test/support/fakes.dart)"]
  ui --> ctrl --> repo
  ui --> repo
  repo --> impl
  repo -.-> fakes
```

**Database.** Six tables, a view and four functions. Every table has Row
Level Security.

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : "has"
  PROFILES |o--o{ POIS : "creates"
  CATEGORIES ||--o{ POIS : "groups"
  POIS ||--o{ POSTS : "has"
  PROFILES ||--o{ POSTS : "writes"
  POSTS ||--|{ POST_PHOTOS : "contains"
  PROFILES ||--o{ REPORTS : "files"
  POIS |o--o{ REPORTS : "is reported in"
  POST_PHOTOS |o--o{ REPORTS : "is reported in"
  PROFILES {
    uuid id PK
    text display_name
    text bio
    text avatar_path
  }
  CATEGORIES {
    smallint id PK
    text name
    smallint marker_hue
  }
  POIS {
    uuid id PK
    text name
    text description
    smallint category_id FK
    geography location
    uuid created_by FK
  }
  POSTS {
    uuid id PK
    uuid poi_id FK
    uuid user_id FK
    text caption
  }
  POST_PHOTOS {
    uuid id PK
    uuid post_id FK
    text storage_path
    smallint sort_order
  }
  REPORTS {
    uuid id PK
    uuid reporter_id FK
    uuid poi_id FK
    uuid photo_id FK
    text reason
  }
```

| Database function | Used for |
|---|---|
| `nearby_pois(lat, lng, radius, categories, search, sort, limit, offset)` | Explore map and list (PostGIS `ST_DWithin`, distance sort) |
| `similar_pois(name, lat, lng, within 50 m)` | Duplicate warning (trigram similarity) |
| `create_poi(name, category, lat, lng, description)` | Add a place for the signed-in user |
| `poi_details(id)` | Place page, with the creator's name |
| `delete_my_account()` | Delete account (only the caller's own) |
| trigger `handle_new_user` | Creates the profile with the display name from sign-up |

### 3.5 Object-to-activity associations

Which objects take part in each user activity:

| Activity (use case) | Screen | Controller / service | Repository → database objects |
|---|---|---|---|
| Browse places nearby | `ExploreScreen`, `PoiMap` | `ExploreController`, `LocationService` | `PoiRepository.fetchNearby` → `nearby_pois`, `pois`, `categories` |
| Search and filter | `ExploreScreen` (search, chips, menus) | `ExploreController` | `CategoryRepository` → `categories`; `nearby_pois(p_search, p_category_ids)` |
| View a place | `PoiDetailsScreen`, `PhotoViewerScreen` | — | `PoiRepository.fetchDetails` → `poi_details`; `PostRepository.fetchPoiPhotos` → `poi_photos` |
| Sign up / sign in / reset | `SignUpScreen`, `SignInScreen`, `ForgotPasswordScreen`, `NewPasswordScreen` | `SessionController`, `SecureSessionStorage` | `AuthRepository` → Supabase Auth, `auth.users`, trigger → `profiles` |
| Manage profile | `ProfileScreen` | `SessionController` | `ProfileRepository` → `profiles`; `PostRepository.fetchPostsBy` → `posts`, `post_photos` |
| Create a place | `AddScreen`, `PickLocationScreen` | `LocationService`, `AppEvents` | `PoiRepository.findSimilar` → `similar_pois`; `createPoi` → `create_poi`, `pois` |
| Upload photos | `UploadPostScreen` | `PhotoPicker`, `AppEvents` | `PostRepository.createPost` → `posts`, Storage `photos/{user}/{post}/`, `post_photos` |
| Report content | `report_sheet.dart` | `SessionController` | `ReportRepository` → `reports` |
| Delete account | `ProfileScreen` | `SessionController` | `ProfileRepository.deleteAccount` → Storage, `delete_my_account`, cascades |

## 4. Organizational structure

| Member | Role | Main responsibilities |
|---|---|---|
| Hamza Motasem Ahmed Abu Saa' | Project Manager + Developer | Planning and tracking, coordination, repository and pull requests, development |
| Husam Ibrahim Yousef Alkhatib | Mobile Lead (Flutter) | App structure, Flutter screens, map, phone features |
| Abdallah Khaled Abdel Karim Khwaileh | Backend Lead (Supabase) | Database schema, security rules, storage, SQL functions |
| Saed Mohammad Abedalfattah Al Wriekat | Frontend & UI/UX Lead | Screen design, Material 3 look, usability |
| Hamzeh Abdulsalam Lutfi Al Foudeh | QA, Testing & Integration Lead | Test plan, automated and device tests, integration of features |

Roles show who coordinates an area; all five members design, build, test and
review together. The SPMP gives each work package one lead (accountable in
the RACI matrix) and one or more contributors.

**Communication:** the SPMP uses the course's two weekly meetings for
reviews and feedback; code is reviewed through GitHub pull requests.
**Decisions** (for example: Android with Flutter, no Google Play, Google
Maps kept) were agreed by the team and recorded in the SRS and SPMP.

**Planned versus actual account owners.** The SPMP planned GitHub for
Hamzeh, Google Cloud / Maps for Husam, Supabase for Abdallah and Figma for
Saed. Because development was moved into a short period, the project
manager created the GitHub repository, the Supabase project and the Google
Maps key so the work could start at once; the others can be added as
collaborators.

**Main outputs per area** (each lead coordinated the work in their area):

| Area (lead) | Main outputs |
|---|---|
| Project management (Hamza) | SPMP, schedule and risk register; GitHub repository and pull requests |
| Mobile (Husam) | The Flutter app, the Google map, the release APK |
| Backend (Abdallah) | 3 SQL migrations, Row Level Security on every table, 5 SQL functions |
| Frontend and UI/UX (Saed) | Material 3 screens, the welcome screen, empty and error states |
| QA, testing and integration (Hamzeh) | QA plan, 40 automated tests, 15 database test cases, the phone checklist |

**Conflicts and how we resolved them.** The main conflicts were between the
plan and our constraints:

| Conflict | Resolution |
|---|---|
| Exam period vs. development time | Sprint 3 at reduced load; when the presentation came early, the SPMP's re-planning rule |
| No budget vs. Google Maps billing | Kept on the risk register as R5, with a fallback; map loads on Android are free |
| Planned account owners vs. starting fast | The project manager created the accounts; the others can join as collaborators |
| SRS v4.0 vs. the revised SPMP | The gaps (Google Play, a public privacy page) are listed to fix in the SRS |

## 5. Planned and implemented approach

### 5.1 Life cycle

**Planned (SPMP):** an iterative and incremental life cycle in the style of
Scrum: one planning week, then five sprints. Each sprint ends with a working
increment that is shown at a class meeting, and feedback goes into the next
sprint. The requirements (SRS) were fixed first, because the course grades
them, and kept up to date with a version history (v1.0 to v4.0).

**Implemented:** still incremental, with smaller increments. Each increment
was one feature branch that ended with tests passing, a push to GitHub and a
pull request merged into `main`:

| # | Increment (branch) | Result |
|---|---|---|
| 1 | `feature/app-structure` | Flutter project, bottom navigation, first tests |
| 2 | `feature/supabase-setup` | Database schema, security rules, demo data, categories in the app |
| 3 | `feature/nearby-pois` | GPS location, nearby list with filters, sort and paging |
| 4 | `feature/google-map` | Google map with coloured markers and the radius circle |
| 5 | `feature/auth` | Sign up, sign in, password reset, profile, delete account |
| 6 | `feature/places-photos` | Add places, place page, photo upload, reports, search |
| 7 | `feature/onboarding-docs` | Welcome screen, README, user guide, this document |

**Why it changed:** the second exam period (12–26 Dec) and a presentation
date earlier than the SPMP's demo date. Small increments let us show a
working app after every step and keep `main` always working.

### 5.2 UML at the different stages

**Requirements stage – use cases** (SRS 2.2):

```mermaid
flowchart LR
  guest(["Guest user"])
  member(["Registered user"])
  subgraph snapmap["Snapmap"]
    u1(("Browse the map"))
    u2(("Search and filter POIs"))
    u3(("View POI details and photos"))
    u4(("Sign up / sign in"))
    u5(("Create a POI"))
    u6(("Upload photos"))
    u7(("Manage profile"))
    u8(("Report a photo or POI"))
    u9(("Delete account"))
  end
  guest --- u1
  guest --- u2
  guest --- u3
  guest --- u4
  member --- u1
  member --- u5
  member --- u6
  member --- u7
  member --- u8
  member --- u9
```

**Design stage – main classes:**

```mermaid
classDiagram
  class ExploreController {
    +GeoPoint center
    +List~NearbyPoi~ pois
    +int radiusKm
    +PoiSort sort
    +String search
    +start()
    +refresh()
    +loadMore()
    +toggleCategory(id)
    +setRadiusKm(km)
    +setSearch(text)
    +selectPoi(poi)
    +useMyLocation()
  }
  class SessionController {
    +SignedInUser user
    +Profile profile
    +bool needsNewPassword
    +start()
    +reloadProfile()
  }
  class PoiRepository {
    <<interface>>
    +fetchNearby(query)
    +findSimilar(name, location)
    +createPoi(name, categoryId, location, description)
    +fetchDetails(poiId)
  }
  class PostRepository {
    <<interface>>
    +photoUrl(path)
    +fetchPoiPhotos(poiId)
    +fetchPostsBy(userId)
    +createPost(userId, poiId, photos, caption)
  }
  class AuthRepository {
    <<interface>>
    +signIn(email, password)
    +signUp(email, password, displayName)
    +signOut()
    +sendPasswordReset(email)
    +updatePassword(password)
  }
  class LocationService {
    <<interface>>
    +currentLocation(askPermission)
    +openSettingsFor(problem)
  }
  class NearbyPoi {
    +String id
    +String name
    +String categoryName
    +GeoPoint location
    +double distanceMeters
    +int photoCount
  }
  ExploreController --> PoiRepository
  ExploreController --> LocationService
  ExploreController "1" o-- "*" NearbyPoi
  SessionController --> AuthRepository
  SupabasePoiRepository ..|> PoiRepository
  SupabasePostRepository ..|> PostRepository
  SupabaseAuthRepository ..|> AuthRepository
  GeolocatorLocationService ..|> LocationService
```

**Design stage – uploading photos (sequence):**

```mermaid
sequenceDiagram
  actor U as Registered user
  participant S as UploadPostScreen
  participant P as PhotoPicker
  participant R as PostRepository
  participant DB as Supabase database
  participant ST as Supabase Storage
  U->>S: Tap Gallery and choose photos
  S->>P: pickFromGallery(max)
  P-->>S: JPEGs (max 2048 px, no EXIF)
  U->>S: Tap Share
  S->>R: createPost(user, poi, photos, caption)
  R->>DB: insert into posts (RLS: user_id = auth.uid())
  DB-->>R: post id
  loop each photo
    R->>ST: upload photos/{user}/{post}/{n}.jpg
  end
  R->>DB: insert into post_photos
  R-->>S: done
  S-->>U: "Your 2 photos were shared."
```

**Design stage – adding a place (activity):**

```mermaid
flowchart TD
  a([Open the Add tab]) --> b{Signed in?}
  b -- No --> c[Sign in or create an account] --> a
  b -- Yes --> d[Enter name, category, description]
  d --> e{Where is the place?}
  e -- My location --> f[Read the GPS position]
  e -- Pick on map --> g[Move the map under the pin]
  f --> h[Tap Add place]
  g --> h
  h --> i{Similar name within 50 m?}
  i -- Yes --> j{User choice}
  j -- Show it --> k[Open the existing place]
  j -- Cancel --> d
  j -- Add mine --> l[create_poi]
  i -- No --> l
  l --> m[Open the new place's page] --> n([Explore refreshes])
```

**Design stage – location states on Explore:**

```mermaid
stateDiagram-v2
  [*] --> Checking
  Checking --> NearMe: permission given and GPS on
  Checking --> Amman: denied, blocked, GPS off or no fix
  Amman --> Asking: tap Allow
  Asking --> NearMe: allowed
  Asking --> Amman: denied
  Amman --> PhoneSettings: tap Settings or Turn on
  PhoneSettings --> Checking: back in the app
```

The deployment diagram and the database (ER) diagram are in section 3.4.

## 6. Software engineering processes

| Process | How we did it |
|---|---|
| Requirements engineering | SRS in the IEEE 830 style, with a version history (v1.0 web app → v4.0 Android app with Flutter). Each feature in section 3.2 above traces back to an SRS section. |
| Project management | SPMP in the IEEE 1058 style: WBS (342 person-hours), RACI matrix, schedule of one planning week and five sprints, risk register with 14 risks (for example R5: Google Maps billing, with a fallback). |
| Version control | Git and a private GitHub repository. `main` always works. Every feature is built on its own branch (`feature/...`) and merged through a pull request. |
| Commit rules | Conventional Commits: `feat:`, `fix:`, `test:`, `refactor:`, `chore:`, `feat(db):`, with a short body that explains why. |
| Code review | Pull requests on GitHub before merging into `main`. |
| Coding standards | `flutter_lints` rules, `dart format`, and `flutter analyze` with no issues before every commit. |
| Configuration management | Settings are kept out of the code: `env.json` (Supabase URL and publishable key) and `android/local.properties` (Maps key) are ignored by Git, with an example file in the repository. |
| Database change management | The database is code: SQL migrations in `supabase/migrations`, numbered and run in order. Each one was tested on a local PostgreSQL + PostGIS before running it on Supabase. |
| Testing | Fakes for Supabase, the GPS and the camera so the screens can be tested on a laptop; tests written with each feature; SQL behaviour tests; tests on a real phone. Details in section 7. |
| Security | Row Level Security on every table; only the publishable key in the app; secret keys and the database password never in the code; Maps key restricted to the app; photo EXIF removed; encrypted session. |
| Release | Debug builds on the team's phones during development; `flutter build apk --release` for the demo APK. |
| Documentation | README (setup), user guide, this document, comments in the code, and the SRS and SPMP. |

**Branching model** (each branch is `feature/<name>` on GitHub):

```mermaid
gitGraph
  commit id: "create Flutter project"
  branch app-structure
  commit id: "bottom navigation"
  commit id: "navigation tests"
  checkout main
  merge app-structure
  branch supabase-setup
  commit id: "schema, RLS, demo data"
  commit id: "connect to Supabase"
  commit id: "categories as chips"
  checkout main
  merge supabase-setup
  branch nearby-pois
  commit id: "nearby POIs"
  commit id: "GPS location"
  commit id: "draggable list"
  checkout main
  merge nearby-pois
  branch google-map
  commit id: "Maps key setup"
  commit id: "Google map"
  checkout main
  merge google-map
```

The later branches (`feature/auth`, `feature/places-photos`,
`feature/onboarding-docs`) follow the same pattern.

## 7. QA plan, system testing and results

### 7.1 QA plan

| Level | What is checked | Tool | Pass rule |
|---|---|---|---|
| Static analysis | Code style, possible bugs | `flutter analyze` (flutter_lints) | No issues |
| Unit tests | Formatting, map zoom maths, JSON parsing, controller logic (paging, filters, slow answers, location states) | `flutter test` | All pass |
| Widget tests | Each screen with fake data: Explore, sign-in, sign-up, reset, profile, add place, duplicate warning, place page, upload, report, search, welcome screen | `flutter test` | All pass |
| Database tests | Security rules and SQL functions on PostgreSQL 16 + PostGIS with a Supabase-like setup | `psql` scripts | Expected result or expected error for every case |
| Live checks | The real Supabase project answers as expected | REST calls with the publishable key | Expected rows |
| System tests | The whole app on a real phone | TECNO Phantom X (Android) | Checklist in 7.4 |
| Acceptance | Each SRS requirement works as written | Checklist (section 3.2) | Accepted at the demo |

**Entry and exit rules:** a feature is merged only when analysis shows no
issues and all tests pass. The SPMP's target was 60% unit-test coverage.

### 7.2 Automated test results

`flutter test`: **40 tests, all passing.** `flutter analyze`: **no issues.**

| Test file | Tests | Covers |
|---|---|---|
| `explore_controller_test.dart` | 5 | Phone position, pages of 20, selected place, slow old answers ignored, back from settings |
| `explore_screen_test.dart` | 10 | List, Amman fallback, Allow, blocked permission, category filter, radius, errors and Retry, show on map, bigger radius |
| `auth_test.dart` | 8 | Sign in, wrong password, sign up checks, sign out, delete account, reset link, guests on Add |
| `places_test.dart` | 7 | Add a place, duplicate warning, open a place, upload photos, report once, guests, search |
| `onboarding_test.dart` | 2 | Allow location, Not now |
| `widget_test.dart` | 2 | Tabs, guest prompt on Profile |
| `map_math_test.dart` | 3 | Zoom for a radius, bigger radius zooms out, limits |
| `format_test.dart` | 2 | Distances and photo counts |
| `nearby_poi_test.dart` | 1 | Reading a `nearby_pois` row |

**Coverage:** `flutter test --coverage` reports **66.7% of the lines** in the
files the tests load (1118 of 1677), above the 60% target. Screens and
controllers are covered best (Explore 89%, its controller 91%, sign-in 85%,
upload 87%, place page 87%). The Supabase implementations of the
repositories, the GPS and camera services and the Google map widget need
the real services or a phone, so they are checked by the database tests,
the live checks and the system tests instead.

### 7.3 Database and live results

Database behaviour tests (local PostgreSQL 16 + PostGIS):

| Case | Expected | Result |
|---|---|---|
| New user signs up | Profile created with the display name | ✅ |
| `create_poi` by a signed-in user | POI saved with `created_by` = the user | ✅ |
| `similar_pois` for a similar name 3 m away | Finds the existing place | ✅ |
| `similar_pois` for a different name | Finds nothing | ✅ |
| User B edits or deletes user A's POI | Not allowed (0 rows) | ✅ |
| Insert a POI with someone else's id | Row Level Security error | ✅ |
| Add a photo to another user's post | Row Level Security error | ✅ |
| Guest calls `nearby_pois` with filters, search, sort, radius | Correct places | ✅ |
| Guest calls `create_poi` | Permission denied | ✅ |
| Same user reports the same item twice | Unique violation | ✅ |
| Report with two targets | Check violation | ✅ |
| Upload outside your own storage folder | Refused | ✅ |
| User deletes their account | Profile, posts and photo rows gone; their POIs stay with no creator; other users untouched | ✅ |
| Guest or signed-out caller runs `delete_my_account` | Refused | ✅ |
| `poi_details` for a place | Name, category, position, photo count, creator | ✅ |

Live checks on the Supabase project: 5 categories; 10 demo places;
`nearby_pois` around downtown Amman returns 7 places within 10 km, nearest
first (Rainbow Street, 227 m); `poi_details` returns the place with its
category and position; `delete_my_account` is refused for guests.

### 7.4 System tests on a phone

Phone: TECNO Phantom X, Android, USB debugging.

| # | Test | Expected | Result |
|---|---|---|---|
| S1 | Open the app | Categories load from Supabase | ✅ |
| S2 | Explore with location allowed | Google map with coloured markers, radius circle, "7 places" within 25 km | ✅ |
| S3 | Tap a place in the list | Its page opens | ✅ Abdali Boulevard: category, distance, description, photos section |
| S4 | Create an account | Signed in, name shown on Profile | ✅ "Snapmap Demo": name and email on Profile |
| S5 | Add a place with My location / Pick on map | The place's page opens and the place is on the map | Not run yet |
| S6 | Similar name within 50 m | The warning appears | ✅ "JUST Campus" 21 m away: "Is it already on the map?" |
| S7 | Upload 2 photos | Photos appear on the place page and in My photos | ✅ in part: 1 photo to JUST Campus, shown on the place page and in My photos |
| S8 | Report a place twice | Thanks, then "You already reported this." | ✅ in part: a photo reported twice, thanks then "You already reported this." |
| S9 | Search by name | Only matching places | ✅ "Rainbow" → 1 place, Rainbow Street |
| S10 | Turn off the internet, then Retry | Error message, then the list loads | Not run yet |
| S11 | Forgot password (project owner's email) | Email link opens the app and asks for a new password | Not run yet |
| S12 | Delete a test account | Signed out; its photos are gone; its places stay | ✅ "Your account was deleted.", signed out, its photo gone (it had added no places) |

The tests marked ✅ were run on 24 Dec 2026. S4, S6, S7, S8 and S12 were run with a
test account (Snapmap Demo) while recording the demo video, and the account was
deleted at the end. S5, S10 and S11 have not been run yet.

### 7.5 Defects found and fixed

| Defect | Found by | Fix |
|---|---|---|
| Categories showed in reverse order | Looking at the phone | The Dart Supabase client sorts descending by default; we now ask for ascending order |
| A release APK would have no internet access | Review of the Android manifest | Added the INTERNET permission (debug builds add it on their own) |
| Empty and error messages were below the visible part of the list | Widget test on a phone-sized screen | Shorter messages, with the button under the text |
| A spinner kept running behind the duplicate warning | Widget test | The button stops loading while the question is shown |
| A second report message waited behind the first one | Widget test | The old message is closed before the new one is shown |
| The demo data did not load the first time | Live check (0 places) | Ran the seed again in the SQL editor and checked again |

## 8. Recommendations and lessons learnt

### 8.1 Lessons learnt

**Technical**

- **Let the database protect the data.** With Row Level Security, the rules
  ("users change only their own rows") live in PostgreSQL, so a bug in the
  app cannot break them. Small SQL functions (`nearby_pois`, `create_poi`,
  `delete_my_account`) keep the app simple and fast.
- **PostGIS makes "near me" easy:** `ST_DWithin` with a GiST index finds the
  places within a radius and sorts them by distance in one query.
- **Keep secrets out of the repository from day one:** `env.json`,
  `local.properties`, only the publishable key in the app, and a Maps key
  restricted to our app. A password sent in a chat must be changed.
- **Read the defaults.** The Dart Supabase client sorts descending unless
  told otherwise; debug builds add the INTERNET permission but release
  builds do not; Supabase's built-in email service sends only a few emails
  per hour, and only to project members.
- **Design for testing.** Interfaces with fakes let 40 tests run on a
  laptop in seconds, without the internet, a GPS or a camera.
- **Free cloud services still have conditions:** Google Maps needs a billing
  account even though map loads on Android are free; the Android emulator
  needs a hypervisor driver, so a real phone was quicker to set up.

**Process**

- **Small increments with pull requests** kept `main` working and gave us a
  demo after every step.
- **Start coding earlier.** Most of the plan was right, but the exam period
  and an earlier presentation squeezed development into a short time. The
  SPMP's re-planning rule helped, but more time for device testing would
  have been better.
- **Keep documents in step with decisions.** Some SRS v4.0 items (Google
  Play, a public privacy page) no longer match the SPMP; the SRS should be
  updated when a decision changes.

**Challenges and how we handled them**

- **An earlier deadline:** the presentation was due on 30 Dec, before the
  SPMP's demo date and during exams, so we built in small, tested increments.
- **Google Maps billing:** a billing account is needed even though map loads
  on Android are free (risk R5); the key is restricted to our app.
- **No emulator:** the Android emulator needs a hypervisor driver, so every
  build ran on a real phone over USB debugging.
- **Email limits:** Supabase's built-in email sends only a few emails per
  hour, and only to project members, so email confirmation is off for the demo.
- **Secrets:** keys live in Git-ignored files, and only the publishable key
  ships in the app.

### 8.2 Recommendations for the next version

1. Set up a custom email sender (SMTP) in Supabase, so sign-up confirmation
   and password reset emails reach every user.
2. Move account deletion to a Supabase Edge Function, as the SRS proposed,
   and add a web page for deletion requests.
3. Add a moderator screen for the reports, and hide content automatically
   after several reports.
4. Make thumbnails on the server, cache photos and map data on the phone,
   and group nearby markers into clusters at low zoom.
5. Run the tests automatically on every pull request (GitHub Actions) and
   add end-to-end tests on a real device.
6. Publish on Google Play (privacy policy, Data safety form, release
   signing key) and build the iOS version from the same Flutter code.
7. Update the SRS where it no longer matches the SPMP and the app.
