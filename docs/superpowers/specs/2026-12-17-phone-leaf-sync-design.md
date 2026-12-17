# Phone leaf photo sync, Pl@ntNet check sync, and deleting unsynced trees — short design

## Why

The live check (2026-12-17) found that the dashboard's Pl@ntNet re-check
cannot run on phone trees, and its "Run on the collector's phone" line is
always empty. The web dashboard spec expects both: `tree_photos` kinds
include `leaf`/`bark`, and `species_checks` has `source` `phone`.

Today the phone takes a leaf photo on the species step, keeps it only
on the device (key `<id>-leaf`, outside `record.photos`), and forgets the
Pl@ntNet answer once the collector picks a species.

## Goals

- The leaf photo syncs like the other photos and shows on the dashboard.
- The phone's last Pl@ntNet check (organs, top 3 matches, time) reaches
  `species_checks` as `source = 'phone'`, `by` = the collector, once.
- A retaken photo (any kind) is uploaded again after the tree has synced.
- A collector can delete a tree the server has never received (asked for
  by the user on 2026-12-17: "before they sync, put the delete option just
  in case they don't want to save the collected tree").

## Non-goals

- Bark photos (approach B, deferred: it changes field work and the canvas).
- Keeping every phone check: only the last one per record is kept.
- Deleting replaced photo files from the phone.
- Deleting a tree the server already has (it is in review; that needs the
  dashboard and an audit trail).

## Approaches

- **A. Leaf only (chosen by the user).** Sync the leaf photo already taken
  and the last check. No new screens.
- B. An optional bark photo on the species step as well. Deferred.

For the check's path to the server, two ways were weighed:

- **Inside `record` (chosen, my call).** `TreeRecord` gains a nullable
  `plantNetCheck`; `sync_push` already stores `record` as jsonb. A trigger on
  `trees` copies it into `species_checks`. No change to `sync_push` or the
  push payload, so the 400-line function is not rewritten.
- A new `speciesCheck` field in the push item, read by `sync_push`. Needs a
  full `create or replace` of `sync_push`.

## Design

**Shared core (`mapskart_core`)**
- `PhotoKind` gains `leaf` (after `tag`). `isRequired` stays false for it.
  A new getter `isStepOne` (fullTree, trunk, canopy, tag) is what the
  photo step's tiles and "all taken" check use.
- New value (named so as not to clash with the QC `SpeciesCheck`)
  `PlantNetCheck { List<String> organs; List<SpeciesSuggestion>
  matches; DateTime at; }` with JSON `{organs, matches: [{sci, local,
  score}], at}` (time in UTC, `Z`), the same match shape as the dashboard's
  `matchesJson`.
- `TreeRecord.plantNetCheck` (nullable), in `toJson`/`fromJson`/`copyWith`.
  Old records without it still load.

**Phone**
- Photo keys become unique per shot: `<id>-<kind>-<millis>`, for the
  step-one photos and the leaf. A retaken photo then has a new key, as the
  sync ledger already assumes.
- On the species step, after the leaf photo is saved it goes into
  `record.photos[leaf]`. After Pl@ntNet answers (matches, or none found)
  the record gets `plantNetCheck(organs: ['leaf'], matches, at: now)`.
  An error (offline, quota, bad key) records no check; the photo still
  syncs.
- The review gallery lists the leaf photo after the tag (it iterates
  `PhotoKind.values`); `photoKind` gets a "Leaf" label.

**Server (one migration)**
- A partial unique index on `species_checks (tree_id, at)` where
  `source = 'phone'`.
- An `after insert or update of record` trigger on `trees`: when
  `record -> 'plantNetCheck'` is an object, insert `(tree_id, 'phone',
  organs, matches, at, by = collector_id)` on conflict do nothing. A
  malformed value raises, which `sync_push` already reports as `invalid`.

**Deleting an unsynced tree (phone)**
- Where: a "Delete tree" text button in red on step 5 (Review), below
  "Save draft". It shows for a new capture, a draft, and a saved tree the
  server has never accepted. It is hidden once the server has the tree,
  even if the tree is later edited (for example after a send-back).
- "Server has it" is a new mark in the sync ledger, set when `sync_push`
  accepts the record and never cleared. `TreeRecord.synced` can't be used:
  it goes back to false when a synced tree is edited. Trees accepted
  before this update have no mark: for them, `synced == true` or a review
  state from the server also counts as "server has it".
- Confirm dialog: "Delete T-TC-00004? This tree and its photos are removed
  from this phone. This can't be undone." Buttons: Cancel / Delete (red).
- On delete: remove the record from the repository and its ledger entry,
  delete its photo files, close the capture, go home, and show "Tree
  deleted".
- While a sync run is in progress, Delete is disabled ("Syncing…"), so a
  tree can't be deleted while it's being sent. If the run then accepts
  it, the button disappears.
- The tag number is not reused (the counter only goes up), so a deleted
  tree leaves a gap in the numbers. Reusing it could clash with a number
  another sync already reserved. The exception: deleting a never-saved
  new capture frees its unsaved number, as abandoning a draft already
  does. Saved trees' numbers are never reused.
- A tree whose photos were partly uploaded before deletion leaves those
  files in storage, unlinked. Harmless; not cleaned up in this change.
- Note for the user: with Auto-sync on and Wi-Fi, a saved tree usually
  syncs within seconds, so the delete window is short there. On mobile
  data with "Photos on Wi-Fi only" (the default), it lasts until Wi-Fi.

**Dashboard**
- No change expected: it already reads `leaf` photos for the re-check and
  shows phone checks. Verified in the live check after deploy.

## Tests

- core: `PlantNetCheck` and `TreeRecord` JSON round-trip; old JSON loads.
- phone: the species notifier stores the leaf photo and the check; an
  error stores the photo only; retaking a photo gives a new key; the photo
  step ignores `leaf`.
- sync: a record with a leaf photo sends a `leaf` photo entry.
- delete: shown for new/draft/never-accepted trees, hidden once accepted
  (also after a later edit); confirm then removes record, ledger entry and
  photos; disabled during a sync run.
- SQL: the trigger inserts one phone check; a re-push adds none; a
  malformed check is rejected as `invalid`.

## Left to the builder

Widget wording beyond "Leaf"; where `PlantNetCheck` lives in the core
files.
