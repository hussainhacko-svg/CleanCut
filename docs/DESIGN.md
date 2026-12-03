# CleanCut — Design Spec

Chosen visual system: **Clipcraft** (local reference in `Clipcraft_cleancut/`, git-ignored; Jetpack Compose prototype + 133 category-colored duotone SVG icons + Manrope & JetBrains Mono variable fonts + adaptive launcher icon). Replaces the earlier VCLIP Figma kit across every screen while keeping the **CleanCut** brand name and only the screens in `PLAN.md` (Projects home, Editor, Settings — no Templates/AI/Cloud/Sign-in tabs).

## 1. Principles

1. **Preview first, tools at the thumb.** Full-bleed preview on phones with a rounded bottom timeline/tool sheet; Neon Focus floating inspector on tablets.
2. **Context, not menus.** The tool tray shows only what applies to the current selection.
3. **Direct manipulation.** Drag clips, pinch the timeline, and manipulate layers directly on the preview with one or two fingers.
4. **Everything undoable.** No confirmation dialogs; undo/redo is always visible.
5. **Exact when needed.** Every slider also accepts a typed value and has a reset.

## 2. Layouts

### Phone — compact (< 840dp), Clipcraft **Editor B**

```
┌──────────────────────────────┐
│ (‹)                 [Export] │  floating top bar (56dp)
│                              │
│          PREVIEW             │  fitted between top bar & sheet (never behind them)
│     (gizmos drawn on top)    │
│╭────────────────────────────╮│  rounded bottom sheet (top radius 22, 340dp)
││            ────            ││  40×4 drag handle pill
││ 00:08/00:24  ↶ (▶) ↷    ⛶ ││  PlayRow: monospace timecode, undo·play·redo, fullscreen
││ ─────────────●─────────────││  ruler (JetBrains Mono) + indigo playhead with dot cap
││ ▓▓▓▓▓▓▓▓▓▓▓▓▓┃▓▓▓▓▓▓▓      ││  main video strip (radius 12) + ⧓ transition markers
││     ░░O░░░   ┃             ││  overlay / audio pill lanes (translucent category fill)
││ ⊕  ♪Music 🎙Voice T Text … ││  ToolTray: duotone category icons + 10sp labels
│╰────────────────────────────╯│
└──────────────────────────────┘
```

When a tool opens, a **tool panel** replaces the tool tray inside the bottom sheet (keeping the timeline at least 80dp tall and preserving its scroll offset; the sheet expands up to 430dp / 62% height). The sheet is 340dp (at most 44% of the height) otherwise. **Adaptation:** Clipcraft draws the preview full-bleed behind the sheet, but its preview is a placeholder; with real video that hid the lower part of the frame and the crop/transform handles, so the preview is fitted into the space between the top bar and the sheet. Header: bold 14sp Manrope title at left, muted `Reset` and `✕` at right, hairline `outlineVariant` top divider.

### Tablet — expanded (≥ 840dp), Clipcraft **Neon Focus**

```
┌──────────────────────────────────────────────┐
│ ‹                                   [Export] │  top bar
├──────────────────────────────┬───────────────┤
│                              │  INSPECTOR /  │  floating right card (300dp,
│           PREVIEW            │  TOOL PANEL   │  radius 14, outlineVariant border)
│         (radius 12)          │               │
├──────────────────────────────┴───────────────┤
│ 00:08 / 00:24       ↶  (▶)  ↷             ⛶  │  PlayRow
├──────────────────────────────────────────────┤
│ ▓▓▓▓▓▓▓▓▓▓●▓▓▓▓▓▓▓▓▓▓▓▓      video           │  full-width Timeline T1
│   ░░O░░   ┃                  overlay         │
│ ≈≈≈≈≈≈≈≈≈≈┃≈≈≈≈≈             audio           │
├──────────────────────────────────────────────┤
│ ⊕  ♪Music  🎙Voice  T Text  ✦Effect  …       │  bottom ToolTray
└──────────────────────────────────────────────┘
```

When no tool panel is open, the floating Inspector card shows the selected clip's name and duration (or a prompt when nothing is selected); opening any tool panel renders it inside the floating card.

## 3. Tool tray content

Horizontally scrolling row (`ToolDock`, height 64dp); items ≥ 60dp wide with 22px category-colored duotone `AppIcon` + 10sp `Manrope` label in `onSurfaceVariant`; leading item is a 38dp circle chip (`primary` for ⊕ Add media, `surfaceContainerHigh` for ‹ Back) with tooltip/semantics.

| State | Dock items |
|---|---|
| Nothing selected | ⊕ Add media · Music · Voice · Text · Effect · Overlay · Ratio |
| Video/photo or overlay clip selected | ‹ Back · Split · Duplicate · Filters · Crop · Transform · Adjust · Blur · Mask · Speed · Animation · Volume · Delete |
| Text selected (Phase 8, consolidated panels) | ‹ Back · Edit · Style · Animation · Split · Duplicate · Delete |
| Audio selected | ‹ Back · Split · Duplicate · Volume · Speed · Delete |

Tools whose phase hasn't shipped show "Coming in a later update." All icons come from the Clipcraft icon pack (`assets/icons/`). Category icons keep their built-in duotone color; the pack's uncategorized grey glyphs (chevrons, close, plus, more, settings, info, sliders) take the ambient icon color so they follow the theme and dim when disabled (`AppIcons.neutral`). On filled buttons every icon is tinted `onPrimary`. **Duplicate** sits right after Split (owner decision).

- **Split** cuts the selected clip at the playhead; with the playhead outside the clip (or within 0.1 s of an edge) a snackbar says to move it. **Delete** removes the clip at once (undoable, no dialog). Both main-track and overlay clips support the full clip tool set; audio clips get theirs in Phase 9.
- **Overlay (Phase 7A):** Tapping `Overlay` opens the Photo Picker (`pickVisualMedia`) and inserts the picked photo or video at the playhead scaled to 50% centered (video overlays default to muted), auto-selecting it with the on-preview `TransformGizmo` frame visible. Overlapping overlays stack onto a new frontmost overlay lane; non-overlapping overlays reuse the lowest free lane. Selected overlay pills support 48dp left/right trim handles (extending stills from either edge; each reaches at most a quarter of the pill inward so short pills stay long-pressable), long-press drag in time and across lanes (with snap + drop-target ghost), and keyframe diamond markers.

### Speed panel

```
┌──────────────────────────────┐
│ Speed               Reset  ✕ │  tool panel header
│              (2×)            │  white value bubble rides over the ruler
│ |'''|'''|'''|'''|'''|'''|    │  tall tick at each label, 3 short between
│ 0.1× 0.25× 0.5× 1× 2× 5× 10× │  labels; the current one bold in the accent gradient
│ Keep pitch              [⏻]  │  video only (not in the kit; owner-approved)
└──────────────────────────────┘
```

- Opens over the dock on phones (the timeline shrinks above it) and in place of the properties panel on tablets; closes with ✕, system back, or when the selection changes.
- Range **0.1×–10×** (owner decision; the kit shows 1/8×–4×). Labels sit at even distances and the speed grows geometrically between them, so 1× is the middle.
- A taller tick under the bubble marks the current value (kit).
- Drag anywhere on the ruler (bubble follows, haptic tick + snap at each label), tap to jump, tap a label (48dp target) to pick that speed, tap the bubble to type an exact value, Reset → 1×. Labels shrink to fit narrow panels (tablet). The speed is applied once, on release, so the preview reloads once; each change is one undo step.
- A **"Normal | Curve"** tab row (kit "Filters" tab style: selected bold in the accent gradient, others muted, 48dp targets) sits under the header. The panel opens on Curve when the clip has a curve. Keep pitch stays below both tabs. On phones the panel leaves the timeline at least 80dp and scrolls inside on short screens.

```
┌──────────────────────────────┐
│ Speed               Reset  ✕ │
│ Normal   Curve               │  tabs
│ [⊘] [~] [∿] [⌄] [⊔] [╲_] [_╱]│  70dp tiles: None, Custom, Montage, Hero,
│ None Custom Montage Hero …   │  Bullet, Flash in, Flash out (shape drawn;
│ Keep pitch              [⏻]  │  selected = white border + bold label + ✎)
└──────────────────────────────┘
```

- **Curve presets** (owner-approved shapes; speed at start/25/50/75/100%): Montage 1·2·0.5·2·1, Hero 1·1·0.25·1·1, Bullet 2·0.25·0.25·0.25·2, Flash in 5·2·1·1·1, Flash out 1·1·1·2·5, Custom flat 1×. Tapping a tile applies it; None returns to the Normal speed. Tapping the selected tile again opens the editor. Reset (Curve tab) restores the preset's shape.
- **Curve editor:** a 150dp graph of speed (10× top, 1× middle, 0.1× bottom, log scale, labelled guides) over the clip, the curve in `primary`, points as white dots (selected: larger, `primary` centre), and a white playhead line. Drag a point up/down (end points) or anywhere between its neighbours (inner points); near 1× it snaps with a haptic tick; the change applies on release (one undo step). Tap a point to select it. The button on the right is **Add point** (adds at the playhead; off when the playhead is outside the clip, on a point, or 10 points exist) or, with an inner point selected, **Delete point**. **‹ Presets** goes back to the tiles.
- The curve follows the clip (owner decision): trimming stretches it, splitting divides it.

### Crop panel

```
┌──────────────────────────────┐
│ Crop                Reset  ✕ │
│ [◁▷] [△▽]               [↻] │  mirror, flip (toggles, faint disc when on) · rotate 90°
│              (30°)           │  value bubble over the rotation ruler
│ |''|''|''|''|''|''|''|''|    │  −180° … 0° (middle) … 180°, tall tick every 45°
│ [⌜⌟] [□] [▯] [▭] [▯] [▭] …  │  presets: Free, 1:1, 9:16, 16:9, 3:4, 4:3, 2:1, 4:5
│ Free 1:1 9:16 16:9 3:4 4:3 … │  selected = white glyph + bold white label
└──────────────────────────────┘
```

- **Presets** (owner decision, replacing the kit's "Fit … 5.8:1" list and its Instagram/TikTok logos): Free, 1:1, 9:16, 16:9, 3:4, 4:3, 2:1, 4:5. A ratio crops the largest centered rectangle of that shape from the clip (the lock steers the on-preview handles); Free keeps the rectangle and drops the lock. Free uses the kit's "Fit" corners glyph.
- **Rotation ruler** works like the speed ruler: drag (applied live, one undo step per drag), tap to jump, tap the bubble to type an exact angle (−180 to 180). It snaps with a haptic tick at multiples of 45°. A constant rotation is stored within ±180° (four quarter turns come back to 0°); a keyframed one keeps the turn nearest its current value, so wrapping never spins the clip the long way between keyframes, and is shown wrapped. A keyframed rotation is edited at the playhead.
- Mirror, flip and rotate 90° each are one undo step. **Reset** restores the whole frame, clears mirror and flip and sets the rotation to 0 — one undo step; disabled when nothing changed.
- **On-preview `CropOverlay`:** while Crop is open, the preview shows the selected clip uncropped and fitted (preserving flip and rotation) with a darkened scrim, 3×3 rule-of-thirds grid, and white L-corner brackets. Corners, edges (48dp touch targets) and interior pan update the crop live in one undo step; closing the panel applies the cropped framing to the preview.

### Transform panel, gizmo & keyframes

- **Transform dock tool** sits right after Crop and opens a four-tab panel (`Fill | Position | Opacity | Border`):
  - **Fill:** Fit, Fill, Stretch tiles (single undo step each).
  - **Position:** X (−200%..200%), Y (−200%..200%), Scale (5%..1000%, non-linear with 100% centered), Rotation (−180°..180° with 45° snaps).
  - **Opacity:** 0%..100%.
  - **Border:** Width, Corners, and circular ARGB color swatches.
- Every slider supports drag with snap haptics, tap-to-type exact value, and **tab-scoped Reset** (restores only the open tab in one undo step).
- **Keyframes:** each animatable row (X, Y, Scale, Rotation, Opacity) carries a 48dp ◇/◆ toggle at the right (muted hollow = constant, bright hollow = animated elsewhere, accent-gradient filled = keyframe at playhead). Timeline main clips show accent-gradient diamond markers along the top edge at every distinct keyframe timestamp, keeping them visible when an open panel shrinks the timeline and clear of the centered trim handles and `⧓` markers.
- **On-preview `TransformGizmo`:** active whenever a main clip is selected and the playhead is on it (except while `CropOverlay` is open, which also hides when the playhead leaves the clip). 1-finger drag moves; 2-finger pinch/twist scales and rotates continuously (unwrapped angle deltas). Magnetic snap guides (canvas center X/Y, rotated bounding-box edges, and 0°/90°/180°/270° with an angle pill) draw in the accent gradient with a haptic tick on snap; each gesture coalesces into one undo step.

### Ratio & Background panel

- **Ratio** dock item opens a two-tab panel (`Ratio | Background`) with tab-scoped Reset:
  - **Ratio:** kit rounded aspect outlines (`Original`, 9:16, 16:9, 1:1, 4:5, 3:4, 4:3).
  - **Background:** Color (swatches), Gradient (presets + angle slider), Blur (presets + strength slider), Image (image-only Photo Picker + blur slider). Resolution moves to the Phase 10 export sheet.

### Blur & Mask panels & `MaskOverlay` (Phase 6B)

- **Blur** dock item opens `BlurPanel`: quick strength presets (25%, 50%, 75%, 100%), a `GradientSliderRow` (0–100%, snap-to-zero haptic, tap-to-type), a keyframe ◇/◆ toggle, and Reset (returns to 0%).
- **Mask** dock item opens `MaskPanel`: horizontal shape strip (`None`, `Linear`, `Mirror`, `Circle`, `Rectangle`, `Heart`, `Star`) with custom vector glyphs, plus `Feather` (0–100%), `Rotation` (−180°..180°, 90° snaps), `Size` (hidden for Linear), `Invert` switch, per-property keyframe ◇/◆ toggles (Feather, Rotation, Size, Position), and Reset (clears mask to None). Switching shapes keeps position, rotation, feather and invert; Heart/Star even out the size, and a closed shape made from Linear/Mirror starts at its default size.
- **On-preview `MaskOverlay`:** active while Mask is open with a shape selected and the playhead is on the clip (opening Mask seeks onto the clip if needed). Draws the exact shape outline plus a secondary feather falloff ring, magnetic center-axis snap guides, 1-finger move/resize/rotate/feather handles (48dp touch targets), and 2-finger pinch/twist with 90° snap angle pills.

### Transition panel & timeline markers (Phase 6C)

- Tapping a `⧓` marker between two main-track clips selects that boundary (`TransitionSelection`), seeks to the transition midpoint, and opens `TransitionPanel`:
  - **Categories (`PanelTabs`):** `Basic` (`None`, `Dissolve`, `Fade black`, `Fade white`, `Circle`), `Slide` (`Left`, `Right`, `Up`, `Down`), `Wipe` (`Left`, `Right`, `Up`, `Down`), and `Zoom` (`Zoom in`, `Zoom out`) with custom vector glyphs.
  - **Duration (`GradientSliderRow`):** `0.1 s` to `min(3.0 s, shorterClip / 2)` (default `0.5 s`, snaps at `0.5 s` and `1.0 s`, tap-to-type exact seconds). Transitions overlap adjacent clips (shortening total timeline duration by the overlap) with automatic equal-power audio crossfade. When the clips are too short for even `0.1 s` (half the shorter clip below `0.1 s`), the boundary plays as a hard cut and the panel says so; the stored transition comes back when a clip grows. A split that would shorten a transition (a piece shorter than twice the overlap) is refused with a snackbar, so a split never changes the project's length.
  - **Apply to all** (when ≥ 3 clips exist; at the end of the category-tabs row so the panel fits the phone sheet without scrolling) copies the active transition (or clears all) across every cut in one undo step; **Reset** removes the transition on the selected boundary.
- **Adaptive `⧓` tap targets:** each marker uses a 48dp tall target whose horizontal reach into each neighbor is full 24dp (48dp total) on clips ≥ 48dp wide and shrinks to 30% on short clips (0dp below 8dp) so short clips stay tappable; markers on a selected clip's own edges yield to trim handles, so while either neighbouring clip is selected its marker shows but can't be tapped (deselect the clip, or tap empty timeline, to reach it). Active transitions tint the `⧓` badge and show an accent overlap bar along the bottom edge of the strip.

### Animation panel (Phase 7B)

No Clipcraft frame covers this panel; it reuses the Transition panel's patterns (owner decision: CapCut-style animation, layered on the clip rather than written as keyframes).

- The dock's **Animation** tool (main-track and overlay clips) opens `AnimationPanel`:
  - **Tabs (`PanelTabs`):** `In` (entrance at the clip start), `Out` (exit at the clip end), `Combo` (whole clip). The panel opens on Combo when the clip has one, otherwise on In (or Out when only Out is set).
  - **Preset strip:** `None` + tiles with vector glyphs. In/Out: Fade, Zoom in, Zoom out, Slide left/right/up/down, Spin. Combo: Ken Burns in/out, Pan left/right/up/down, Drift. Choosing a Combo clears In and Out; choosing In or Out clears the Combo.
  - **Duration (`GradientSliderRow`, In/Out only):** `0.1 s` up to the clip length minus the other phase (default `0.5 s`, haptic snap there, tap-to-type seconds). Combo shows "Plays over the whole clip." instead.
  - Tapping a preset plays that part of the clip once (`Playback.playRange`) and pauses at its end; any play, pause or seek cancels the auto-pause. **Reset** removes the whole animation.
- The animation sits on top of the clip's transform and keyframes (offsets add, scale and opacity multiply) and adapts to the clip length: a trim shorter than In + Out shrinks both proportionally; a split keeps In on the left part, Out on the right, and the Combo on both.
- Timeline: animated clips show thin accent bars along the bottom of the pill where In/Out play, or across the whole pill for a Combo.

### Text & Text style panel (Phase 8A)

- Tapping **Text** in the root dock inserts a 3 s text clip at the playhead on the lowest free text lane (stacking overlapping clips onto a new frontmost text lane above overlays), selects it, and opens `TextEditOverlay` for immediate inline typing.
- **Arabic & BiDi support:** `TextEditOverlay` switches automatically to RTL while typing Arabic text; native rendering uses Android `StaticLayout` (`FIRSTSTRONG_LTR`) with visual Left/Center/Right canvas alignment and suppresses extra letter-spacing on Arabic runs so cursive letter joining never splits.
- **On-preview:** Selected text clips display `TransformGizmo` (1-finger move, 2-finger pinch/rotate, snap guides) and open `TextEditOverlay` on double-tap (or via the `Edit` dock tool).
- **Text style panel (`Style` dock tool, Phase 8A):** `Font` (All / Arabic / Latin filter chips across 24 bundled CapCut-style SIL OFL fonts — 13 Latin, 11 Arabic), `Color` (color swatches + keyframable Opacity slider), and `Spacing` (Bold / Italic / Underline, Left / Center / Right alignment, Size, Letter spacing, Line spacing — each slider with snap haptics, tap-to-type, and tab-scoped Reset). Text motion arrives in 8C.
- **Text style panel, Phase 8B additions:** tabs are now `Font · Presets · Color · Stroke · Shadow · Box · Spacing`. `Color` gains `Solid | Gradient` chips; Gradient shows `Start | End` chips choosing which stop the swatches edit, plus an Angle slider (2-color linear). `Stroke` and `Shadow` stack up to 4 layers each: numbered layer chips (48dp) with `+` (add) and trash (remove selected) buttons; an empty tab shows one full-width "Add …" button. Stroke = swatches + Width; Shadow = swatches + Opacity, Distance, Angle, Blur (swatches keep the layer's opacity). `Box` = add button, then swatches + trash, Opacity, Padding, Radius. Sizes show as % of the font size. `Presets` = a horizontal tile row: Save tile (bookmark icon; disabled once the current look is saved), the user's app-wide saved looks (long-press → bottom sheet "Delete saved style"), then 12 built-in looks. Tiles show an "Aa"/"أب" sample drawn by Flutter (`TextLookPreview`) — panel chrome only, like the font cards; the video is always drawn by the native `TextRenderEffect`. A preset applies the look (fill, strokes, shadows, box, bold/italic/underline, and the font for saved looks) and keeps size, alignment and spacing. Every edit is undoable; Reset clears the open tab's effect. Tall tabs (Shadow, Box, Gradient Color, Spacing) scroll inside the panel body while keeping the title bar and tab strip pinned.
- **Text animation panel (`Animation` dock tool, Phase 8C):** same chrome as the clip Animation panel (shared `AnimationPresetTile`), tabs `In · Out · Loop`. In/Out presets: Fade, Zoom in/out, Slide ×4, Spin, Bounce, Pop, then reveals — Typewriter, Letter fade, Word by word, Wipe (tiles with a text glyph of letter bars). Loop presets: Pulse, Swing, Float, Shake, Flicker, Heartbeat. Footer: In/Out Duration slider (reveals default to 1.0 s, block motions to 0.5 s) or the Loop `Cycle` slider (0.3–3 s, default 1 s); each with tap-to-type and a haptic tick at its default; the panel keeps one height in every state. A preset tap plays its part of the clip once; Loop replaces In/Out. Reveals are drawn by the engine with an order map (no re-shaping): Latin lines step per grapheme or word; any line with Arabic script uses a smooth right-to-left wipe (owner decision), so joined letters never split. The box, strokes and shadows reveal with the nearest letters (a multi-line box uncovers line by line). The panel follows taps between text clips and closes on other selections. Animated text pills show the same accent bars as animated clips.
- **Timeline:** Text lanes sit above overlay lanes in `TimelineColors.text` (`#FF9F43`), showing a snippet of the text with 48 dp trim handles, long-press move/lane-switch with snapping, and keyframe diamond markers.

### Audio, Volume & Voiceover (Phase 9)

- **Add audio (`Music` root dock):** Opens a bottom sheet with two actions — **Audio from device** (`ACTION_OPEN_DOCUMENT` with `audio/*` and persisted read permission) and **Extract from video** (picks a gallery video and attaches its soundtrack zero-copy as an audio clip, showing a snackbar if the video has no audio track). Imported clips place back-to-back at the playhead on the topmost free audio lane (stacking overlaps onto a new lane below) and auto-select.
- **Volume panel (`Volume` dock tool — main video, overlay video, and audio clips):** Unified chrome with `Mute / Unmute` toggle pill, `Extract audio` pill (on video clips without a speed curve — audio clips play at one constant speed, so curved audio would drift: mutes the clip and drops a synced zero-copy audio clip below in one undo step), `Volume` `GradientSliderRow` (`0%–200%` boost, snaps at `0%` and `100%`, tap-to-type, keyframe `◇/◆`), `Fade in` and `Fade out` `GradientSliderRow`s (`0.0 s` to `min(5.0 s, clipDuration)`, snaps at `0.0 s` and `0.5 s`, tap-to-type), and Reset (`100%` constant, unmuted, `0 s` fades). Still images show a brief "Images do not have an audio track." notice. The Volume panel stays open and follows taps between video/audio clips; any panel stays open when its clip only changes lanes (a lane move, its undo, or a speed bump).
- **Audio speed (`Speed` dock tool on audio clips):** Reuses `SpeedPanel` on the Normal tab (`0.1×–10×` ruler + `Keep pitch` switch; Curve tab hidden).
- **Voiceover panel (`Voice` root dock):** Checks/requests `RECORD_AUDIO` runtime permission (with an inline retry button when denied). Tap Record → 3-2-1 countdown (with Cancel) → preview plays silently (`setPreviewMuted(true)`); the mic starts once the playhead moves and the take is placed at that playhead time, so it lines up with the picture despite Media3's start-up delay. It records mono 48 kHz AAC `.m4a` with a 12-bar live mic level meter, `JetBrains Mono` elapsed clock, and a growing crimson recording pill on the audio lane → tap Stop to insert the undoable `Voiceover` audio clip and restore preview audio. The panel stays open while a take counts down or records, whatever is tapped. Recordings are stored in `<docs>/voiceovers/`, outside the project folder, so deleting (and restoring) or duplicating a project keeps them.
- **Timeline audio lanes:** Emerald pills (`TimelineColors.audio`, `#1DD1A1`) with live decoded white waveforms, 48 dp trim handles, long-press move/lane-switch with snapping and drop-target ghost, volume keyframe diamond markers, and dimmed muted state. The speaker icon left of `0 s` on the first audio row toggles project-level `MainTrack.muted` ("Mute original audio", remembering per-clip mute states and applying to newly added main clips).

### Timeline

- Ruler: labels every major step (5 s at the default zoom of 22.8 px/s) in 12px at 50% white, 4 dots between labels. Steps adapt to zoom so labels stay ≥ 90px apart.
- Playhead: a 2px white line fixed in the middle, spanning the lanes only. Dragging the timeline scrubs; within 8px of a clip edge it snaps there with a haptic tick; playback resumes after the drag if it was playing. Two-finger pinch zooms around the playhead.
- Rows, top to bottom: effect · text · overlay lanes (30px pills, radius 18.5, 10px label with a small glyph), the main video strip (60px thumbnails, radius 10, 4px visual gap between clips, ⧓ transition marker on each boundary), audio lanes (orange pills with a white waveform). The "mute original audio" speaker sits left of 0 s on the first audio row.
- Lane colors (`TimelineColors`): effect `#808080`, text `#43418E`, overlay `#D158D9`, audio `#E86F48`.
- Selection: tap a clip to select, tap it again or empty space (or ‹ Back) to deselect. A selected main clip gets a light video-cyan `#36C5F0` wash (28%, thumbnails stay visible), a 2px video-cyan border and 4×14 trim handles in the same color; the other lanes drop to 60% opacity. Pills have a 30% fill in their lane color (58% when selected), an outline and, when selected, handles in their lane color. Selection is UI state (not undoable) and clears when its clip disappears.
- The `⧓` marker opens `TransitionPanel` with an adaptive tap target (full 48×48dp on normal clips, shrinking on short clips so at least 70% of each short clip stays tappable; yields to trim handles when an adjacent clip is selected).
- **Trim:** the selected clip's white handles have 48dp-wide touch targets centred on its edges. Dragging draws the new length live (trimming the start moves the left edge; the gap closes on release, as the main track is magnetic), snaps to the playhead with a haptic tick, stops at the media's ends and at 0.1 s, and is applied on release as one undo step. The preview then seeks to the trimmed edge to show its frame.
- **Reorder:** long-press a main clip to lift it (raised, shadowed, haptic); drag it sideways; a 2dp white line shows where it will land (a haptic tick when that changes); release to drop. A long press without moving changes nothing.

## 4. Gestures

| Where | Gesture | Action |
|---|---|---|
| Timeline | horizontal drag | scrub (playhead fixed, content moves) |
| Timeline | pinch | zoom time scale |
| Clip | tap | select |
| Clip | long-press + drag | reorder / move to another lane |
| Clip edges | drag handles | trim (shows source frame on preview) |
| Preview | 1-finger drag on layer | move |
| Preview | 2-finger pinch/rotate | scale / rotate the selected layer |
| Preview | double-tap text | edit text inline |
| Anywhere | 2-finger tap / 3-finger tap | undo / redo (optional, settings) |

Snapping: clip edges snap to playhead, clip boundaries, and markers. Transforms snap to center, edges, and 0/90/180/270°. Each snap triggers a light haptic.

## 5. Visual language (Clipcraft tokens)

Colors live only in `AppTheme` (`lib/app/theme/app_theme.dart`); shapes and fonts in `AppTokens` (`lib/core/theme/app_tokens.dart`).

| Token | Value | ColorScheme role |
|---|---|---|
| Background | `#16171B` | `surface` |
| Editor canvas backing | `#0F1014` | `surfaceContainerLowest` |
| Sheet / card / tool panel | `#1D1E24` | `surfaceContainer` |
| Elevated surface / chip | `#262730` | `surfaceContainerHigh` |
| Hairline border / divider | `#2E2F39` | `outlineVariant` |
| Muted / disabled | `#6B6F85` | `outline` |
| Secondary text | `#8B8FA3` | `onSurfaceVariant` |
| Primary text | `#E6E6EA` | `onSurface` |
| Primary / Secondary / Tertiary | `#7C8CFF` / `#A35CFF` / `#FF4FD8` | `primary` / `secondary` / `tertiary` |
| Accent gradient | `#7C8CFF → #A35CFF` (135°) | `AccentGradient` |

- **Category / timeline colors (`TimelineColors`):** video `#36C5F0`, audio `#1DD1A1`, text `#FF9F43`, effect `#A35CFF`, overlay `#FF5D73`, music `#5B8CFF`.
- **Type:** **Manrope** (variable, SIL OFL) for all UI text; **JetBrains Mono** (variable, SIL OFL) for timecodes and ruler labels (tabular fixed-width digits).
- **Shapes:** cards and preview frames radius 12; floating tablet inspector radius 14; bottom sheets and phone timeline sheet top radius 22; page gutter 16dp.
- **Icons:** Clipcraft category-colored duotone SVGs in `assets/icons/`. `AppIcon` keeps category colors by default; the uncategorized grey glyphs (`AppIcons.neutral`) take the ambient icon color; pass `color:` to tint on filled buttons or disabled states.
- Touch targets stay ≥ 48dp. The app is **dark only** (owner decision): no light theme and no theme setting.

## 5a. Editor & Full Screen

- **Phone (`Editor B`):** Full-bleed preview behind the floating top bar (`‹` back in a translucent circle, primary `Export` button on right) and a rounded bottom sheet (top radius 22, 340dp default / up to 430dp with a tool panel open).
- **PlayRow:** Monospace timecode on the left, Undo · primary circular Play/Pause · Redo centered, Full screen on the right.
- **Timeline T1:** Fixed centered playhead in `primary` with a 10dp circular cap; rounded main clips (radius 12) highlighted in cyan `#36C5F0` when selected; full-pill overlay/audio clips in 30% translucent category fill (58% + 2px border when selected).
- **Full screen:** Video edge-to-edge on black, translucent close circle top-right, floating dark bar (`surfaceContainer` 90%, radius 14, `outlineVariant` border) with play/pause, JetBrains Mono times, gradient scrub bar, and exit.

## 6. Key components (build as reusable widgets)

- `ToolDock` (Clipcraft `ToolTray`), `ToolPanel`, `PropertiesPanel` (tablet floating Inspector)
- `GradientSliderRow`, `PanelTabs`, `ValueBubble`, `ColorSwatchRow`, `KeyframeToggleButton`
- `TimelineView` (ruler, lanes, clips, playhead, snapping)
- `PreviewView` (Texture + gizmo overlay layer)
- `TransformGizmo`, `CropOverlay`

## 7. Home screen (projects) — Clipcraft **Home A**

```
┌──────────────────────────────┐
│ 🎞 CleanCut                ⚙ │  TopAppBar: film icon + title (phone), settings
│ ┌──────────┐  ┌──────────┐   │
│ │  16:10 ⋯ │  │  16:10 ⋯ │   │  2-col grid (phone) / adaptive grid (tablet)
│ │    01:05 │  │    00:12 │   │  rounded 12dp thumbnail + duration badge + •••
│ └──────────┘  └──────────┘   │
│ Holiday       Summer trip    │  title (bodyLarge SemiBold)
│ 26, Nov, 2026 25, Nov, 2026  │  date (bodySmall onSurfaceVariant)
│                         [+]  │  FAB (phone) / Extended FAB "New project" (tablet)
└──────────────────────────────┘
```

- **New project:** Tap the FAB (the only New project action; the empty state just says "Tap + …") → system Photo Picker → "Canvas size" bottom sheet (drag handle + title + ratio outlines) → project created and opened.
- **Card menu (`•••`):** Rename, Duplicate, Delete (immediate with Undo snackbar).
- **Settings:** a single About card (Open source licenses) on every width; no theme choice since the app is dark only.
