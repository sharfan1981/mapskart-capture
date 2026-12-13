# Photo measurement tools — design

Date: 2026-12-13 · Status: awaiting approval

## Intent

Let a field collector measure **tree height**, **DBH** and **canopy width** by
dragging lines on a photo, in the style of Cloneable's pole measure (drag a
Bottom and a Top line, read the length live). The aim is faster, more
consistent measurements without a tape, laser or careful clinometer readings
for every tree. It must work on phones and in the web build (GitHub Pages).

## Goals

- A "Measure on photo" tool reachable from each of the three measurements on
  the Measure step (step 2).
- Real-world scale from a **reference object of known length** in the same
  photo (chosen by the user over distance + camera field of view and AR depth).
- The value updates live while dragging; "Use" writes it into the record.
- The marks (reference + measurement lines) are saved with the record so a
  reviewer can reopen the photo and check them.
- Pure Dart / Flutter widgets only: no new native plugin, works on web.

## Non-goals

- AR / depth / LiDAR scale (revisit later, native only).
- Automatic edge or trunk detection.
- Correcting perspective (lens tilt, keystone).
- Tagging points along the trunk (the video's "attachments") — not needed for trees.

## Anti-goals

- A number that looks precise but silently ignores missing scale: no value is
  shown until the reference is marked and its length entered.
- Breaking existing records or the existing clinometer / laser / manual / girth entry.

## Approaches considered

1. **Reference object in the photo** — *picked.* Works on any device and on
   web; error is explainable (reference and tree must be at the same distance).
   Cost: the collector carries a pole / stick / marked tape.
2. Distance to tree + camera field of view — nothing to carry, but FOV varies
   by phone and is not reliably available in a browser; 10–20 % error.
3. AR depth (ARKit/ARCore) — closest to the reference app, but native only,
   newer phones only, large dependency; excluded by the web build.

## How it works (what the user sees)

On Measure, each section gains a **Measure on photo** button:

| Measurement | Default photo | Lines dragged |
|---|---|---|
| Height | Full tree photo | Bottom + Top (horizontal lines; vertical distance) |
| DBH | Trunk photo | Left + Right trunk edge (vertical lines; horizontal distance) |
| Canopy | Canopy photo | Left + Right crown edge (vertical lines; horizontal distance) |

If the default photo isn't taken yet, the tool offers to take it (existing
camera service) or pick another of the tree's photos.

Full-screen tool, two steps (header like the video: Back · instruction · Next):

1. **Scale.** "Mark the ends of your reference." Two handles joined by a line;
   drag each to an end of the reference object. Enter its length in metres
   (chips for 1.0 / 2.0 m plus a free number; the last used length is
   remembered in settings).
2. **Measure.** Two draggable lines per the table above, with the live value
   in a label next to them ("12.4 m", "38.2 cm").
   - DBH: a dashed **breast-height guide** is drawn at the settings DBH height
     (1.3 m default) above the reference's lower handle, which is assumed to
     sit on the ground. Help text says so.
   - Canopy: "Use for N–S" / "Use for E–W" choose which axis the width fills.
3. **Use** writes the value and returns to Measure.

Precision aids: pinch-zoom and pan on the photo; a small magnifier loupe above
the finger while dragging a handle; handles have ≥ 48 px touch targets.

Guidance text (not an automatic check — the app cannot sense depth): "Stand the
reference upright against the trunk. Step back until the whole tree fits, and
keep the phone level."

Reopening the tool on a measured tree shows the saved marks for editing.

## Data model

New immutable value `PhotoMeasure` (in `tree_values.dart`):

- `photoKind` — which of the tree's photos was used.
- `refA`, `refB` — reference endpoints, **normalised image coordinates** (0–1,
  so independent of screen size and zoom).
- `refMeters` — reference length.
- `a`, `b` — the two measurement lines' positions (normalised).
- `imageWidth`, `imageHeight` — pixels, so normalised distances convert to
  true pixel distances when the aspect is not square.

`TreeRecord` gains `photoMeasures: Map<PhotoTarget, PhotoMeasure>` with a new
enum `PhotoTarget { height, dbh, canopyNs, canopyEw }` in `tree_enums.dart`.
JSON key `photoMeasures`; absent in old records → empty map.

How values flow (derived, never double-stored):

- **Height:** new `HeightMethod.photo`. `heightMeters` reads the height photo
  measure when that method is chosen.
- **DBH:** new `DbhMethod { girth, photo }` on the record (default `girth`).
  `dbhCm` uses `dbhCmFromGirth` or the DBH photo measure accordingly. Girth
  field hides when `photo` is chosen; a picker like the height one switches.
- **Canopy:** the photo width is written into the chosen axis field as a plain
  number (the field stays editable); the measure is kept for audit. Editing the
  number by hand drops that axis's photo measure.

Pure maths in `measurements.dart`, all total (null instead of throwing):

- `metersPerPixel(PhotoMeasure)` — `refMeters / |refA−refB|px`, null if the
  reference is shorter than ~20 px or length ≤ 0.
- `photoLengthMeters(PhotoMeasure, axis)` — vertical distance for height,
  horizontal for DBH/canopy, times metres-per-pixel.

QC: `MeasureCheck.method` already exists for height; photo values pass through
the same range checks. The review screen labels a photo-derived value "photo".

## Where the code goes

- `features/capture/presentation/photo_measure/` — the full-screen tool
  (screen, painter, handle widgets, loupe), opened as a pushed route
  (`Routes.captureMeasurePhoto` with a `PhotoTarget` param).
- Domain additions in `features/trees/domain/` as above; strings in
  `lib/l10n/app_en.arb`.

## Testing

- Unit tests for the maths (scale, axis distance, aspect handling, degenerate
  inputs) and JSON round-trip with and without `photoMeasures`.
- Widget test: open the tool, drag handles programmatically, enter a reference
  length, Use → Measure shows the expected value.

## Known limits (say so in help text)

- Reference and tree must be roughly the same distance from the camera.
- Tall trees shot from close up are under-measured at the top (perspective);
  standing back reduces it.
- Canopy from one photo gives one axis; both axes need two photos or one typed.

## Phase 2 (separate spec): ARKit scale on iOS

Not built in this phase; the data model leaves room for it. On iPhones/iPads
the photo tool could get scale from ARKit instead of the pole:

- **Distance:** world tracking + raycast to the detected ground plane (any
  ARKit iPhone) or LiDAR `sceneDepth` with its confidence map (Pro models)
  gives the 3D tree-base point; horizontal camera→base distance follows.
- **Height:** tree tops are beyond LiDAR's ~5 m range and offer nothing to
  raycast, so height stays trigonometric — ARKit distance to base + the
  ARKit camera pitch to top and base (steadier than the accelerometer).
- **DBH:** LiDAR depth to the trunk at breast height + camera intrinsics
  (metres per pixel = depth / focal length) scales the dragged trunk edges;
  correct for measuring the near surface (centre is ≈ one radius further).
- Built as a Swift module behind a Dart interface (platform channel), with
  device-capability detection; the pole method stays the fallback on
  Android, web and older iPhones. ARCore on Android would follow the same
  interface. `PhotoMeasure` gains a scale source (`reference` | `arkit`).

## Left to the builder

- Visual styling within the existing Pulse theme; loupe size and zoom limits.
- Exact chip values for reference length.
- Whether the tool uses `InteractiveViewer` or custom gesture handling, as
  long as handle drags and pinch-zoom don't fight.
