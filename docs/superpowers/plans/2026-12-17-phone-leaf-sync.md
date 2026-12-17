# Phone Leaf Sync and Unsynced-Tree Delete Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The phone syncs its leaf photo and last Pl@ntNet check (shown on
the dashboard as a phone species check), re-uploads retaken photos, and
lets a collector delete a tree the server has never received.

**Architecture:** `PhotoKind.leaf` and a `TreeRecord.plantNetCheck` value
in `mapskart_core`; the existing photo sync carries the leaf photo
unchanged; the check rides inside the `record` jsonb that `sync_push`
already stores, and a new trigger on `trees` copies it into
`species_checks`. Delete is a phone-only action on the Review step, gated
by a new "accepted" mark in the sync ledger.

**Tech Stack:** Flutter/Dart 3, Riverpod 3, go_router, Supabase
(Postgres migration, Dart SQL tests in `supabase/test`).

**Spec:** `docs/superpowers/specs/2026-12-17-phone-leaf-sync-design.md`

## Global Constraints

- Flutter is at `~/development/flutter/bin` (prefix `PATH`). Phone app
  tests: `flutter test` at the repo root; core: `cd packages/mapskart_core
  && flutter test`; `flutter analyze` and `dart format --set-exit-if-changed
  .` clean.
- SQL tests need `MAPSKART_DB_URL` (the user runs them; never print or
  ask for it). Without it they skip; run them against the local stack if
  `supabase status` shows it running.
- Never add a Pl@ntNet key to any build or file.
- Copy is English in `lib/l10n/app_en.arb` (then `flutter gen-l10n`).
  Exact strings:
  - photo kind label: `Leaf`
  - button: `Delete tree`
  - dialog title: `Delete {tag}?`
  - dialog body: `This tree and its photos are removed from this phone. This can't be undone.`
  - dialog buttons: `Cancel` / `Delete`
  - snackbar: `Tree deleted`
  - disabled label while syncing: `Syncing…`
- `species_checks.matches` shape: `[{sci, local, score}]`, at most 3, the
  same as the dashboard's `matchesJson`.
- `PlantNetCheck` JSON: `{"organs": ["leaf"], "matches": [...], "at":
  "<UTC ISO-8601 ending Z>"}`; `TreeRecord` key: `plantNetCheck`.
- Photo keys: `<treeId>-<kind.name>-<millisecondsSinceEpoch>`.
- Migration file: `supabase/migrations/20261217000200_phone_species_checks.sql`.
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

- An unknown photo kind in stored JSON (an older or newer build) must not
  crash `TreeRecord.fromJson`: skip it. (Task 1 test.)
- Retaking the leaf photo, then identifying again, replaces the check and
  the photo key; the sync sends the new photo. (Task 2 test.)
- Pl@ntNet "no match" (empty list) is still a check with `matches: []`;
  an error is not. (Task 2 test.)
- A tree accepted before this update (no ledger mark, `synced == true`)
  or sent back (has a review state) never shows Delete. (Task 4 test.)
- Delete while a sync run is `Running` is disabled. (Task 4 test.)

---

### Task 1: Core values and the photo step

**Files:**
- Modify: `packages/mapskart_core/lib/src/tree_enums.dart`,
  `packages/mapskart_core/lib/src/tree_values.dart` (or a new
  `plantnet_check.dart` exported from `mapskart_core.dart`),
  `packages/mapskart_core/lib/src/tree_record.dart`
- Modify: `lib/features/trees/presentation/tree_labels.dart`,
  `lib/l10n/app_en.arb`, `lib/features/capture/presentation/photo_gps_screen.dart`,
  `lib/features/capture/presentation/widgets/photo_tiles.dart`
- Test: `packages/mapskart_core/test/tree_record_json_test.dart`,
  `test/widget/capture_flow_test.dart`

**Interfaces:**
- Produces: `PhotoKind.leaf` (last value); `bool get isStepOne` (true for
  fullTree, trunk, canopy, tag); `class PlantNetCheck { const
  PlantNetCheck({required List<String> organs, required
  List<SpeciesSuggestion> matches, required DateTime at}); factory
  fromJson(Map<String, Object?>); Map<String, Object?> toJson(); }`;
  `TreeRecord.plantNetCheck` (`PlantNetCheck?`), `copyWith(Object?
  plantNetCheck = keepValue)`.

- [ ] **Step 1: Failing tests** in `tree_record_json_test.dart`:
  - `plant_net_check_round_trips`: a record with `photos: {leaf: 'k'}` and
    a check (organs `['leaf']`, two matches, `at` UTC) survives
    `toJson`→`fromJson`; `toJson()['plantNetCheck']['at']` ends with `Z`;
    matches serialise as `{sci, local, score}`.
  - `old_json_without_check_loads`: JSON with no `plantNetCheck` gives
    `null`.
  - `unknown_photo_kind_is_skipped`: `photos: {'bark': 'x', 'fullTree':
    'y'}` loads with only `fullTree`.
- [ ] **Step 2:** Run `cd packages/mapskart_core && flutter test` — the
  three fail.
- [ ] **Step 3:** Implement; `fromJson` uses
  `PhotoKind.values.asNameMap()` and skips unknown keys.
- [ ] **Step 4:** In the app, `tree_labels.dart` maps `leaf` to a new
  `photoLeaf` string (`Leaf`); the photo step and its tiles use only
  `isStepOne` kinds (tiles, `_firstMissing`, `allTaken`). Add to
  `capture_flow_test.dart`: `photo_step_shows_four_tiles` (no Leaf tile).
- [ ] **Step 5:** Core tests, app tests, analyze, format — all pass.
- [ ] **Step 6:** Commit `Core: leaf photo kind and the Pl@ntNet check on a record`.

### Task 2: Phone keeps the leaf photo and the check; unique photo keys

**Files:**
- Modify: `lib/features/capture/presentation/capture_notifier.dart`,
  `lib/features/capture/presentation/species_id_notifier.dart`,
  `lib/features/sync/sync_ledger.dart` (doc comment only, if needed)
- Test: `test/widget/capture_flow_test.dart` (or a new
  `test/features/capture/species_id_notifier_test.dart`),
  `test/sync/sync_service_test.dart`

**Interfaces:**
- Consumes: Task 1's `PhotoKind.leaf`, `PlantNetCheck`,
  `TreeRecord.copyWith(plantNetCheck:)`.
- Produces: photo keys `<id>-<kind>-<millis>` from `takePhoto` and from
  `SpeciesIdNotifier.identify`; the time comes from an injectable clock
  if the notifiers already have one, else `DateTime.now()`.

- [ ] **Step 1: Failing tests:**
  - `retaken_photo_gets_new_key`: two `takePhoto(PhotoKind.trunk)` calls
    leave different keys in `record.photos[trunk]`.
  - `identify_stores_leaf_photo_and_check`: with a fake identifier
    returning two suggestions, after `identify()` the capture record has
    `photos[leaf]` set and `plantNetCheck` with organs `['leaf']` and the
    two matches.
  - `identify_no_match_stores_empty_check`: fake returns `[]` →
    `plantNetCheck.matches` is empty, not null.
  - `identify_error_stores_photo_only`: fake returns
    `Err(IdentifyFailure('offline'))` → `photos[leaf]` set,
    `plantNetCheck` unchanged.
  - In `sync_service_test.dart`: `leaf_photo_is_uploaded_and_listed`: a
    record with a leaf photo uploads `.../leaf.jpg` and its item lists
    `kind: 'leaf'`.
- [ ] **Step 2:** Run them — they fail.
- [ ] **Step 3:** Implement. `identify()` saves the photo under the new
  key, then `captureProvider.notifier.edit(...)` sets `photos[leaf]`;
  on `Ok` it sets `plantNetCheck`. `SpeciesIdState.leafPhotoKey` keeps
  working for the suggestions thumbnail.
- [ ] **Step 4:** All app tests, analyze, format pass.
- [ ] **Step 5:** Commit `Phone: sync the leaf photo and the Pl@ntNet check; new key per photo`.

### Task 3: Server copies the phone check into species_checks

**Files:**
- Create: `supabase/migrations/20261217000200_phone_species_checks.sql`
- Test: `supabase/test/sync_test.dart`

**Interfaces:**
- Consumes: `record -> 'plantNetCheck'` as in Global Constraints.
- Produces: `species_checks` rows `(tree_id, source 'phone', organs,
  matches, at, by = trees.collector_id)`; unique index
  `species_checks_phone_once` on `(tree_id, at) where source = 'phone'`.

- [ ] **Step 1: Failing SQL tests** (use `_item`, adding an optional
  `plantNetCheck` that goes into `record`):
  - `push_records_phone_species_check`: one push → one `species_checks`
    row, source `phone`, `by` = userA, organs `{leaf}`, matches as sent.
  - `repush_same_check_adds_none`: pushing the same item again at a later
    `updatedAt` keeps one row.
  - `new_check_adds_a_row`: a later push with a different `at` → two rows.
  - `malformed_check_is_rejected_invalid`: `plantNetCheck: {'organs':
    'leaf'}` → the item is in `rejected` with `invalid`, and no tree row.
- [ ] **Step 2:** Run if a database is available; otherwise note they
  were written but not run.
- [ ] **Step 3:** Write the migration: the index; a `security definer`
  trigger function with `set search_path = ''` that, when
  `new.record -> 'plantNetCheck'` is a json object, requires `organs` and
  `matches` to be arrays and `at` a string (else `raise exception
  'invalid'`), then inserts `on conflict do nothing`; `after insert or
  update of record on public.trees for each row`. Revoke execute on the
  function from public.
- [ ] **Step 4:** Add the new relation/index to `schema_test.dart` only if
  that file lists indexes or triggers explicitly.
- [ ] **Step 5:** Commit `Server: record the phone's Pl@ntNet check as a species check`.

### Task 4: Delete a tree the server has never received

**Files:**
- Modify: `lib/features/sync/sync_ledger.dart`,
  `lib/features/sync/sync_service.dart`,
  `lib/features/trees/data/tree_repository.dart`,
  `lib/features/trees/data/tree_store.dart` (if a delete is needed there),
  `lib/features/trees/data/photo_storage.dart`, `photo_storage_io.dart`,
  `photo_storage_memory.dart`,
  `lib/features/capture/presentation/capture_notifier.dart`,
  `lib/features/capture/presentation/review_screen.dart`,
  `lib/l10n/app_en.arb`
- Test: `test/sync/sync_ledger_test.dart`, `test/data/tree_repository_test.dart`,
  a new `test/widget/delete_tree_test.dart`

**Interfaces:**
- Produces: `SyncLedger.markAccepted(String treeId)` and `bool
  accepted(String treeId)` (kept by `clearRejection`, removed by
  `clear`); `SyncService` calls `markAccepted` for every accepted id;
  `PhotoStorage.delete(String key)`; `TreeRepository.delete(String id)`
  (serialised like `put`); `bool serverHasTree(TreeRecord r, SyncLedger
  ledger, ReviewStore reviews)` = `ledger.accepted(r.id) || r.synced ||`
  `reviews.latest(r.id) != null` (the `ReviewStore` in
  `lib/features/reviews/review_store.dart`); `CaptureNotifier.delete()` → removes the
  record (if saved), its photo files (all keys in `photos`), and the
  ledger entry, then closes the capture.

- [ ] **Step 1: Failing tests:**
  - ledger: `accepted_mark_survives_clear_rejection`.
  - sync: after an accepted push, `ledger.accepted(id)` is true.
  - repository: `delete_removes_record_and_keeps_counter` (the next
    `newDraft` number is not reused).
  - widget `delete_tree_test.dart`: Delete shows on Review for a new
    capture and for a saved never-accepted tree; hidden when
    `ledger.accepted`, when `synced`, and for a sent-back tree; disabled
    with `Syncing…` while `syncStatusProvider` is `Running`; Cancel keeps
    the tree; Delete removes it, its photos and ledger entry, goes home,
    shows `Tree deleted`.
- [ ] **Step 2:** Run them — they fail.
- [ ] **Step 3:** Implement. Button: a red `TextButton` under "Save
  draft" in the Review footer; confirm with an `AlertDialog`.
- [ ] **Step 4:** All app tests, analyze, format pass.
- [ ] **Step 5:** Commit `Phone: delete a tree the server has never received`.

### Task 5: Docs and the whole check

- [ ] **Step 1:** README phone section: one line on deleting unsynced
  trees and on the leaf photo syncing.
- [ ] **Step 2:** Full run: core tests, app tests, dashboard tests,
  analyze, format.
- [ ] **Step 3:** Commit `Docs: leaf sync and deleting unsynced trees`.
- [ ] **Step 4 (with the user's yes):** deploy in this order: push the
  migration first, then redeploy the dashboard, then release phone builds
  (including the GitHub Pages web phone build). The trigger has no
  backfill, so checks synced before the migration never reach
  `species_checks` until the tree is pushed again; the currently deployed
  dashboard's old core throws on a `leaf` photo key and hides the record.
  `supabase db push --remote --yes`, then a live check: capture a tree in the phone web build,
  identify from a leaf photo, sync; the dashboard shows the leaf photo,
  "Run on the collector's phone", and a working re-check; capture and
  delete another tree before syncing.
