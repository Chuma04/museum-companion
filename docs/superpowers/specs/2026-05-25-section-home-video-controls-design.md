# Section Home — Interactive Video Controls & Split Tap Zones

**Date:** 2026-05-25
**Status:** Draft for review
**Supersedes (partially):** Section 4 / Section Home behavior in `2026-05-16-livingstone-museum-kiosk-design.md`

## 1. Purpose

Make the looping section-home video interactive (play/pause + scrub) and split the existing single tap-anywhere overlay into two mutually exclusive panels behind invisible left/right tap zones. The looping idle video keeps its uninterrupted state across the 120-second idle resets unless the visitor actually touched playback. Chapters are out of scope for this round but the right-zone trigger is reserved for a future chapter picker.

## 2. Scope

In scope:
- Two-panel split on the section home: sub-topics panel (today's content) and a new video-controls panel (play/pause + scrubber + time).
- Invisible 40 / 60 horizontal tap-zone partitioning in both portrait and landscape.
- Mutually-exclusive open/close state machine driven by where the visitor touches.
- A `videoTouchedSinceLastReset` flag that controls what the video does when the idle timer fires.
- Two animated "Controls" / "Topics" hint pulses, replacing the single existing `IdleHint`.

Out of scope:
- Chapter markers, the chapter picker, and the right-side chapters trigger.
- Any visible always-on affordance for the new controls beyond the idle hint pulse.
- Removal of the now-dead section-rail code (`SectionRail`, `K.railVisibleForHomeSections`).

## 3. Key design decisions

| Decision | Choice | Rationale |
|---|---|---|
| Trigger surface | Invisible 40 / 60 horizontal tap zones, no visible buttons | Keeps the video chrome-free; matches existing kiosk minimalism |
| Zone-to-panel mapping | Left 40% → controls, right 60% → sub-topics | Sub-topics are the primary nav and get the larger reach; muscle memory holds across orientations |
| Orientation handling | Same left/right split in both portrait and landscape | One mental model for visitors regardless of mount |
| Panel coexistence | Mutually exclusive — opening one closes the other | Avoids stacked UI on a tablet-sized screen |
| Panel switching | Two taps (tap-outside closes, then tap the other zone opens) | Explicit, predictable, no accidental cross-opens |
| Idle dismissal | 5-second no-touch fade (reuses `K.overlayVisibleDuration`) | Re-uses the proven timing visitors already see |
| Video state on idle reset | Preserved unless visitor touched playback (tracked by a flag) | Visitor browsing sub-topics shouldn't disturb the ambient loop; only explicit playback interaction "dirties" it |
| Discoverability | Two animated ripple hints labeled "Controls" / "Topics" | Mirrors existing `IdleHint` pattern; teaches the gesture without permanent chrome |

## 4. Interaction model

### 4.1 States

`idle` / `controls` / `subtopics`. Exactly one of these at any time.

### 4.2 Transition table

| From → | Tap inside open panel | Tap left 40% (outside open panel) | Tap right 60% (outside open panel) | 5s no touch |
|---|---|---|---|---|
| `idle` | n/a | → `controls` | → `subtopics` | stays `idle` |
| `controls` | interact, reset 5s timer | → `idle` | → `idle` | → `idle` |
| `subtopics` | interact, reset 5s timer | → `idle` | → `idle` | → `idle` |

"Tap inside open panel" means a tap whose hit-test target is the panel's bounding rectangle (so non-interactive padding inside the panel still counts as "stay open"). Switching from one panel to the other is two taps by design.

### 4.3 Title bar visibility

The section title bar is visible iff `state != idle`. It fades in/out on the same 400 ms curve as the panels.

### 4.4 Idle hint pulses

Two `IdleHint`-style pulses replace the single existing one:
- Bottom-left, label **"Controls"**
- Bottom-right, label **"Topics"**

Both follow the existing ripple-ring + pulse-pill animation. Each pill is sized to fit its label text plus padding; the two pills share the same size (whichever label is wider sets the size for both) so they read as a matched pair. The pills sit comfortably inside their zones — they must not dominate the 40 / 60 visually. Both pulses are visible iff `state == idle` and fade together when any panel opens. The text label replaces the existing central `Icons.touch_app_outlined` icon (rather than sitting beside it).

## 5. Layout

```
┌─────────────────────────────────────────────────────────────┐
│ [logo]                  ┌────── title ──────┐               │   ← title bar (fades w/ panel)
│                                                             │
│              ┌──── video full-bleed ────┐                   │
│              │   (ambient loop / state) │                   │
│              └──────────────────────────┘                   │
│                                                             │
│  ╔═════════════════ panel band (swaps) ═════════════════╗   │
│  ║  controls panel (when state == controls):            ║   │
│  ║   ▶/⏸   00:14 ─────●──────────────  03:42           ║   │
│  ║                                                       ║   │
│  ║  sub-topics panel (when state == subtopics):         ║   │
│  ║   intro paragraph                                     ║   │
│  ║   [card] [card] [card] [card] →                       ║   │
│  ╚═══════════════════════════════════════════════════════╝   │
│                                                             │
│  ◖Controls◗                                    ◖Topics◗     │   ← idle hints (state == idle only)
│  ◀──── left 40% tap zone ────▶◀──── right 60% tap zone ────▶│
└─────────────────────────────────────────────────────────────┘
```

- Tap zones are invisible — they exist only as `GestureDetector`s on the full-width row below the title.
- Both panels occupy the same vertical band (today's overlay area, ~bottom 35% of the screen). They never co-render; the inactive panel is unmounted (or `Offstage`).
- Sub-topics panel preserves today's content exactly: intro paragraph + horizontal `SubTopicCard` strip.
- Controls panel: leading play/pause `IconButton`, current-time text, expanding `Slider`, total-duration text, all on a warm-charcoal-tinted band with a top-edge gradient fade.

## 6. Video idle-reset rule

A new flag `videoTouchedSinceLastReset` lives next to the section's video controller (in the cache or a sibling provider scoped to the section). Defaults to `false`.

Setters:
- Any play, pause, or seek action coming from the controls panel flips it to `true`.
- The idle-timeout handler clears it back to `false` after applying the rule below.

When the `IdleTimerController` fires (the existing reset that routes the tablet back to its home section):

| Flag | Video state | Action |
|---|---|---|
| `false` | (any) | Leave video untouched. It continues looping naturally. |
| `true` | playing | Leave position and play state alone. (Looks like a normal loop to the next visitor.) |
| `true` | paused | Seek to `Duration.zero` and call `play()`. |

After the action, set the flag to `false`. The rule applies whether the timeout fires from the section home or from a sub-topic page.

## 7. Components

| Component | Change |
|---|---|
| `SectionHomeScreen` | Body refactored to host the new state machine, two tap zones, and two panel slots |
| `SubTopicsPanel` (new, extracted) | Today's intro + cards lifted into its own widget for clarity and testability |
| `VideoControlsPanel` (new) | Play/pause + scrubber + current/total time, listening to the section video controller |
| `VideoControllerCache` | Expose play/pause/seek through methods that flip the touched flag; expose a `ValueListenable` for position + duration + isPlaying |
| `IdleHint` | Add a `label` parameter; replace the central icon with a text label when one is provided |
| `SectionTitleBar` | Visibility prop renamed to reflect "panel open" (no API shape change) |
| Idle reset wiring | The handler that listens to `IdleTimerController` consults the touched flag + video state before routing home |
| Constants | Reuse `K.overlayVisibleDuration` for the 5 s panel fade timer; reuse the existing 400 ms `AnimatedOpacity` duration |

## 8. Data flow

1. `VideoBackdrop` continues to own the video widget tree; the underlying `VideoPlayerController` is owned by `VideoControllerCache` and shared with `VideoControlsPanel` through a Riverpod provider scoped to the section.
2. `VideoControlsPanel` watches a `ValueListenable<VideoPlayerValue>` (or wraps the controller in a `ValueListenableBuilder`) for position, duration, and playing state.
3. User interactions in `VideoControlsPanel` call into the cache's wrapper methods (`togglePlayPause`, `seek`), which in turn flip `videoTouchedSinceLastReset` to `true`.
4. `SectionHomeScreen` owns the `PanelState` enum and the 5-second fade timer. Tap zones drive transitions; tap-inside resets the timer; tap-outside / timeout closes.
5. The idle-reset listener (provider that watches `IdleTimerController`) reads the touched flag and current video state, applies the rule, clears the flag, and then performs the existing route-home behavior.

## 9. Risks

- **Two-tap panel switching may feel sluggish to some visitors.** Accepted in design discussion — explicit close wins over surprise cross-opens.
- **Tap-outside-to-close on a fully-partitioned screen.** Because every pixel below the title belongs to one zone or the other, every "outside" tap is also a "could open the other panel" tap. The chosen rule is close-only on a tap that wasn't on the open panel — switching requires a second tap. Visually clean but worth confirming with a brief on-tablet check during implementation.
- **Touched flag scope.** The flag must persist as long as the video controller does — across navigation in and out of sub-topic pages — so it survives until the idle timeout actually fires. Putting it on the cache (not on the screen state) handles this.
- **Idle hint clutter.** Two pulses are louder than one. The labels and pill sizes need to feel intentional, not noisy. Acceptable trade for discoverability.

## 10. Testing

Widget tests in `test/ui/section_home/`:
- Tapping the left zone from `idle` opens the controls panel; the sub-topics panel is not mounted.
- Tapping the right zone from `idle` opens the sub-topics panel; the controls panel is not mounted.
- Tapping inside the open panel resets the 5-second fade timer (verified by advancing fake time 4.9 s then 0.2 s — panel still open).
- Tapping outside the open panel closes it without opening the other panel.
- Title bar visibility tracks `state != idle`.
- Idle hints visible iff `state == idle`.

Logic tests in `test/state/`:
- Video idle-reset rule across all three matrix cells (flag false; flag true + playing; flag true + paused), asserting position, play state, and flag after the rule applies.
- `videoTouchedSinceLastReset` flips true on play, pause, and seek; stays false otherwise.

## 11. Open / deferred

- Chapter trigger UI (right-zone real estate), chapter data model, and chapter picker.
- Removing the now-dead `SectionRail` + `K.railVisibleForHomeSections` constant. Keep until the chapter feature lands, in case the rail location is repurposed.
- Whether the idle hint should also point visitors at the controls during peak hours, or stay quiet after first interaction of the day.
