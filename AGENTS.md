# AGENTS.md — Rules and map for AI agents and contributors

CleanCut is a touch-first video editor built with Flutter, **Android only**.
This file is the single instruction file for every agent (`CLAUDE.md` and
`GEMINI.md` only import it). The owner chose these rules: follow them
strictly, and if one blocks you, stop and ask instead of working around it.

**Read before non-trivial changes:** `docs/PLAN.md` (roadmap, feature map,
approved packages) and `docs/DESIGN.md` (UI spec, how each kit frame was
adapted). §13 below says where work currently stands.

---

## 1. Toolchain

- Flutter is pinned with **FVM** (`.fvmrc` → 3.47.9). Always run
  `fvm flutter …` / `fvm dart …`, never a global `flutter`.
- Target platform: **Android only**. Do not add iOS, web, or desktop folders
  or platform checks for them.
- `minSdk = 29` (Android 10). Do not lower it. Scoped storage only — no
  `READ/WRITE_EXTERNAL_STORAGE`; use the Photo Picker / `READ_MEDIA_*` and
  MediaStore.
- Kotlin + Gradle Kotlin DSL (`*.gradle.kts`) only. JVM target 17.
- Gradle on this machine needs
  `JAVA_HOME="C:/Program Files/Android/Android Studio/jbr"`.

### Commands

| Task | Command |
|---|---|
| Code generation | `fvm dart run build_runner build -d` |
| Pigeon (engine) | `fvm dart run pigeon --input pigeons/engine.dart` |
| Pigeon (picker) | `fvm dart run pigeon --input pigeons/media_picker.dart` |
| Format | `fvm dart format .` |
| Analyze | `fvm flutter analyze` (must be **0** issues) |
| Dart tests | `fvm flutter test` |
| Engine JVM tests | `cd android; .\gradlew.bat :app:testDebugUnitTest` |

## 2. Dependencies — ask first

- **Never add, remove, or upgrade a pub package or Gradle dependency without
  explicit approval from the owner.** Propose it with: name, version, why,
  and alternatives considered.
- Packages pre-approved in `docs/PLAN.md` §4 may be added when their phase
  starts, but still mention them in the commit/PR body.
- Current runtime packages: `flutter_riverpod`, `riverpod_annotation`,
  `freezed_annotation`, `json_annotation`, `go_router`, `flutter_svg`,
  `intl`, `path_provider`, `uuid`.

## 3. Codebase map

```
lib/
  main.dart                     # composition root: overrides cross-feature providers
  app/
    app.dart                    # MaterialApp, theme + l10n wiring
    router.dart                 # go_router routes (AppRoutes)
    licenses.dart               # font licenses registration
    theme/app_theme.dart        # ThemeData built from Clipcraft tokens
    l10n/app_en.arb             # ALL user-facing strings (gen/ is generated)
  core/                         # shared, no feature logic
    storage/                    # app_directories, atomic_file
    theme/                      # app_tokens, accent_gradient, timeline_colors
    utils/timecode.dart
    widgets/app_icon.dart       # SVG icon set (assets/icons/*.svg)
  engine/
    media_engine.dart           # Dart wrapper over the native engine
    engine_api.g.dart           # Pigeon output of pigeons/engine.dart
  features/
    media_import/
      domain/media_picker.dart  # MediaPicker interface (pickVisualMedia, pickImage)
      data/platform_media_picker.dart, media_picker_api.g.dart
    projects/
      domain/                   # PURE DART
        model/                  # Project, Clip, tracks, time, canvas, speed_curve,
                                # clip_transform, clip_style, clip_color, clip_effects,
                                # canvas_background, keyframe, animatable, easing,
                                # retiming, crop_editing, transform_editing, mask_editing,
                                # clip_transition, clip_animation
        commands/               # clip_, project_, style_, transition_commands (EditCommands)
        history/                # EditCommand + History (undo/redo, coalescing)
        timeline/               # ruler, scale, snapping, reorder, selection
        project_repository.dart # repository interface
      data/
        project_codec.dart      # JSON + schema migrations
        file_project_repository.dart, autosaver.dart
        composition_mapper.dart # Project → engine CompositionSpec
      presentation/
        home_screen.dart, project_card.dart, rename_dialog.dart, aspect_sheet.dart
        project_providers.dart
        project_session.dart    # open project: apply commands, undo/redo, autosave
        project_screen.dart     # editor screen; binds dock tools to panels
        playback/               # playback_controller, preview_widgets
        editor/
          editor_state.dart     # zoom, selection, OpenToolPanel providers
          tool_dock.dart        # DockTool / ToolPanelKind
          timeline/timeline_view.dart
          overlays/             # crop_overlay, transform_gizmo, mask_overlay
          panels/               # tool_panel (sheet chrome), panel_widgets (shared
                                # tabs, bubbles, slider rows, swatches, value dialog),
                                # speed_panel, speed_scale, curve_widgets,
                                # crop_panel, transform_panel, ratio_panel,
                                # filters_panel, adjust_panel, blur_panel, mask_panel,
                                # transition_panel, animation_panel
    settings/                   # domain/app_settings, data/file_settings_repository,
                                # presentation/settings_screen + providers
pigeons/                        # bridge definitions (source of truth)
  engine.dart, media_picker.dart, voice_recorder.dart
android/app/src/main/kotlin/com/hussainhacko/cleancut/
  MainActivity.kt
  engine/                       # EngineHost, Media3Composer, CompositionPlan,
                                # PreviewPlayer, ClipLook (math), ClipRenderEffect (GL),
                                # AudioEnvelope, AudioEnvelopeProcessor,
                                # Thumbnail*/Waveform*/PeakAccumulator, CacheKeys,
                                # CubeLut, LutLibrary, FilterPreviewGenerator,
                                # EngineApi.g.kt
  media/                        # MediaPicker.kt, MediaPickerApi.g.kt
  voice/                        # VoiceRecorder.kt, VoiceRecorderApi.g.kt
android/app/src/test/kotlin/…/engine/   # JVM unit tests
test/                           # mirrors lib/ (core/, features/<f>/{domain,data,presentation})
  helpers/fakes.dart            # fakes (engine, picker, repositories) + TestEnv
assets/icons/                   # Clipcraft duotone SVGs
assets/fonts/                   # Manrope, JetBrains Mono (+ OFL licenses)
docs/PLAN.md, docs/DESIGN.md
.github/workflows/ci.yml
```

## 4. Architecture rules

- `domain/` must not import `package:flutter`, Riverpod, or any IO. It must
  be unit-testable with `dart test` semantics.
- Features may depend on `core/` and `engine/`, and on another feature's
  `domain/` only — never another feature's `presentation/` or `data/`. When a
  feature needs another feature's implementation (e.g. the platform media
  picker), it declares a provider typed to that feature's `domain/`
  interface, and `lib/main.dart` overrides it with the implementation.
- The **project model is immutable**. All edits go through `EditCommand`s so
  undo/redo always works. No widget mutates the model directly.
  - One-tap edits (presets, swatches, reset, typed values) pass
    `coalesce: false`; drags coalesce and call `session.seal()` on release.
- Times are integer **microseconds** (`int`) — never `double` seconds or
  `Duration` inside the model.
- The native engine is the **single source of truth for pixels**: preview and
  export use the same Media3 composition. Never re-implement an effect in Dart
  for preview only.
- Flutter ↔ Kotlin uses **Pigeon** only — no hand-written `MethodChannel`
  string APIs. Regenerate (§1) and commit the generated files.

### Domain gotchas

- **Speed:** `Clip.speedCurve` replaces `Clip.speed` while set. Never do
  `clip.speed` arithmetic to map time — use `Clip.timelineLengthOf`,
  `sourceOffsetAt`, `timelineOffsetOf`, `averageSpeed`. Curves are up to 10
  points over source progress (0–1), monotone cubic in log-speed space;
  model and engine both use the same **64 constant-speed steps**. Trim
  stretches a curve; split divides it (each half resampled from the original).
- **Schema:** `Project.currentSchemaVersion` is **11** (v2 speed curves, v3
  crop/border/background/keyframes, v4 filter/adjustments, v5 blur/mask,
  v6 main-track transitions, v7 clip animation, v8 text tracks, v9 text
  gradient/strokes/shadows/box, v10 text animation, v11 keyframable volume,
  clip fades, audio keepPitch/muted, mainTrack muted). Any
  format change bumps it with a migration in `project_codec.dart` and a
  migration test.
- Minimum clip length is 0.1 s.

## 5. State management — Riverpod 3

- Riverpod 3 with code generation (`@riverpod` / `riverpod_generator`). No
  `setState` beyond purely local, ephemeral widget state.
- One `Notifier`/`AsyncNotifier` per concern, in the feature's
  `presentation/` folder.
- Use `ref.watch` (not `ref.read`) in `build`. Use `select` for
  high-frequency state (playhead position).
- Playback position updates (≥ 30 Hz) must not rebuild the editor — isolate
  them in small widgets.

## 6. Code style

- Lints: `very_good_analysis`; analyze must report **zero** issues. No
  `// ignore:` without a comment explaining why.
- Format before committing; commit generated `*.g.dart` / `*.freezed.dart`.
- Public Dart APIs in `domain/` and `engine/` need doc comments.
- Kotlin: Android Kotlin style; no `!!` without a comment; coroutines, not
  raw threads.

## 7. Testing & CI

- **Every `domain/` change ships with unit tests** (new behavior and edge
  cases: zero-length clips, splits at boundaries, speed ≠ 1, overlapping
  layers).
- Every tool panel / reusable widget gets a **widget test**.
- Serialization changes need a round-trip test; schema changes need a
  migration + migration test.
- Bug fixes start with a failing test that reproduces the bug.
- Native engine: JVM unit tests for pure logic (composition, mapping);
  instrumented tests optional.
- **Before every commit run locally:** build_runner, format, analyze, test,
  and the Gradle JVM tests when Kotlin changed.
- CI (`.github/workflows/ci.yml`) runs **only on version tags (`v*`)** or a
  manual dispatch — it does not check PRs, so the local checks above are the
  gate. A release tag must have a green CI run.

## 8. Git — Conventional Commits

- `feat:`, `fix:`, `refactor:`, `perf:`, `test:`, `docs:`, `build:`, `ci:`,
  `chore:`, optional scope (`feat(timeline): pinch to zoom`).
- Subject ≤ 72 chars, imperative, no trailing period. Body explains *why*.
- Breaking project-file schema changes use `!` (`feat(model)!: …`) and
  describe the migration.
- Never commit secrets, keystores, `key.properties`, or `local.properties`.
- Small, focused commits that keep the build and tests green. Don't refactor
  unrelated code in the same change. The owner decides when to push and
  open PRs.
- Branch off `main` and open one PR straight into `main` per chunk of work.
  **Don't stack PRs** (base = another feature branch): the owner merges
  quickly, so a stacked PR lands on its base branch instead of `main` (#6
  did, and #7 had to re-send it). The owner merges; merged branches are
  deleted.

## 9. UI rules (details in `docs/DESIGN.md`)

- **The Clipcraft design system (`Clipcraft_cleancut/`, git-ignored, local
  only) is the visual spec for every screen** (replacing the earlier VCLIP
  Figma kit). Keep the **CleanCut** app name and only the screens in
  `docs/PLAN.md` (no Templates/AI/Cloud/Sign-in tabs). Record each
  adaptation in `docs/DESIGN.md`.
- **Editor layouts:** Phone (`< 840dp`) uses **Editor B** (edge-to-edge
  preview behind a floating top bar and rounded bottom timeline/tool sheet);
  Tablet (`≥ 840dp`) uses **Neon Focus** (top bar, large preview + floating
  right Inspector/panel card, PlayRow, full-width timeline, bottom ToolTray).
- Touch targets **≥ 48×48dp**; primary actions in the bottom thumb zone.
- Material 3 styled with Clipcraft tokens, **dark only** (no light theme or
  theme setting; owner decision). Colors only from `ColorScheme` / theme extensions — no
  `Color(0x…)` in widgets.
- Every slider property: drag + tap-to-type + reset-to-default + haptic tick
  at default/snap points. Reuse `panels/panel_widgets.dart`
  (`PanelTabs`, `ValueBubble`, `GradientSliderRow`, `ColorSwatchRow`,
  `showValueDialog`).
- Every destructive or multi-step edit is undoable; no "Are you sure?"
  dialogs for undoable actions.
- The timeline is always **left-to-right**
  (`Directionality(textDirection: TextDirection.ltr)`).

## 10. Internationalization

- No user-facing string literals in widgets: strings go in
  `lib/app/l10n/app_en.arb`, accessed via `AppLocalizations`.
- ICU plurals/placeholders, not concatenation.
- `EdgeInsetsDirectional` / `AlignmentDirectional` so RTL can be added later.

## 11. Performance & media

- Never decode frames or build thumbnails/waveforms on the UI isolate — do it
  natively or in a background isolate, and cache to disk.
- Dispose every controller, subscription, and native handle; release native
  players/textures when the editor closes.
- Export runs in an Android **foreground service** with a progress
  notification.
- Media is referenced by content URI + persisted permission, never copied
  unless the user asks (caches go in the app cache dir).

## 12. Documentation & agent behavior

- Tick `docs/PLAN.md` checkboxes when you finish a plan item; update
  `docs/DESIGN.md` when you change a UI pattern.
- If a requirement is ambiguous (e.g. an effect's exact behavior), ask the
  owner rather than guessing.
- **Multi-agent handoff** (Claude Code and Gemini both work here): leave work
  uncommitted and update §13 with what you did and what's left. The next
  agent reviews it, runs every check, and commits it. Don't redo or undo
  another agent's work without reason; keep §13 short and current.

### Emulator testing (`Medium_Phone_API_37.0`)

- Wake the screen first (`adb shell input keyevent 224`,
  `wm dismiss-keyguard`, `svc power stayon true`) or screenshots are black.
- `uiautomator dump` exposes Flutter semantics labels but fails while video
  plays; delete `/sdcard/ui.xml` first to avoid a stale dump.
- Drive drags/long-presses with `input motionevent DOWN/MOVE/UP` in one
  `adb shell` string, or two-finger gestures with `/system/bin/uinput` JSON
  (virtual multi-touch device, no root required). In Git Bash set
  `MSYS_NO_PATHCONV=1`.
- Test media: `cleancut_test.mp4` (13 s, near-static, sparse keyframes),
  `cleancut_still.png`, and a 2:52 film for visual speed checks.
- The home list is sorted by last edit — re-check which card you open.

---

## 13. Current status (update on every handoff)

| Phase | State | Where |
|---|---|---|
| 0–5 | done | `main` (Phase 5 = PR #10, tag `v0.01`, CI green) |
| Clipcraft UI redesign | done | `main` (PR #13) |
| 6A — filters & adjustments | done | `main` (PR #14) |
| Playhead-past-end fix | done | `main` (PR #15) |
| 6B — blur & mask | done | `main` (PR #16) |
| 6C — transitions | done | `main` (PR #17) |
| Unused code & docs cleanup | done | `main` |
| 7A — overlay layers (PiP photos & videos) | done | `main` (PR #19) |
| 7B — clip animation (In / Out / Combo, Ken Burns) | done | `main` (PR #20) |
| 8A — core text, basic style & Arabic fonts | done | `main` (PR #21) |
| 8B — advanced text style & saved presets | done | `main` (PR #23) |
| 8C — text motion (In / Out / Loop, reveals) | done | `main` (PR #24) |
| 9 — audio (import, extract, mixing, voiceover) | PR open | `feat/phase-9-audio` |

**Phase 9 handoff (Gemini, 2026-12-03, on `feat/phase-9-audio`, uncommitted):**
owner chose a single PR for all of Phase 9, both zero-copy extract paths
(selected timeline video clip + gallery video from Music tool), CapCut-style
0%–200% unified Volume panel (keyframable volume + mute + fade in/out on both
video and audio clips), project-level `MainTrack.muted` speaker toggle,
tap-to-record Voiceover with 3-2-1 countdown + silent preview playback, and
adding `Duplicate` + constant speed (0.1×–10× + Keep pitch) to the audio dock.
Implemented end-to-end: schema v11 (`project_codec.dart` v10→v11 migrates
scalar `volume` on main/overlay/audio clips to `Animatable<double>`, plus
`Clip.fadeInUs`/`fadeOutUs`, `AudioClip.keepPitch`/`muted`, `MainTrack.muted`;
`VolumeLimits.effectiveFades` scales overlapping fades proportionally so trim
or speed changes never invalidate clips); `audio_lookup.dart` +
`audio_commands.dart` (add, extract, trim, move/lane-switch, split, duplicate,
delete, speed, keepPitch, unified `SetClipAudioCommand`, `SetMainTrackMutedCommand`,
and volume keyframe retiming in `clip_commands.dart`/`overlay_commands.dart`);
Pigeon extensions (`media_picker.dart` `pickAudio`/`pickVideo`, `engine.dart`
`AudioEnvelopeSpec`/`AudioTrackSpec`/`setPreviewMuted`, and dedicated
`pigeons/voice_recorder.dart` in `com.hussainhacko.cleancut.voice`); native
Kotlin `AudioEnvelope.kt` + `AudioEnvelopeProcessor.kt` (`BaseAudioProcessor`
using `StreamMetadata.positionOffsetUs`, safe 16-bit/float PCM clamping for
200% boost, combining volume curve + fades + transition crossfades, live-swapped
via `LiveAudioEnvelope`), multi-track audio-only `EditedMediaItemSequence`s
with `setRemoveVideo(true)` in `Media3Composer.kt`, and `VoiceRecorder.kt`
(`RECORD_AUDIO` runtime permission + mono 48 kHz AAC `.m4a` + 20 Hz amplitude
meter); UI in `volume_panel.dart`, `voiceover_panel.dart`, `SpeedPanel`
binding for audio clips, Music bottom sheet, and `timeline_view.dart` (wired
mute-original speaker, audio trim handles, long-press move/lane-switch,
keyframe markers, and live growing recording pill). All checks green:
`fvm dart format .`, `fvm flutter analyze` (0 issues), `fvm flutter test`
(661/661 passed), and `./gradlew :app:testDebugUnitTest` (114/114 passed).
Emulator (`-gpu host`, `Medium_Phone_API_37.0`) passed: v10→v11 migration on
existing project, SAF WAV import + decoded waveform, multi-sequence playback,
Volume panel (audio & video), zero-copy Extract audio, real `RECORD_AUDIO`
permission prompt, 3-2-1 countdown, live voiceover `.m4a` recording with
growing timeline pill extending duration, reload persistence, and zero engine
errors in logcat. Claude review fixes (separate `fix(audio)` commit):
voiceovers stored in `<docs>/voiceovers/` (not the project folder, so
delete/restore and duplicate keep them — orphaned takes are never cleaned
up yet); audio split shaves the 1 µs rounding excess off the second half so
it can't overlap the next clip; `AudioSelection` and open panels follow a
clip onto another lane; Voiceover panel stays open while busy; the mic
starts once the playhead moves and the take goes at that playhead; the
preview is unmuted after any cancel/failure; Extract is blocked on
speed-curved clips; timeline watches only phase/start/elapsed; float PCM is
limited only when boosted; eased volume segments sampled at ≤ 20 Hz, linear
ones by keyframes only. The fixes are not emulator-verified yet (voiceover
timing especially). Overlay split has the same 1 µs rounding pattern
(pre-existing, unfixed).

**Phase 8C handoff (Claude, 2026-12-03, on `feat/phase-8c-text-motion`,
uncommitted):** owner chose CapCut-style presets, character reveals in 8C,
and a smooth right-to-left wipe for Arabic. `TextAnimation` on
`TextClip.animation` (`text_animation.dart`: In/Out `TextTimedMotion`
or a `TextLoopMotion`, exclusive like Combo; schema v10, no-op migration).
Block motions reuse `clipMotionDelta` + Bounce/Pop and go through the
transform samples; Loops (Pulse, Swing, Float, Shake, Flicker, Heartbeat)
sample the whole clip. Reveals (Typewriter, Letter fade, Word by word,
Wipe) map to Pigeon `TextRevealSampleSpec` windows `[lo, hi)` + softness
per frame; Kotlin `TextReveal.kt` (pure, JVM-tested) builds a 16-bit RGBA
order map (graphemes R/G, words B/A) from `Layout.getSelectionPath`,
Arabic lines as one smooth wipe within their order slice; uploaded raw
with `GL_NEAREST`, built lazily per texture; the block wipe uses quad x.
Split keeps In left / Out right / Loop both (the loop restarts at the
split). `SetTextAnimationCommand`, `TextAnimationPanel`,
`ToolPanelKind.textAnimation` (follows text→text, closes otherwise),
accent bars on text pills. Emulator (`-gpu host`) passed: Latin typewriter
steps, Arabic smooth RTL wipe with joins intact + stroke/shadow/box, a
two-line mixed text staying in step, word-by-word, Wipe Out, Pulse loop,
persisted and reloaded, and a short clip whose Typewriter Out starts
before mid-clip shows the full text until the Out (range-edge samples
belong to their own range; the engine skips the map when a window is fully
open and the draw when it is closed). Typed durations accept the rounded
max the dialog shows (the 7B clip panel still rejects it — pre-existing).
Owner kept the line-by-line box reveal and the 7B-style seek to the clip
start for Style/Edit (text may be hidden there by an In). Review fixes
(Gemini): `TextAnimationPanel` uses played durations so trimmed clips and
full-length reveals never deadlock In/Out sliders; `textRevealSamples` emits
an `outStart + 1` sample when different In/Out reveals meet; `buildOrderMap`
sweeps each unique line once and copies identical rows; `orderLinesOf`
centers discrete unit orders at `(i + 0.5) / n`; `TextRenderEffect` resolves
per-line RTL for wrapped Arabic lines, scales odd-sized order maps to exact
UVs, and keeps GLSL `decodeOrder` fp16-safe; `TextLoop.shake` uses 3/2
cycles to avoid 24 fps aliasing. Claude reviewed these (all checks green);
owner rejected Gemini's whole-word Arabic Word by word, so Arabic lines are a
smooth RTL wipe for every reveal again. The GL side of the review fixes is
not yet emulator-verified (`-gpu host`). Commit as `feat(text)!:` with the v9→v10 migration in the body.

**Phase 8B handoff (Claude + Gemini review, 2026-11-29, on
`feat/phase-8b-text-style`):** owner chose built-in + app-wide saved presets,
multiple stacked strokes/shadows, static (non-keyframed) styles, 2-color
linear gradient. `TextStyleSpec` gained `gradient`, `strokes`, `shadows`,
`background` (`text_effects.dart`, sizes as fractions of the font size; max 4
strokes / 4 shadows), schema v9 (no-op migration + test). Presets:
`TextLook` / `TextStylePreset` / `builtInTextPresets`
(`text_style_preset.dart`; a look keeps layout, built-ins keep the font),
`TextPresetRepository` + `withSavedLook` (dedupe, cap 40), stored in
`<docs>/text_presets.json` by `FileTextPresetRepository`,
`savedTextPresetsProvider`. Pigeon `TextStrokeSpec` / `TextShadowSpec` +
gradient/box fields; Kotlin `PlannedTextStyle` effects + symmetric
`effectMarginEm` padding, rasterizer draws box → shadows (blurred stroked
silhouette) → strokes outermost-first → fill/`LinearGradient`, still cached
per style. UI in `text_effect_tabs.dart` + `text_look_preview.dart`. Applying
a preset is one `SetTextStyleCommand`. Emulator (`-gpu host`) passed: stacked
strokes, rounded box + shadow + gradient on Arabic (joins intact), preset
saved, survives restart and applies in another project, playback OK, no
logcat errors. Review fixes (Gemini): `TextLookPreview` paints gradient drop
shadows outside `ShaderMask` with an opaque mask, `_PresetTile` uses
`BoxFit.scaleDown`, gradient looks normalize hidden `colorArgb` for match and
dedupe, `effectMarginEm` uses `2×` blur spread and wraps strokes in the
background box, numeric dialogs reject non-finite input + `SetTextStyleCommand`
validates `style`, `ToolPanel` pins its title/header while scrolling tall tab
bodies, `SavedTextPresets` serializes overlapping mutations and rolls back on
write error, and `_FilterChipButton` / unused helpers removed. All checks green
at commit; owner merges.

**Phase 8A handoff (Gemini, 2026-11-29, on `feat/phase-8a-core-text`):**
owner chose a 3-part Phase 8 split (8A core text + basic style, 8B advanced
style + global presets, 8C text motion), consolidated text dock
(`Back · Edit · Style · Animation · Split · Duplicate · Delete`), global saved
presets (8B), and CapCut-style Latin + Arabic fonts with full Arabic typing.
Implemented end-to-end: 24 bundled SIL OFL fonts (13 Latin + 11 Arabic in
`assets/fonts/`, registered in `pubspec.yaml` & `licenses.dart`), `TextFont`
catalog, `TextClip` / `TextStyleSpec` / `TextTrack` / `PlacedTextClip`
(schema v8 + v7→v8 migration), `text_lookup.dart`, `text_commands.dart`
(add, edit, style, transform/keyframes, trim, move/lane-switch, split,
duplicate, delete), Pigeon `TextTrackSpec` / `TextClipSpec`, composition-wide
Kotlin `TextRenderEffect` (Android `StaticLayout` BiDi/Arabic shaping +
cached premultiplied GL textures + live `LiveTextLayers` swaps with zero
player rebuild inside video duration + trailing blank background padding for
text-only or past-video clips), timeline text lanes (trim handles, long-press
move/lane-switch, keyframes), `TextEditOverlay` (auto-RTL for Arabic),
`TransformGizmo` double-tap to edit, and `TextStylePanel` (`Font | Color |
Spacing`, All/Arabic/Latin filter). Emulator visual check passed on `-gpu host`
(`Medium_Phone_API_37.0`): verified live Latin (`Manrope` / `Anton`) and Arabic
(`Cairo` / `Aref Ruqaa`, full cursive ligatures & RTL) rendering over playing
video, stacked text lanes, drag-to-move, live font/color switching, and
full-width Arabic inline editing. Fixes from the visual pass: explicit `wght`
variation axis (`400`/`700`) on variable fonts in `TextFontLibrary` and font
cards (preventing Android's thin default axis), and mounting `TextEditOverlay`
full-width over the preview region instead of inside the narrow portrait video
box. All checks green at commit; owner merges.

**Phase 7B handoff (Claude, 2026-11-29, PR open from
`feat/phase-7b-clip-animation`):** owner chose a CapCut-style animation
layer instead of baked keyframes. `ClipAnimation` (`clip_animation.dart`:
In / Out `TimedMotion`, or a whole-clip `ComboMotion` incl. Ken Burns, pans,
drift) on `Clip.animation`, schema v7; `SetClipAnimationCommand`; split keeps
In left / Out right / Combo both; In + Out longer than the clip shrink
proportionally. `composition_mapper` applies it to every transform sample
(per-frame samples in active ranges), so no Kotlin/Pigeon change.
`AnimationPanel` on the dock's Animation tool, `Playback.playRange` preset
preview (auto-pause only after a position inside the range, so a stale
pre-seek position can't stop it), and accent bars on animated clip pills.
Emulator (`-gpu host`) passed on a still: slide In starts off-screen, lands
at rest, preview pauses at the end; Ken Burns preview played the clip and
paused at its end. On the sparse-keyframe test video at 2× the first ~0.5 s
after a seek shows a stale frame (decoder catch-up, same with plain Play),
so short In previews on that file look frozen — not an animation bug.
Claude emulator pass (2026-11-29, fresh 1:1 project): Zoom In, Slide-left
Out, Ken Burns, undo/redo and reopen all OK. Fixes from it: the panel keeps
one height in every tab/preset state (48 dp footer), and the Animation panel
stays open and follows a tap on another main/overlay clip (other panels
still close; `OpenToolPanel`). Both emulator-verified, with tests. Also
`MainActivity` turns off the FlutterView's default focus highlight (a green
ring around the whole app after any key input; emulator-verified).
All checks green at commit; owner merges.

**Phase 7A handoff (merged):** implemented overlay (PiP) layers end-to-end on
`feat/phase-7a-overlays` (PR open): Pigeon `OverlayTrackSpec` /
`PlacedClipSpec` / `ClipSpec.muted`, `CompositionPlan` & `Media3Composer`
multi-sequence compositing (overlay sequences frontmost, `ClipRenderEffect`
straight-alpha overlay mode, live look swaps), `overlay_commands.dart` +
`clip_lookup.dart` generalizing all clip/style/effect commands to overlays,
and timeline overlay trim handles, long-press move/lane-switch, keyframe
markers, and preview gizmos (`TransformGizmo` / `CropOverlay` /
`MaskOverlay`). Claude review fixes: an overlay selection
follows its clip across lanes (`TimelineSelection.validIn`), so undoing a lane
move or a speed bump no longer deselects it; overlays paint the canvas
background when nothing is below them (past the main track's end or with an
empty main track); short selected overlay pills stay long-pressable.
Emulator check (2026-11-28) passed for photo overlays: exact colours for
PNG alpha and the opacity slider, lane stacking, a leading gap with a
transition, and the background past the main end (paused and playing).
**Emulator GPU:** this AVD defaulted to SwiftShader (software GL), making
multi-sequence preview ~0.3× real time; launch with `-gpu host` for any
playback check (`adb shell dumpsys SurfaceFlinger | grep GLES`).
**Media3 multi-sequence bug (also on `main`, 6C; 1.11.1 and 1.12.0-rc01):**
during playback a sequence stalls (whole compositor stops) when it enters a
video after a gap or still, and a secondary sequence also when entering a
video after a video. Workaround (owner-approved):
`CompositionPlan.videoEntryTimesUs` + `PreviewPlayer.maybeRestartAtVideoEntry`
rebuild the playing player inside the video (~0.4 s hitch on the host GPU).
Paused rebuild on a layer's last frame before it switches items showed only
the top layer: `CompositionPlan.safePausedStartMs` starts such paused loads
two frames earlier (emulator-verified). Both in `VideoEntryTest`. The
lingering dissolve and the black screen-recording overlay box were
SwiftShader artifacts (gone on the host GPU). Main audio under muted
overlays verified from logs. PLAN boxes stay unticked until a final
playback pass on `-gpu host` (or a device); merge before Phase 7B. Unmuting overlays comes with the Phase 9 Volume tool.

**Phase 5 leftovers:** tactile feel of haptics needs a physical device
(emulator has no vibration motor). Reset on a keyframed property only
resets the playhead's value — owner decided to leave it as is.

**Open items:** Phase 2 physical low-end device check (1080p ≥ 30 fps, seek
< 150 ms); audible keep-pitch check; split/delete/speed for audio clips come
with Phase 9; curve editor shrinks the phone timeline to 80 dp; stills keep
an old curve until a Normal speed is set.

### Owner decisions

- **Speed:** kit Speed frame covering 0.1×–10×, labels
  0.1 · 0.25 · 0.5 · 1 · 2 · 5 · 10× evenly spaced. Curve editor is
  CapCut-style (drag points, Add/Delete at playhead). Presets (speed at
  0/25/50/75/100%): Montage 1·2·0.5·2·1, Hero 1·1·0.25·1·1,
  Bullet 2·0.25·0.25·0.25·2, Flash in 5·2·1·1·1, Flash out 1·1·1·2·5,
  Custom flat.
- **Dock:** Duplicate right after Split; Transform right after Crop.
- **Crop:** mirror, flip, rotate live in the Crop panel. Presets: Free, 1:1,
  9:16, 16:9, 3:4, 4:3, 2:1, 4:5.
- **Canvas background** is a tab of the Ratio panel — no new dock item.
- **Resolution** is chosen in the Phase 10 export sheet, not Phase 5.
- **Overlays (Phase 7A):** newly added overlays start scaled to 50% centered,
  and video overlays default to muted.
- **Motion / Animation (Phase 7B):** CapCut-style animation/motion behavior.
- **Text (Phase 8):** split into 8A (core text + basic style), 8B (advanced
  style + global saved presets), 8C (text motion); consolidated dock
  (`Back · Edit · Style · Animation · Split · Duplicate · Delete`);
  CapCut-style Latin & Arabic SIL OFL fonts with full Arabic/RTL typing.
- **Text motion (Phase 8C):** CapCut-style In / Out / Loop presets;
  character reveals included in 8C; Arabic reveals (Word by word
  included) are a smooth right-to-left wipe across the joined text; a
  multi-line box reveals line by line with its text; Style/Edit seek to
  the clip start like 7B clips.
- **Text style (Phase 8B):** bundled built-in presets + user-saved presets in
  one global (app-level) list; multiple stacked strokes and shadows per text
  (CapCut-style); style values are static per clip (no keyframes); gradient
  fill is 2-color linear with an angle.
- Trim = drag the white handles; reorder = long-press + drag.
