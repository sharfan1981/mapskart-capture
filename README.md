# Mapskart Capture — Tree Inventory field app

Flutter app built from the **Mapskart Capture** design canvas (9 screens):
sign in → home → photo & GPS → height/canopy/DBH → genus & species →
condition & risk → on-site QC & save, plus tree map and settings.
Works offline; every record is checked on site before the collector leaves
the tree.

## Run

Flutter SDK is in `~/development/flutter` (add `~/development/flutter/bin` to PATH).

```bash
flutter pub get
flutter run -d chrome                       # web, for a quick look
flutter run                                 # phone / simulator (needs Xcode or Android SDK)
```

### Pl@ntNet species ID

Leaf-photo identification uses the [Pl@ntNet API](https://my.plantnet.org)
(Malesia flora by default; 500 free identifications a day).

- **Builds with a server** (`SUPABASE_URL` and `SUPABASE_ANON_KEY` set) send
  photos through the `plantnet_identify` Edge Function. The key is a Supabase
  secret, not part of the app: see `supabase/README.md`. If your
  `config/secrets.json` still has `PLANTNET_API_KEY` from before, delete that
  line. (A build with `SUPABASE_URL` ignores it anyway.)
- **Builds without a server** call Pl@ntNet directly. The rest of this
  section is about those builds.

1. Copy `config/secrets.example.json` to `config/secrets.json`, leave
   `SUPABASE_URL` and `SUPABASE_ANON_KEY` empty, and add your key as
   `"PLANTNET_API_KEY": "..."` (the example no longer lists it). That file is
   git-ignored — never commit it.
2. Run or build with it:

```bash
flutter run --dart-define-from-file=config/secrets.json
flutter build apk --dart-define-from-file=config/secrets.json
```

Optional: add `"PLANTNET_PROJECT": "all"` to the file for world flora.

- **Phones** work straight away. A tree's leaf photo and its last Pl@ntNet
  check sync to the dashboard, which shows them as the phone species check.
- A tree can be deleted on the phone's Review step until it has synced.
- **Web builds** are blocked by Pl@ntNet until the site's domain (e.g.
  `localhost`, `sharfan1981.github.io`) is added under *Authorised domains* at
  my.plantnet.org. The key is readable inside any web build, so keep it
  restricted to your domains.
- **The live site** (GitHub Pages) is built with no Pl@ntNet key, because
  anything in a public web bundle is readable by visitors. Photo ID there
  reports that it isn't set up; search the offline species list instead.

Checks (the PR gate):

```bash
dart format --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter test
```

### Base maps

The tree map can draw on **OpenStreetMap** (default, no key), **Mapbox**
Streets / Satellite, **Google Maps** / Satellite, or an **offline grid**
(no signal needed). Pick one with the layers button on the map, or under
Settings → Map. Maps without a key in the build are shown but disabled.

Add keys to `config/secrets.json` (and as repo secrets for the web site):

| Key | Where to get it | Lock it down |
|---|---|---|
| `MAPBOX_ACCESS_TOKEN` | account.mapbox.com → Tokens (public `pk.` token) | URL restrictions: your site + `http://localhost:8090` |
| `GOOGLE_MAPS_API_KEY` | Google Cloud console: enable **Map Tiles API**, create a key (billing account required) | Application restriction: websites/Android/iOS; API restriction: Map Tiles API only |

Tiles need signal. OpenStreetMap's servers are run by volunteers: fine for
a field team, but heavy use should move to a paid provider
(https://operations.osmfoundation.org/policies/tiles/).

## Dashboard

The web dashboard (`dashboard/`) is for Admins and Super Admins: tree
records and map, review (approve or send back), and users and access. It
reads the live Supabase project, and Admins sign in with a second step
(authenticator app) before any screen.

Run it locally:

```bash
cd dashboard && flutter run -d chrome --dart-define-from-file=../config/secrets.json
```

Only `SUPABASE_URL` and `SUPABASE_ANON_KEY` are used; the dashboard takes
no Mapbox, Google or Pl@ntNet key. Without them it shows a "not configured"
page.

The live site is built by the same GitHub Pages workflow as the phone app
and served at `https://<user>.github.io/<repo>/dashboard/`.

Deploy order for a change that touches the phone, the server and the
dashboard: push the migration first (`supabase db push`), then redeploy
the dashboard, then release phone builds, including the GitHub Pages web
phone build.

- The species-check trigger has no backfill: checks synced before the
  migration reach `species_checks` only when their tree is pushed again.
- The dashboard deployed today has the old core, which throws on a `leaf`
  photo key and hides that record.

One-time setup (yours to do; none of it is in the repo):

1. **Supabase, Authentication > URL Configuration > Redirect URLs.** Add
   - `https://<user>.github.io/<repo>/dashboard/` (invitation emails)
   - `https://<user>.github.io/<repo>/dashboard/#/set-password` (password
     reset emails)
   - `http://localhost:<port>/` and `http://localhost:<port>/#/set-password`
     for the port you run on (or `http://localhost:*/**` for any port)

   The shorter alternative is the wildcard
   `https://<user>.github.io/<repo>/dashboard/**`, which covers both Pages
   links. A reset link must be opened in the same browser that asked for
   it. Check both links (an invitation and a reset) in the live check.
2. **Supabase, Authentication > Multi-Factor:** TOTP enabled.
3. **GitHub repo secrets** (Settings > Secrets and variables > Actions):
   `SUPABASE_URL` and `SUPABASE_ANON_KEY` (the publishable key, which is
   public by design). Never add the service role key.
4. Deploy the `admin_users` function and make your first Super Admin: see
   `supabase/README.md`.

## Layout

```
lib/
  core/          theme (Mapskart Pulse tokens), router, Result/Failure, Clock, shared widgets
  l10n/          app_en.arb — every user-facing string
  features/
    auth/        Session + AuthService (STUB) + sign-in screen
    trees/       domain (record, measurements, QC rules, species list) + repository
    capture/     the 5 capture steps, CaptureNotifier, camera/GPS/tilt/Pl@ntNet services
    home/ map/ settings/ sync/
```

- **Single write path:** every record write goes through `TreeRepository.put`
  (persist first, then the stream re-emits).
- **QC rules** live in `features/trees/domain/qc.dart`: required photos,
  GPS accuracy vs. the project setting, plausible height/canopy/DBH ranges,
  DBH-vs-height proportion (collector can confirm a re-measure), species
  confirmed, health set. Fails block a full save when "Block save until checks
  pass" is on; drafts are always allowed.
- **Height:** clinometer (tangent method, angles typed or read from the phone's
  accelerometer), laser, or manual. **DBH** = girth ÷ π.

## Stubs and limits (v1)

| Area | Today | To make it real |
|---|---|---|
| Sign-in | `StubAuthService` accepts any non-empty ID/password | Implement `AuthService` against the Mapskart API |
| Sync | `UnconfiguredSyncService` reports "no server"; records stay queued | Implement `SyncService.push` |
| Storage | JSON in `shared_preferences`; photos as files (in memory on web) | Move to Drift/SQLite for large projects |
| Species ID | Pl@ntNet API (key from `config/secrets.json`); offline list of 24 Malaysian urban trees as fallback | Extend `species_catalog.dart` or load a project list |
| Map | OSM / Mapbox / Google tiles (online) or offline grid | Download tiles for offline areas if crews work without signal |
| Tree numbers | `T-00001…` per device | Server-assigned IDs to avoid clashes between collectors |
