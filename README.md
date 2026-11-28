# CleanCut

> **A touch-first, non-destructive video editor for Android phones and tablets — built with Flutter and a native Kotlin / AndroidX Media3 OpenGL ES engine.**

[![Platform: Android 10+](https://img.shields.io/badge/Platform-Android%2010%2B%20(API%2029)-3DDC84?logo=android&logoColor=white)](android/app/build.gradle.kts)
[![Flutter 3.47.9](https://img.shields.io/badge/Flutter-3.47.9%20(FVM)-02569B?logo=flutter&logoColor=white)](.fvmrc)
[![Media3 1.11.1](https://img.shields.io/badge/AndroidX%20Media3-1.11.1-4285F4?logo=android&logoColor=white)](android/app/build.gradle.kts)
[![State: Riverpod 3](https://img.shields.io/badge/State-Riverpod%203-00B4AB)](pubspec.yaml)
[![Theme: Dark Only](https://img.shields.io/badge/UI-Dark%20Only%20(M3)-16171B)](docs/DESIGN.md)

CleanCut renders **both preview and export from the exact same native Media3 composition** (no Dart-only preview approximations), so what you see while scrubbing is pixel-for-pixel what gets exported.

---

## Current Status & Roadmap

Phases **0–7** and **8A** are complete and merged on `main` (project schema **v8** with automatic `v1 → v8` migrations). See [`docs/PLAN.md`](docs/PLAN.md) for the full feature-to-engine mapping.

| Phase | Scope | Status |
|---|---|---|
| **0 — Foundation** | Android-only Flutter setup (FVM), `very_good_analysis`, CI | Done (`main`) |
| **1 — App Shell & Model** | Immutable project model, `EditCommand` undo/redo, JSON autosave, Home screen | Done (`main`) |
| **2 — Native Engine** | Pigeon bridge, Media3 `CompositionPlayer` → Flutter `Texture`, native thumbnail & waveform caches | Done (`main`) |
| **3 — Editor & Timeline** | Responsive phone/tablet layouts, ruler, pinch zoom, magnetic snapping, contextual dock | Done (`main`) |
| **4 — Basic Editing & Flow** | Trim, split, duplicate, delete, reorder, constant speed (`0.1×–10×`) & 64-step speed curves | Done (`main`) |
| **5 — Transform & Style** | Aspect ratios, crop, transform gizmo, fit modes, backgrounds, borders, opacity, keyframes | Done (`main`) |
| **6 — Filters & Effects** | 12 `.cube` 3D LUTs, 10 color adjustments, Gaussian blur, 6 SDF shape masks, 14 transitions | Done (`main`) |
| **7 — Photos & Layers** | Multi-lane PiP photo/video overlays (7A) & CapCut-style In/Out/Combo clip animations incl. Ken Burns (7B) | Done (`main`) |
| **8A — Core Text & Fonts** | Multi-lane text tracks, Arabic/RTL inline editing, 24 Latin & Arabic SIL OFL fonts, basic styles | Done (`main`) |
| **8B — Advanced Text Style** | Gradient fill, stroke, shadow, background box + corner radius, global saved style presets | Next |
| **8C — Text Motion** | In / Out / Loop text animations (fade, typewriter, slide, pop, bounce, wave, blur-in) with Arabic-safe ligatures | Planned |
| **9 — Audio** | Device audio import, extract audio from video, audio lanes, volume keyframes, fades, voiceover | Planned |
| **10 — Export** | Export sheet (720p/1080p/4K, 24/30/60 fps), foreground service notification, MediaStore save & share | Planned |
| **11 — Polish & Release** | 4K proxy media, TalkBack accessibility pass, onboarding, R8 & release signing | Planned |

---

## Features Implemented Today

### Projects & Persistence
- **Scoped-storage media import:** Pick videos and photos via Android's system Photo Picker (`READ_MEDIA_*` / MediaStore — no legacy external storage permissions). Media is referenced by content URI rather than copied.
- **Project management:** Create projects with canvas aspect presets, rename, duplicate, and delete (immediate with Undo snackbar).
- **Atomic autosave & migrations:** Projects save atomically to versioned JSON files (**schema v8**) with automatic forward migrations from every earlier schema (`v1 → v8`).

### Touch-First Responsive Editor & Timeline
- **Adaptive layouts (dark-only Material 3):**
  - **Phone (`< 840 dp`):** Edge-to-edge preview fitted cleanly above a rounded bottom sheet holding transport controls, timeline, and the contextual tool dock / tool panels.
  - **Tablet (`≥ 840 dp`):** Large preview paired with a floating right-hand Inspector / tool panel card, transport bar, full-width timeline, and bottom tool tray.
- **Timeline:** Left-to-right ruler with zoom-adaptive ticks, fixed center playhead, pinch-to-zoom, magnetic edge snapping with haptics, natively extracted & disk-cached thumbnail strips, and stacked lanes for **text**, **overlays**, **main video**, and **audio**.
- **Non-destructive undo/redo:** Every edit is an immutable `EditCommand` with gesture coalescing (slider drags and preview gestures each become one undo step).
- **Consistent slider controls:** Every numeric property supports live drag, snap-point haptics, tap-to-type exact numeric input, and Reset.

### Basic Editing & Flow (Speed Ramps)
- **Clip operations:** Drag 48 dp edge handles to trim (seeking to the trimmed edge on release), split at playhead (partitioning keyframes and speed curves), duplicate, delete, and long-press drag to reorder.
- **Constant speed:** `0.1×–10×` geometric ruler with `Keep pitch` toggle (`SonicAudioProcessor` / Media3 `SpeedParameters`).
- **Speed curves (Flow):** CapCut-style curve editor (up to 10 draggable points in log-speed space, monotone cubic interpolation evaluated identically as **64 constant-speed steps** in Dart and Kotlin) with built-in presets: **Montage**, **Hero**, **Bullet**, **Flash in**, **Flash out**, and **Custom**.

### Transform, Crop, Canvas & Keyframes
- **On-preview `TransformGizmo`:** 1-finger drag to position, 2-finger pinch/twist to scale & rotate continuously, with magnetic center/edge/90° snap guides, angle pills, and haptic ticks.
- **Crop (`CropOverlay`):** Live on-preview crop handles with aspect presets (`Free`, `1:1`, `9:16`, `16:9`, `3:4`, `4:3`, `2:1`, `4:5`), mirror, flip, 90° quick-rotate, and fine rotation ruler (`−180°..180°`).
- **Canvas & styling:** Canvas aspect ratios (`Original`, `9:16`, `16:9`, `1:1`, `4:5`, `3:4`, `4:3`), fill modes (`Fit`, `Fill`, `Stretch`), clip borders (width, corner radius, color), opacity, and canvas backgrounds (**Solid color**, **Linear gradient**, **Blurred source**, or **Image**).
- **Keyframes:** Per-property ◇/◆ keyframe toggles (`position`, `scale`, `rotation`, `opacity`, `blur`, and mask parameters) with eased interpolation and diamond markers along timeline clips.

### Filters, Adjustments, Blur, Masks & Transitions
- **12 bundled 3D LUT filters (`.cube`):** Cinematic, Film, Vivid, and B&W packs (`film_cinema`, `film_gold`, `film_velvia`, `film_vintage`, `viv_nordic`, `viv_pastel`, `viv_sunset`, `viv_vivid`, `bw_matte`, `bw_noir`, `bw_sepia`, `bw_silver`) with live intensity control and natively rendered preview thumbnails.
- **10 color & tone adjustments:** Exposure, Brightness, Contrast, Saturation, Warmth, Tint, Highlights, Shadows, Sharpen, and Vignette in a custom OpenGL ES shader.
- **Blur & SDF Shape Masks:** Whole-clip separable Gaussian blur (keyframable) and 6 signed-distance-field masks (**Linear**, **Mirror**, **Circle**, **Rectangle**, **Heart**, **Star**) with on-preview `MaskOverlay` handles, feathering, invert, and keyframes.
- **14 Main-Track Transitions:** Basic (`Dissolve`, `Fade black`, `Fade white`, `Circle`), Slide (`Left/Right/Up/Down`), Wipe (`Left/Right/Up/Down`), and Zoom (`Zoom in/out`) rendered via A/B-roll compositing with automatic equal-power audio crossfades, adaptive boundary markers, configurable overlap (`0.1 s–3.0 s`), and **Apply to all**.

### Overlays (PiP) & Clip Animation
- **Multi-lane overlays (Phase 7A):** Add photos and videos as Picture-in-Picture layers (50% centered default, video overlays muted by default) with straight-alpha GPU compositing, automatic lane stacking, trim handles, cross-lane long-press moves, and full access to filters, crop, transform, adjustments, blur, masks, speed, and animations.
- **Clip animation (Phase 7B):** CapCut-style **In**, **Out**, and **Combo** motion presets layered non-destructively over keyframes — including **Fade**, **Zoom in/out**, **Slide L/R/U/D**, **Spin**, **Ken Burns in/out**, **Pan L/R/U/D**, and **Drift** — with one-tap `playRange` preview and timeline accent bands.

### Text Layers & Arabic Typography (Phase 8A)
- **Multi-lane text tracks:** Text pills sit above overlays on the timeline with 48 dp trim handles, long-press time/lane moves, keyframe markers, split, duplicate, and delete.
- **Inline editing & gestures:** Full-width `TextEditOverlay` with automatic **RTL direction switching** for Arabic typing, double-tap on the preview to edit, and `TransformGizmo` drag/pinch/rotate with snap guides.
- **Native OpenGL ES rendering (`TextRenderEffect`):** Composition-wide GPU overlay using Android `StaticLayout` (`FIRSTSTRONG_LTR` BiDi/Arabic shaping, cursive-safe Arabic letter-spacing, explicit variable-font `wght` 400/700, cached premultiplied GL textures) with live updates and **zero player rebuilds** while typing, styling, or dragging.
- **`TextStylePanel`:** `Font` (`All | Arabic | Latin` filters), `Color` (swatches + keyframable Opacity), and `Spacing` (Bold / Italic / Underline, Left / Center / Right alignment, Size, Letter spacing, Line spacing).
- **24 bundled CapCut-style SIL OFL fonts** (all licenses registered in-app):
  - **Latin (13):** Manrope, Montserrat, Anton, Bebas Neue, Oswald, Playfair Display, Cinzel, Fredoka, Bangers, Caveat, Pacifico, Dancing Script, JetBrains Mono.
  - **Arabic + Latin (11):** Cairo, Tajawal, IBM Plex Sans Arabic, Changa, Lalezar, El Messiri, Amiri, Aref Ruqaa, Reem Kufi, Marhey, Lemonada.

---

## Architecture

```
┌───────────────────────────────── Flutter (Dart) ─────────────────────────────────┐
│ presentation/  ProjectScreen, TimelineView, ToolDock, Panels, Gizmos/Overlays    │
│       │        Riverpod 3 (@riverpod) — isolated high-frequency playhead select  │
│ domain/        Pure Dart (no Flutter/IO): Project, Tracks, Clips, Keyframes,     │
│                EditCommand + History (undo/redo + coalescing), integer µs times  │
│ data/          ProjectCodec (JSON + v1→v8 migrations), AtomicFile, Autosaver,    │
│                composition_mapper (Project → CompositionSpec)                    │
│ engine/        MediaEngine wrapper + generated Pigeon client                     │
└───────────────────────────────────────┬──────────────────────────────────────────┘
                                 Pigeon │ typed calls & events
┌──────────────────────────────── Kotlin (Android) ────────────────────────────────┐
│ EngineHost     Pigeon HostApi: preview lifecycle, thumbnails, waveforms, LUTs    │
│ CompositionPlan Pure-Kotlin validated timeline & multi-sequence planner (JVM)    │
│ Media3Composer CompositionPlan → Media3 Composition (single & multi-sequence)    │
│ GL Effects     ClipRenderEffect (LUT, adjust, blur, SDF mask, border, trans.),   │
│                TextRenderEffect (StaticLayout BiDi/Arabic + cached GL textures)  │
│ PreviewPlayer  Media3 CompositionPlayer → SurfaceProducer → Flutter Texture      │
└──────────────────────────────────────────────────────────────────────────────────┘
```

### Core Engineering Principles
- **Pure-Dart domain:** `domain/` never imports Flutter, Riverpod, or `dart:io`, keeping every model invariant, timing calculation, and command fast to unit-test.
- **Integer microseconds:** All model timestamps and durations are `int` microseconds (`µs`) to eliminate floating-point drift across trims, splits, and speed curves.
- **Single pixel pipeline:** All rendering lives in Kotlin / Media3 / OpenGL ES so preview and export stay identical.
- **Typed platform bridges only:** Flutter ↔ Kotlin uses [Pigeon](https://pub.dev/packages/pigeon) (`pigeons/engine.dart`, `pigeons/media_picker.dart`) with zero hand-written `MethodChannel` strings.
- **Live look swaps:** Style, transform, filter, mask, transition-type, and text edits swap volatile GPU state in place without tearing down or rebuilding the Media3 player.

---

## Project Layout

```
lib/
  main.dart                     # Composition root (cross-feature provider overrides)
  app/                          # MaterialApp, go_router, Clipcraft theme, ARB l10n, font licenses
  core/                         # Theme tokens, atomic storage, timecode utils, SVG AppIcon
  engine/                       # MediaEngine Dart wrapper + Pigeon generated API
  features/
    media_import/               # Android Photo Picker domain interface + Pigeon implementation
    projects/
      domain/                   # Pure Dart models, EditCommands, History, timeline math
      data/                     # JSON codec + schema migrations, repository, composition mapper
      presentation/             # Home, editor scaffold, timeline, gizmos, overlays, tool panels
    settings/                   # About & open-source licenses screen
pigeons/                        # Source-of-truth Pigeon bridge specs (engine, media_picker)
android/app/src/main/kotlin/com/hussainhacko/cleancut/
  engine/                       # EngineHost, CompositionPlan, Media3Composer, PreviewPlayer,
                                # ClipLook, ClipRenderEffect, TextLook, TextRenderEffect,
                                # CubeLut, LutLibrary, FilterPreviewGenerator, extractors
  media/                        # MediaPicker (Android Photo Picker)
android/app/src/test/kotlin/…/  # Pure-Kotlin JUnit tests for engine planning & math
assets/
  fonts/                        # 24 bundled SIL OFL font families + OFL license texts
  icons/                        # Clipcraft category-colored duotone SVGs
test/                           # Mirrors lib/ (582 Dart unit & widget tests)
docs/                           # PLAN.md (architecture & roadmap), DESIGN.md (UI spec)
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| **UI Framework** | Flutter `3.47.9` (pinned via `.fvmrc`), Dart SDK `^3.13.7`, Material 3 |
| **State & Routing** | `flutter_riverpod` 3 + `riverpod_generator`, `go_router` |
| **Models & Codegen** | `freezed`, `json_serializable`, `build_runner`, `pigeon` |
| **Native Media Engine** | Kotlin, AndroidX Media3 `1.11.1` (`composition`, `transformer`, `effect`, `exoplayer`), OpenGL ES 2.0/3.0, Coroutines |
| **Assets & i18n** | `flutter_svg`, `intl` + ARB localization (`l10n.yaml`), 24 SIL OFL fonts, 12 `.cube` LUTs |
| **Quality & Testing** | `very_good_analysis` (0 issues), `flutter_test`, `mocktail`, JUnit 4 (Kotlin JVM engine tests) |

---

## Getting Started

### Prerequisites
- [FVM](https://fvm.app) (manages the pinned Flutter `3.47.9` SDK)
- Android SDK with **API 29+** (Android 10+)
- **JDK 17** (Android Studio's bundled JBR works; set `JAVA_HOME` when running Gradle directly)

### Setup & Run

```sh
# 1. Install pinned Flutter SDK and fetch dependencies
fvm install
fvm flutter pub get

# 2. Run code generation (Riverpod, Freezed, JSON, l10n)
fvm dart run build_runner build -d
fvm flutter gen-l10n

# 3. Launch on an Android device or emulator
fvm flutter run
```

> **Emulator tip:** Launch Android emulators with hardware OpenGL acceleration (`-gpu host`) when checking multi-sequence playback (overlays/transitions); software SwiftShader renders significantly slower than real time.

### Regeneration Commands

```sh
# After modifying pigeons/engine.dart or pigeons/media_picker.dart
fvm dart run pigeon --input pigeons/engine.dart
fvm dart run pigeon --input pigeons/media_picker.dart

# After modifying @freezed, @JsonSerializable, or @riverpod files
fvm dart run build_runner build -d
```

### Verification Gate

GitHub Actions CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs on version tags (`v*`) and manual dispatch, so run these checks locally before every commit:

```sh
fvm dart format .
fvm flutter analyze                                # must report 0 issues
fvm flutter test                                   # Dart unit & widget tests
cd android && ./gradlew :app:testDebugUnitTest     # Kotlin engine JVM unit tests
```

*(On Windows PowerShell, set `$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'` and run `.\gradlew.bat :app:testDebugUnitTest`.)*

---

## Documentation & Contributing

- [`AGENTS.md`](AGENTS.md) — Contributor & AI agent rules (toolchain, architecture boundaries, testing, Conventional Commits, and current handoff status)
- [`docs/PLAN.md`](docs/PLAN.md) — Detailed feature-to-engine map, architecture, pre-approved dependencies, and phase roadmap
- [`docs/DESIGN.md`](docs/DESIGN.md) — Complete UI specification (phone/tablet layouts, panels, timeline geometry, gestures, and visual tokens)

All bundled fonts are open-source under the **SIL Open Font License (OFL)** — full license texts live in `assets/fonts/OFL-*.txt` and are surfaced in the app's **Settings → Open source licenses** screen.
