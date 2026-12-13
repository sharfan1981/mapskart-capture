# Photo Measurement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Measure tree height, DBH and canopy width by dragging lines on a tree photo, scaled by a reference object of known length.

**Architecture:** Pure maths and immutable values in `features/trees/domain` (no Flutter imports); the record stores the marks (`PhotoMeasure`) and every value is derived from them. A full-screen tool under `features/capture/presentation/photo_measure/` edits a `PhotoMeasureDraft` and writes the result through `CaptureNotifier.edit`. The Measure step gains entry buttons and two method switches.

**Tech Stack:** Flutter, Riverpod 3, go_router, existing `photoBytesProvider` / `CameraService`; no new packages.

**Spec:** `docs/superpowers/specs/2026-12-13-photo-measurement-design.md`

## Global Constraints

- No new dependencies; must run on web (pure Dart/Flutter widgets only).
- Marks stored in **normalised image coordinates** (0–1) plus image pixel width/height.
- No value is shown until the reference is marked (≥ 20 px long) and its length is > 0.
- Height = vertical distance between lines; DBH and canopy = horizontal distance.
- DBH breast-height guide at `settings.dbhHeightMeters` above the reference's lower end.
- Existing records (no new JSON keys) must load unchanged; clinometer/laser/manual/girth entry unchanged.
- Strings go in `lib/l10n/app_en.arb`; regenerate with `flutter gen-l10n` (generated files are committed).
- Lints: `very_good_analysis`; `flutter analyze` must be clean.
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. Reference handles dropped on top of each other (≈0 px) → no value, "Mark the reference" prompt, no divide-by-zero. (Task 1, Task 4 tests)
2. Retaking a photo after measuring on it → the old marks no longer match the image; they must be dropped and the value cleared. (Task 2 test)
3. A handle dragged past the photo edge → clamped to 0–1, never NaN or off-image. (Task 4 test)
4. Typing over a photo-derived canopy value → that axis's photo marks are dropped so the audit trail can't contradict the number. (Task 5 test)
5. Old saved records and old settings JSON → load with `photoMeasures` empty, `dbhMethod: girth`, reference length 1.0. (Task 2 test)

---

### Task 1: Photo measurement maths and values

**Files:**
- Modify: `lib/features/trees/domain/tree_enums.dart`
- Modify: `lib/features/trees/domain/tree_values.dart`
- Modify: `lib/features/trees/domain/measurements.dart`
- Test: `test/domain/photo_measure_test.dart` (create)

**Interfaces:**
- Produces (enums): `HeightMethod { clinometer, laser, manual, photo }` (append `photo`); `enum DbhMethod { girth, photo }`; `enum PhotoTarget { height, dbh, canopyNs, canopyEw }` with getters `PhotoKind defaultPhoto` (height→fullTree, dbh→trunk, canopy*→canopy) and `MeasureAxis axis` (height→vertical, else horizontal); `enum MeasureAxis { vertical, horizontal }`.
- Produces (values, in `tree_values.dart`, each with `fromJson`/`toJson`, `==`/`hashCode`):
  - `ImagePoint(double x, double y)` — normalised; JSON `[x, y]` list.
  - `PhotoScale({required ImagePoint a, required ImagePoint b, required double meters, required int imageWidth, required int imageHeight})` — JSON keys `a`, `b`, `m`, `w`, `h`.
  - `PhotoMeasure({required PhotoKind photo, required PhotoScale scale, required ImagePoint a, required ImagePoint b})` — JSON keys `photo`, `scale`, `a`, `b`.
- Produces (maths, in `measurements.dart`, all total):
  - `double? metersPerPixel(PhotoScale s)` — `s.meters / refPx`; null if `meters <= 0`, `imageWidth/Height <= 0`, or `refPx < 20`. `refPx = hypot((a.x−b.x)·w, (a.y−b.y)·h)`.
  - `double? photoLengthMeters(PhotoMeasure m, MeasureAxis axis)` — vertical: `|a.y−b.y|·h·mpp`; horizontal: `|a.x−b.x|·w·mpp`; null when mpp is null or the length is 0.
  - `double? breastHeightGuideY(PhotoScale s, double dbhHeightMeters)` — `max(a.y, b.y) − dbhHeightMeters / mpp / h`; null when mpp is null.

- [ ] **Step 1: Write the failing tests**

```dart
const scale = PhotoScale(
  a: ImagePoint(0.5, 0.55), b: ImagePoint(0.5, 0.75), // 160 px on 400×800
  meters: 1, imageWidth: 400, imageHeight: 800,
);
test('metersPerPixel: 1 m over 160 px', () =>
    expect(metersPerPixel(scale), closeTo(1 / 160, 1e-12)));
test('metersPerPixel uses true pixels on a non-square image', () {
  // 0.25 of width 400 = 100 px horizontally
  final s = PhotoScale(a: const ImagePoint(0.25, 0.5), b: const ImagePoint(0.5, 0.5),
      meters: 2, imageWidth: 400, imageHeight: 800);
  expect(metersPerPixel(s), closeTo(0.02, 1e-12));
});
test('metersPerPixel is null for a reference under 20 px, zero length or zero size', ...);
  // a == b; a/b 10 px apart; meters: 0; imageWidth: 0 → all isNull
test('height lines 0.1→0.9 on 800 px at 1/160 m/px = 4.0 m', () {
  final m = PhotoMeasure(photo: PhotoKind.fullTree, scale: scale,
      a: const ImagePoint(0.5, 0.1), b: const ImagePoint(0.5, 0.9));
  expect(photoLengthMeters(m, MeasureAxis.vertical), closeTo(4.0, 1e-9));
});
test('horizontal lines 0.35→0.65 on 400 px = 0.75 m', ...); // 120 px / 160
test('photoLengthMeters ignores the other axis and is null at zero length', ...);
test('breastHeightGuideY: 1.3 m above 0.75 → 0.75 − 1.3·160/800 = 0.49', () =>
    expect(breastHeightGuideY(scale, 1.3), closeTo(0.49, 1e-9)));
test('PhotoMeasure JSON round-trips', () =>
    expect(PhotoMeasure.fromJson(m.toJson()), m));
test('PhotoTarget maps to photo and axis', () {
  expect(PhotoTarget.dbh.defaultPhoto, PhotoKind.trunk);
  expect(PhotoTarget.canopyEw.axis, MeasureAxis.horizontal);
  expect(PhotoTarget.height.axis, MeasureAxis.vertical);
});
```

- [ ] **Step 2: Run** `flutter test test/domain/photo_measure_test.dart` — expected: FAIL (undefined names).
- [ ] **Step 3: Implement the enums, values and maths above.** Adding `HeightMethod.photo` breaks exhaustive switches: `heightMeters` (Task 2 handles photo; for now return `null` for `photo`), `heightMethodLabel` in `tree_labels.dart` → add `HeightMethod.photo => methodPhoto` with arb key `"methodPhoto": "Photo"`, then `flutter gen-l10n`.
- [ ] **Step 4: Run** `flutter test && flutter analyze` — expected: all pass, no issues.
- [ ] **Step 5: Commit** — `git commit -m "Add photo measurement values and maths"`.

### Task 2: Record, settings and derived values

**Files:**
- Modify: `lib/features/trees/domain/tree_record.dart`
- Modify: `lib/features/trees/domain/measurements.dart`
- Modify: `lib/features/trees/domain/qc.dart`, `lib/features/trees/presentation/tree_labels.dart`, `lib/l10n/app_en.arb`
- Modify: `lib/features/settings/data/app_settings.dart`
- Modify: `lib/features/capture/presentation/capture_notifier.dart`
- Test: `test/domain/photo_measure_test.dart`, `test/data/tree_repository_test.dart`, `test/domain/qc_test.dart`

**Interfaces:**
- Consumes: Task 1 types and maths.
- Produces:
  - `TreeRecord.photoMeasures: Map<PhotoTarget, PhotoMeasure>` (default `const {}`, JSON key `photoMeasures` as `{target.name: measure.toJson()}`) and `TreeRecord.dbhMethod: DbhMethod` (default `girth`, JSON key `dbhMethod`, unknown/missing → `girth`). Both in `copyWith` (`Map<PhotoTarget, PhotoMeasure>? photoMeasures`, `DbhMethod? dbhMethod`).
  - `double? heightMeters(HeightReading reading, {PhotoMeasure? photo})` — `photo` method → `photoLengthMeters(photo, MeasureAxis.vertical)`.
  - Extension getters: `heightM` passes `photoMeasures[PhotoTarget.height]`; `dbhCm` → `girth`: `dbhCmFromGirth(girthCm)`, `photo`: `photoLengthMeters(photoMeasures[dbh], horizontal) * 100`. Canopy unchanged (photo writes into the axis fields).
  - `AppSettings.referenceLengthMeters: double` (default `1.0`, JSON `refLen`, in `copyWith`).
  - `MeasureCheck.fromPhoto: bool` (default false): true for dbh when `dbhMethod == photo`, for canopy when either canopy target has a measure. `qcDbhOk`/`qcCanopyOk` text gets `" · photo"` appended when `fromPhoto` (new arb key `"qcFromPhoto": " · photo"`).
  - `CaptureNotifier.takePhoto(kind)` on success also removes every `photoMeasures` entry whose `photo == kind`.

- [ ] **Step 1: Write the failing tests**

```dart
test('record JSON round-trips photoMeasures and dbhMethod', ...);
  // completeTree().copyWith(dbhMethod: DbhMethod.photo, photoMeasures: {PhotoTarget.dbh: m})
  // → TreeRecord.fromJson(jsonDecode(jsonEncode(r.toJson()))) has equal map and method
test('old record JSON without new keys loads with empty map and girth', ...);
  // remove 'photoMeasures' and 'dbhMethod' from completeTree().toJson()
test('old settings JSON gets reference length 1.0', () =>
    expect(AppSettings.fromJson(const {}).referenceLengthMeters, 1.0));
test('heightM uses the height photo measure when method is photo', ...);
  // HeightReading(method: photo) + the 4.0 m measure from Task 1 → 4.0
test('heightM is null for photo method with no measure', ...);
test('dbhCm from photo: 0.35→0.65 at 1/160 m/px → 75.0 cm; girth ignored', ...);
test('qc labels DBH from photo', ...); // MeasureCheck(dbh).fromPhoto is true
```

Notifier test (in `test/widget/capture_flow_test.dart` style with `FakeCamera` and a `ProviderContainer`):

```dart
test('retaking the trunk photo drops the DBH marks', () async {
  // seed record with photoMeasures {dbh: m(photo: trunk), height: m(photo: fullTree)}
  await notifier.takePhoto(PhotoKind.trunk);
  expect(container.read(captureProvider)!.photoMeasures.keys, [PhotoTarget.height]);
});
```

- [ ] **Step 2: Run** `flutter test` — expected: new tests FAIL.
- [ ] **Step 3: Implement the interfaces above;** `flutter gen-l10n`.
- [ ] **Step 4: Run** `flutter test && flutter analyze` — expected: pass, clean.
- [ ] **Step 5: Commit** — `git commit -m "Store photo measurements on tree records"`.

### Task 3: Measurement draft (tool state)

**Files:**
- Create: `lib/features/capture/presentation/photo_measure/photo_measure_draft.dart`
- Test: `test/widget/photo_measure_draft_test.dart`

**Interfaces:**
- Consumes: Task 1/2 types.
- Produces:
  - `enum MeasureHandle { refA, refB, lineA, lineB }`; `enum MeasureStep { scale, measure }`.
  - Immutable `PhotoMeasureDraft({required PhotoTarget target, required PhotoKind photo, required int imageWidth, required int imageHeight, required ImagePoint refA, required ImagePoint refB, double? refMeters, required ImagePoint lineA, required ImagePoint lineB, MeasureStep step = MeasureStep.scale})`.
  - `factory PhotoMeasureDraft.start({required PhotoTarget target, required PhotoKind photo, required int imageWidth, required int imageHeight, required double refMeters, PhotoMeasure? saved})` — from `saved` when its `photo` matches (step = measure), else defaults: ref `(0.5, 0.55)`–`(0.5, 0.75)`; lines vertical axis `(0.5, 0.1)`/`(0.5, 0.9)`, horizontal axis `(0.35, 0.5)`/`(0.65, 0.5)`.
  - `PhotoMeasureDraft moved(MeasureHandle h, ImagePoint p)` — clamps x,y to 0–1; for line handles only the measured coordinate changes (vertical axis → y, horizontal → x).
  - `PhotoMeasureDraft withRefMeters(double? m)`, `PhotoMeasureDraft withStep(MeasureStep s)`.
  - `PhotoScale? get scale` — null when `refMeters` null or `metersPerPixel` null.
  - `bool get canAdvance` → `scale != null`.
  - `double? get valueMeters` → `photoLengthMeters(toMeasure(), target.axis)`; `PhotoMeasure? toMeasure()` (null without a scale).

- [ ] **Step 1: Write the failing tests**

```dart
test('defaults on 400×800 with 1 m give 4.0 m for height', ...);
test('defaults give 0.75 m for DBH (horizontal)', ...);
test('handle dragged past the edge is clamped', () {
  final d = draft.moved(MeasureHandle.refA, const ImagePoint(-0.3, 1.7));
  expect(d.refA, const ImagePoint(0, 1));
});
test('height line drag ignores x', ...); // moved(lineA, (0.9, 0.2)) → lineA == (0.5, 0.2)
test('reference collapsed onto itself: no scale, cannot advance, no value', ...);
test('start restores saved marks when the photo matches, ignores them otherwise', ...);
```

- [ ] **Step 2: Run** `flutter test test/widget/photo_measure_draft_test.dart` — FAIL.
- [ ] **Step 3: Implement** the draft.
- [ ] **Step 4: Run** the test — PASS; `flutter analyze` clean.
- [ ] **Step 5: Commit** — `git commit -m "Add photo measurement draft state"`.

### Task 4: Photo measurement screen and route

**Files:**
- Create: `lib/features/capture/presentation/photo_measure/photo_measure_screen.dart` (screen + step header + bottom bar)
- Create: `lib/features/capture/presentation/photo_measure/measure_overlay.dart` (painter for lines, labels, breast-height guide; handle widgets; loupe)
- Modify: `lib/core/routes.dart`, `lib/core/router.dart`, `lib/l10n/app_en.arb`
- Create: `test/helpers/test_png.dart`
- Test: `test/widget/photo_measure_screen_test.dart`

**Interfaces:**
- Consumes: `PhotoMeasureDraft` (Task 3), `photoBytesProvider(key)`, `captureProvider`, `settingsProvider` (`referenceLengthMeters`, `dbhHeightMeters`).
- Produces:
  - `Routes.captureMeasurePhoto = '/capture/measure/photo'` with query `?target=<PhotoTarget.name>&photo=<PhotoKind.name>`; helper `static String measurePhoto(PhotoTarget t, PhotoKind p)`. Opened with `context.push`, returns by `context.pop()`.
  - `PhotoMeasureScreen({required PhotoTarget target, required PhotoKind photo})`.
  - Widget keys used by tests: `Key('handle-refA')`, `Key('handle-refB')`, `Key('handle-lineA')`, `Key('handle-lineB')`, `Key('ref-length')` (number field), `Key('measure-value')` (live value text).
  - `Future<Uint8List> testPng(WidgetTester t, int w, int h)` — draws a solid image with `PictureRecorder` inside `t.runAsync`, encodes PNG.

Behaviour (spec "How it works"): decode image size with `decodeImageFromList`; photo shown with `BoxFit.contain` inside `InteractiveViewer` (min 1, max 6); handles are ≥ 48 px `GestureDetector`s placed by mapping normalised → displayed rect, and pan deltas mapped back through the current transform; a 96 px circular loupe at 2× above the finger while a handle is dragged.
- Scale step: header "Mark the ends of your reference"; chips `1 m` / `2 m` and `NumberField` prefilled with `referenceLengthMeters`; **Next** enabled only when `draft.canAdvance`; otherwise helper text "Drag the handles to both ends of the reference". Next saves the length to settings.
- Measure step: header per target ("Drag lines to the base and top" / "Drag lines to the trunk edges" / "Drag lines to the crown edges"); live value `formatOneDecimal` in m (cm ×100 for DBH); DBH draws the dashed guide at `breastHeightGuideY`. Guidance text from spec. Bottom: **Use** for height/DBH; canopy shows **Use for N–S** and **Use for E–W**.
- Use writes via `captureProvider.notifier.edit`: height → `height.copyWith(method: HeightMethod.photo)` + `photoMeasures[height]`; DBH → `dbhMethod: photo` + `photoMeasures[dbh]`; canopy N–S → `canopyNorthSouthMeters: value` + `photoMeasures[canopyNs]` (E–W likewise); then pop.

- [ ] **Step 1: Write the failing widget tests** (record seeded with `photos: {fullTree: 'a-fullTree', trunk: 'a-trunk', canopy: 'a-canopy'}`, `MemoryPhotoStorage` holding a 400×800 `testPng`, screen pumped inside the app router at the route):

```dart
testWidgets('height: defaults, 1 m reference → 4.0 m; Use stores photo method', (t) async {
  // Next → expect(find.text('4.0 m'), findsOneWidget) under Key('measure-value')
  // tap Use → record.height.method == HeightMethod.photo, record.heightM ≈ 4.0
});
testWidgets('Next is disabled when the reference handles overlap', ...);
  // drag handle-refB onto handle-refA's centre → Next button onPressed == null
testWidgets('dragging a line updates the value', ...);
  // drag handle-lineA down 100 logical px → value text differs from '4.0 m' and is smaller
testWidgets('canopy Use for E–W fills canopyEastWestMeters only', ...);
testWidgets('reopening shows saved marks on the measure step', ...);
```

- [ ] **Step 2: Run** `flutter test test/widget/photo_measure_screen_test.dart` — FAIL.
- [ ] **Step 3: Implement** the screen, overlay, route and strings; `flutter gen-l10n`.
- [ ] **Step 4: Run** the tests — PASS; `flutter analyze` clean.
- [ ] **Step 5: Commit** — `git commit -m "Add photo measurement screen"`.

### Task 5: Measure step entry points

**Files:**
- Modify: `lib/features/capture/presentation/widgets/height_section.dart`
- Modify: `lib/features/capture/presentation/measure_screen.dart`
- Create: `lib/features/capture/presentation/widgets/measure_on_photo_button.dart`
- Modify: `lib/l10n/app_en.arb`
- Test: `test/widget/capture_flow_test.dart`

**Interfaces:**
- Consumes: `Routes.measurePhoto`, `CaptureNotifier.takePhoto`, Task 2 fields.
- Produces: `MeasureOnPhotoButton({required PhotoTarget target, String? label})` — outlined button "Measure on photo" (icon `Icons.straighten`). On tap: if `record.photos[target.defaultPhoto]` is missing, show a sheet "Take the {photo} photo first" with **Take photo** (calls `takePhoto`, then opens the tool on success; on cancel/failure stays put, failure via `showMessage`); otherwise `context.push(Routes.measurePhoto(target, target.defaultPhoto))`.

Changes:
- Height: method picker now includes Photo. When Photo: show the button (label "Measure again" when a measure exists) plus help text "Stand a reference of known length against the trunk." No number fields.
- DBH: `SegmentedPicker<DbhMethod>` (labels "Girth" / "Photo"). Girth → existing girth field + help. Photo → button. Multi-stem checkbox stays in both.
- Canopy: one `MeasureOnPhotoButton(target: PhotoTarget.canopyNs, label: 'Measure on photo')` under the two fields (the tool offers both axes). Typing in N–S removes `photoMeasures[canopyNs]`; E–W likewise.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('Photo height method shows Measure on photo and opens the tool', ...);
testWidgets('missing canopy photo offers to take it, then opens the tool', ...);
testWidgets('typing canopy N–S drops its photo marks', ...);
  // seed photoMeasures {canopyNs: m}; enter '9' in North–South → map lacks canopyNs, value 9
testWidgets('switching DBH back to girth keeps the girth value', ...);
```

- [ ] **Step 2: Run** `flutter test test/widget/capture_flow_test.dart` — FAIL.
- [ ] **Step 3: Implement** the changes and strings; `flutter gen-l10n`.
- [ ] **Step 4: Run** `flutter test && flutter analyze` — all pass, clean.
- [ ] **Step 5: Manual check on web:** `flutter run -d chrome`, capture a tree, measure height/DBH/canopy on photos; confirm values reach Review with "· photo" / "Photo" labels.
- [ ] **Step 6: Commit** — `git commit -m "Add Measure on photo to the Measure step"`.
