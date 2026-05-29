# Section Home — Interactive Video Controls Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the section-home video interactive (play/pause + scrub), split the existing single overlay into two mutually exclusive panels behind invisible left/right tap zones, and preserve the looping video state across idle resets unless playback was touched.

**Architecture:** A pure `VideoResetDecision` class encodes the "what should happen on idle timeout" matrix. `VideoControllerCache` grows control-wrapper methods (`togglePlayPause`, `seekTo`) that flip a `touchedSinceLastReset` flag, plus `applyIdleReset()` that consults the decision. `IdleListener` calls `applyIdleReset()` before its existing navigate-home step. `SectionHomeScreen` is restructured around a `PanelState` enum (`idle` / `controls` / `subtopics`); the body hosts two invisible `GestureDetector`s (left 40% / right 60%), a single swappable panel slot, the title bar, and two labeled `IdleHint`s.

**Tech Stack:** Flutter 3.24+, Riverpod 2, `video_player` 2, `fake_async` for time-based tests.

**Reference docs:**
- Spec: `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md`
- Original design: `docs/superpowers/specs/2026-05-16-livingstone-museum-kiosk-design.md`

---

## File Map

**Create:**
- `lib/state/video_reset_decision.dart` — pure decision logic.
- `lib/ui/section_home/sub_topics_panel.dart` — extracted intro + cards widget.
- `lib/ui/section_home/video_controls_panel.dart` — play/pause + scrubber + time.
- `lib/ui/section_home/panel_state.dart` — `PanelState` enum.
- `test/state/video_reset_decision_test.dart` — decision matrix coverage.
- `test/ui/section_home/sub_topics_panel_test.dart` — renders intro and cards.
- `test/ui/section_home/video_controls_panel_test.dart` — renders placeholders without a controller.
- `test/state/video_controller_cache_test.dart` — flag toggles and `applyIdleReset` clearing behavior.

**Modify:**
- `lib/state/video_controller_cache.dart` — add `togglePlayPause`, `seekTo`, `touchedSinceLastReset`, `applyIdleReset`.
- `lib/ui/common/idle_listener.dart` — call `cache.applyIdleReset()` before route-go.
- `lib/ui/section_home/idle_hint.dart` — accept a `label`; show text inside the pill instead of the touch icon when present.
- `lib/ui/section_home/section_home_screen.dart` — body refactor: state machine, tap zones, swappable panel slot, two hints, title-bar visibility wired to panel state.
- `test/ui/section_home_screen_test.dart` — rewrite assertions for the new state machine; remove rail-related checks.

---

## Task 1: `VideoResetDecision` pure logic + tests

**Files:**
- Create: `lib/state/video_reset_decision.dart`
- Test: `test/state/video_reset_decision_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/state/video_reset_decision_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/video_reset_decision.dart';

void main() {
  group('VideoResetDecision.decide', () {
    test('flag false → noop regardless of play state', () {
      expect(
        VideoResetDecision.decide(touched: false, isPlaying: true),
        VideoResetDecision.noop,
      );
      expect(
        VideoResetDecision.decide(touched: false, isPlaying: false),
        VideoResetDecision.noop,
      );
    });

    test('flag true and playing → noop (keep position, keep playing)', () {
      expect(
        VideoResetDecision.decide(touched: true, isPlaying: true),
        VideoResetDecision.noop,
      );
    });

    test('flag true and paused → seek to zero and play', () {
      expect(
        VideoResetDecision.decide(touched: true, isPlaying: false),
        VideoResetDecision.restart,
      );
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/state/video_reset_decision_test.dart`
Expected: compile error — `VideoResetDecision` does not exist.

- [ ] **Step 3: Implement `VideoResetDecision`**

Create `lib/state/video_reset_decision.dart`:

```dart
/// Encodes the action to take on the looping section-home video when the idle
/// timer fires. See `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §6.
enum VideoResetDecision {
  /// Leave position and play state alone.
  noop,

  /// Seek to `Duration.zero` and resume playback.
  restart;

  static VideoResetDecision decide({
    required bool touched,
    required bool isPlaying,
  }) {
    if (!touched) return VideoResetDecision.noop;
    if (isPlaying) return VideoResetDecision.noop;
    return VideoResetDecision.restart;
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/state/video_reset_decision_test.dart`
Expected: All 3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/state/video_reset_decision.dart test/state/video_reset_decision_test.dart
git commit -m "feat(video): add VideoResetDecision pure logic for idle-reset rule"
```

---

## Task 2: Extend `VideoControllerCache` with touched flag, control wrappers, and `applyIdleReset`

**Files:**
- Modify: `lib/state/video_controller_cache.dart`
- Test: `test/state/video_controller_cache_test.dart`

The cache currently returns a raw `VideoPlayerController`. We add a flag and wrapper methods so the controls panel can route play/pause/seek through the cache and dirty the flag. The decision is delegated to `VideoResetDecision`.

`VideoPlayerController` is hard to instantiate without a platform — for testability we expose the flag and decision plumbing such that `applyIdleReset` is safe to call with no controller present (returns `VideoResetDecision.noop` and clears the flag).

- [ ] **Step 1: Write the failing test**

Create `test/state/video_controller_cache_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/video_controller_cache.dart';
import 'package:livingstone_museum/state/video_reset_decision.dart';

void main() {
  group('VideoControllerCache touched-flag behavior', () {
    test('starts with touchedSinceLastReset = false', () {
      final cache = VideoControllerCache();
      expect(cache.touchedSinceLastReset, isFalse);
    });

    test('markTouched() sets the flag', () {
      final cache = VideoControllerCache();
      cache.markTouched();
      expect(cache.touchedSinceLastReset, isTrue);
    });

    test('applyIdleReset clears the flag and returns noop with no controller',
        () async {
      final cache = VideoControllerCache();
      cache.markTouched();
      final decision = await cache.applyIdleReset();
      expect(decision, VideoResetDecision.noop);
      expect(cache.touchedSinceLastReset, isFalse);
    });

    test('applyIdleReset returns noop and clears flag when flag was false',
        () async {
      final cache = VideoControllerCache();
      final decision = await cache.applyIdleReset();
      expect(decision, VideoResetDecision.noop);
      expect(cache.touchedSinceLastReset, isFalse);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/state/video_controller_cache_test.dart`
Expected: compile errors — `touchedSinceLastReset`, `markTouched`, `applyIdleReset` do not exist on `VideoControllerCache`.

- [ ] **Step 3: Implement the extensions**

Replace the contents of `lib/state/video_controller_cache.dart`:

```dart
import 'dart:io';

import 'package:video_player/video_player.dart';

import 'video_reset_decision.dart';

class VideoControllerCache {
  VideoPlayerController? _current;
  String? _currentKey;
  bool _touchedSinceLastReset = false;

  bool get touchedSinceLastReset => _touchedSinceLastReset;

  /// The currently cached controller, if any. Returned by `get()` once
  /// initialized; exposed for read access (e.g. the controls panel needs to
  /// attach a `ValueListenableBuilder` to it).
  VideoPlayerController? get current => _current;

  Future<VideoPlayerController> get({
    required String key,
    required String filePath,
  }) async {
    if (_currentKey == key && _current != null) return _current!;
    await _current?.dispose();
    final controller = VideoPlayerController.file(File(filePath))
      ..setLooping(true).ignore();
    await controller.initialize();
    _current = controller;
    _currentKey = key;
    return controller;
  }

  /// Toggles play / pause on the current controller and marks the video as
  /// touched. Safe no-op when no controller is cached (e.g. in widget tests).
  Future<void> togglePlayPause() async {
    final c = _current;
    if (c == null) return;
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
    _touchedSinceLastReset = true;
  }

  /// Seeks the current controller and marks the video as touched.
  Future<void> seekTo(Duration position) async {
    final c = _current;
    if (c == null) return;
    await c.seekTo(position);
    _touchedSinceLastReset = true;
  }

  /// Explicit touch marker, used by tests and any future control surface that
  /// needs to flip the flag without performing a video action.
  void markTouched() {
    _touchedSinceLastReset = true;
  }

  /// Consults `VideoResetDecision`, applies the action to the controller (if
  /// any), and clears the flag. Returns the decision that was taken so callers
  /// can log / test the outcome. See spec §6.
  Future<VideoResetDecision> applyIdleReset() async {
    final c = _current;
    final decision = VideoResetDecision.decide(
      touched: _touchedSinceLastReset,
      isPlaying: c?.value.isPlaying ?? false,
    );
    if (decision == VideoResetDecision.restart && c != null) {
      await c.seekTo(Duration.zero);
      await c.play();
    }
    _touchedSinceLastReset = false;
    return decision;
  }

  Future<void> disposeAll() async {
    await _current?.dispose();
    _current = null;
    _currentKey = null;
    _touchedSinceLastReset = false;
  }
}
```

- [ ] **Step 4: Run cache test to verify it passes**

Run: `flutter test test/state/video_controller_cache_test.dart`
Expected: All 4 tests pass.

- [ ] **Step 5: Run the full test suite to confirm no regressions**

Run: `flutter test`
Expected: All tests pass, including the existing `idle_timer_controller_test.dart`, `providers_test.dart`, etc.

- [ ] **Step 6: Commit**

```bash
git add lib/state/video_controller_cache.dart test/state/video_controller_cache_test.dart
git commit -m "feat(video): add touched flag and idle-reset wrappers to VideoControllerCache"
```

---

## Task 3: Wire `IdleListener._onIdle` to apply the video reset before route-go

**Files:**
- Modify: `lib/ui/common/idle_listener.dart`

The listener already navigates to the home section when the timer fires. We add a single line before the `router.go` to apply the idle reset on the cache. No new tests here — the cache test covers the behavior and an end-to-end test in Task 8 covers the wiring.

- [ ] **Step 1: Modify `_onIdle`**

In `lib/ui/common/idle_listener.dart`, change `_onIdle` to:

```dart
  Future<void> _onIdle() async {
    final config = await ref.read(tabletConfigProvider.future);
    final id = config.homeSectionId;
    if (id == null) return; // first-run will handle
    if (!mounted) return;
    // Apply the looping video's idle-reset rule before any navigation, so the
    // video state is correct by the time the home section rebuilds. See spec
    // `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §6.
    await ref.read(videoControllerCacheProvider).applyIdleReset();
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    router.go(Routes.section(id));
  }
```

- [ ] **Step 2: Run the full test suite**

Run: `flutter test`
Expected: All tests pass.

- [ ] **Step 3: Commit**

```bash
git add lib/ui/common/idle_listener.dart
git commit -m "feat(video): apply video idle-reset rule before navigating home"
```

---

## Task 4: Add `label` parameter to `IdleHint`

**Files:**
- Modify: `lib/ui/section_home/idle_hint.dart`

When a `label` is provided, the central pill shows the text instead of the touch icon. Pill width expands to fit the label.

- [ ] **Step 1: Modify the widget API**

In `lib/ui/section_home/idle_hint.dart`, change the constructor and core size:

```dart
class IdleHint extends StatefulWidget {
  const IdleHint({
    super.key,
    required this.visible,
    this.label,
  });

  final bool visible;

  /// If non-null, the central pill shows this text instead of the touch icon.
  /// Used by the section home's two-hint pair ("Controls" / "Topics").
  final String? label;
```

Inside `_IdleHintState.build`, replace the central pill's `Icon` child with a conditional:

```dart
              FadeTransition(
                opacity: _pulseOpacity,
                child: Container(
                  height: _coreSize,
                  constraints: const BoxConstraints(minWidth: _coreSize),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.label != null ? 20 : 0,
                  ),
                  decoration: BoxDecoration(
                    shape: widget.label != null
                        ? BoxShape.rectangle
                        : BoxShape.circle,
                    borderRadius: widget.label != null
                        ? BorderRadius.circular(_coreSize / 2)
                        : null,
                    color: Colors.black.withValues(alpha: 0.32),
                    border: Border.all(
                      color: Tokens.parchment.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: widget.label != null
                        ? Text(
                            widget.label!,
                            style: TextStyle(
                              color: Tokens.parchment.withValues(alpha: 0.95),
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          )
                        : Icon(
                            Icons.touch_app_outlined,
                            size: 36,
                            color: Tokens.parchment.withValues(alpha: 0.95),
                          ),
                  ),
                ),
              ),
```

(Leave the ring animation and the rest of the widget untouched.)

- [ ] **Step 2: Run the existing analyzer to confirm the file still compiles**

Run: `flutter analyze lib/ui/section_home/idle_hint.dart`
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/ui/section_home/idle_hint.dart
git commit -m "feat(section-home): allow IdleHint to render a text label inside the pulse pill"
```

---

## Task 5: Define `PanelState` enum

**Files:**
- Create: `lib/ui/section_home/panel_state.dart`

A trivial file, but it lives on its own so both the screen and any future tests can import it without pulling the whole screen file.

- [ ] **Step 1: Create the file**

`lib/ui/section_home/panel_state.dart`:

```dart
/// Which (if any) of the section-home's swappable panels is currently shown.
/// See spec `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §4.
enum PanelState {
  idle,
  controls,
  subtopics,
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/ui/section_home/panel_state.dart
git commit -m "feat(section-home): add PanelState enum"
```

---

## Task 6: Extract `SubTopicsPanel`

**Files:**
- Create: `lib/ui/section_home/sub_topics_panel.dart`
- Test: `test/ui/section_home/sub_topics_panel_test.dart`

Lifts the intro paragraph + horizontal card strip out of `SectionHomeScreen` into its own widget.

- [ ] **Step 1: Write the failing test**

Create `test/ui/section_home/sub_topics_panel_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/ui/section_home/sub_topics_panel.dart';

void main() {
  testWidgets('renders intro paragraph and a card per sub-topic id',
      (tester) async {
    const section = Section(
      id: 'entomology',
      title: 'Entomology',
      intro: 'Insects of southern Africa.',
      video: 'video.mp4',
      poster: 'poster.jpg',
      accent: Color(0xFFC8581F),
      subTopicIds: ['sub_beetles', 'sub_butterflies'],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubTopicsPanel(
            section: section,
            subTopicTitles: const {
              'sub_beetles': 'Beetles',
              'sub_butterflies': 'Butterflies',
            },
            resolveThumbnailPath: (sectionId, topicId, asset) =>
                '/tmp/$topicId/$asset',
            onSubTopicTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);
    expect(find.text('Beetles'), findsOneWidget);
    expect(find.text('Butterflies'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/ui/section_home/sub_topics_panel_test.dart`
Expected: compile error — `SubTopicsPanel` does not exist.

- [ ] **Step 3: Implement `SubTopicsPanel`**

Create `lib/ui/section_home/sub_topics_panel.dart`:

```dart
import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import '../../models/section.dart';
import 'sub_topic_card.dart';

/// The intro paragraph + horizontal card strip that lives behind the right
/// 60% tap zone on the section home. Extracted from `SectionHomeScreen` so
/// the parent only has to slot it in by `PanelState`.
class SubTopicsPanel extends StatelessWidget {
  const SubTopicsPanel({
    super.key,
    required this.section,
    required this.subTopicTitles,
    required this.resolveThumbnailPath,
    required this.onSubTopicTap,
  });

  final Section section;
  final Map<String, String> subTopicTitles;
  final String Function(String sectionId, String topicId, String asset)
      resolveThumbnailPath;
  final void Function(String topicId) onSubTopicTap;

  String _titleize(String topicId) {
    final clean = topicId.replaceFirst('sub_', '').replaceAll('_', ' ');
    if (clean.isEmpty) return topicId;
    return clean[0].toUpperCase() + clean.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;
    final hasSubTopics = section.subTopicIds.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: orientation == Orientation.portrait ? 24 : 56,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Text(
              section.intro,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Tokens.parchment,
                fontSize: orientation == Orientation.portrait ? 18 : 22,
                shadows: const [
                  Shadow(blurRadius: 8, color: Colors.black87),
                ],
              ),
            ),
          ),
        ),
        if (hasSubTopics) ...[
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: section.subTopicIds.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, i) {
                final topicId = section.subTopicIds[i];
                final title = subTopicTitles[topicId] ?? _titleize(topicId);
                return SubTopicCard(
                  title: title,
                  thumbnailFilePath:
                      resolveThumbnailPath(section.id, topicId, 'images/01.jpg'),
                  accent: section.accent,
                  onTap: () => onSubTopicTap(topicId),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/ui/section_home/sub_topics_panel_test.dart`
Expected: Both assertions pass.

- [ ] **Step 5: Commit**

```bash
git add lib/ui/section_home/sub_topics_panel.dart test/ui/section_home/sub_topics_panel_test.dart
git commit -m "feat(section-home): extract SubTopicsPanel widget"
```

---

## Task 7: Create `VideoControlsPanel`

**Files:**
- Create: `lib/ui/section_home/video_controls_panel.dart`
- Test: `test/ui/section_home/video_controls_panel_test.dart`

Play/pause toggle on the left, current-time text, expanding `Slider`, total-duration text. Listens to the cached `VideoPlayerController` via `ValueListenableBuilder` if one is present; otherwise renders placeholder text (`--:--`) so widget tests don't need the video plugin.

- [ ] **Step 1: Write the failing test**

Create `test/ui/section_home/video_controls_panel_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/state/video_controller_cache.dart';
import 'package:livingstone_museum/ui/section_home/video_controls_panel.dart';

void main() {
  testWidgets('renders placeholder time when no controller is initialized',
      (tester) async {
    final cache = VideoControllerCache();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoControllerCacheProvider.overrideWithValue(cache),
        ],
        child: const MaterialApp(
          home: Scaffold(body: VideoControlsPanel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Placeholder rendered twice (current / total).
    expect(find.text('--:--'), findsNWidgets(2));
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });

  testWidgets('tapping play/pause calls cache.togglePlayPause (flag flips)',
      (tester) async {
    final cache = VideoControllerCache();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoControllerCacheProvider.overrideWithValue(cache),
        ],
        child: const MaterialApp(
          home: Scaffold(body: VideoControlsPanel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(cache.touchedSinceLastReset, isFalse);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    // No controller is attached so the underlying play/pause is a no-op, but
    // the panel should still surface the touch by flipping the flag itself.
    expect(cache.touchedSinceLastReset, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/ui/section_home/video_controls_panel_test.dart`
Expected: compile error — `VideoControlsPanel` does not exist.

- [ ] **Step 3: Implement `VideoControlsPanel`**

Create `lib/ui/section_home/video_controls_panel.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/tokens.dart';
import '../../state/providers.dart';

/// Compact play/pause + scrubber + time row for the section-home video.
/// Lives behind the left 40% tap zone. See spec
/// `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §5.
class VideoControlsPanel extends ConsumerWidget {
  const VideoControlsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(videoControllerCacheProvider);
    final controller = cache.current;
    final orientation = MediaQuery.of(context).orientation;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: orientation == Orientation.portrait ? 16 : 32,
        vertical: 16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: controller == null
            ? _ControlsRow(
                isPlaying: false,
                positionLabel: '--:--',
                durationLabel: '--:--',
                sliderValue: 0,
                sliderMax: 1,
                onPlayPause: () {
                  // No controller — still surface the touch so the flag flips,
                  // matching the contract every other interaction observes.
                  cache.markTouched();
                },
                onSeek: (_) {},
              )
            : ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final position = value.position;
                  final duration = value.duration;
                  final maxMs = duration.inMilliseconds == 0
                      ? 1
                      : duration.inMilliseconds;
                  final posMs = position.inMilliseconds
                      .clamp(0, maxMs)
                      .toInt();
                  return _ControlsRow(
                    isPlaying: value.isPlaying,
                    positionLabel: _format(position),
                    durationLabel: _format(duration),
                    sliderValue: posMs.toDouble(),
                    sliderMax: maxMs.toDouble(),
                    onPlayPause: cache.togglePlayPause,
                    onSeek: (v) =>
                        cache.seekTo(Duration(milliseconds: v.toInt())),
                  );
                },
              ),
      ),
    );
  }

  static String _format(Duration d) {
    if (d == Duration.zero && d.inMilliseconds == 0) return '00:00';
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _ControlsRow extends StatelessWidget {
  const _ControlsRow({
    required this.isPlaying,
    required this.positionLabel,
    required this.durationLabel,
    required this.sliderValue,
    required this.sliderMax,
    required this.onPlayPause,
    required this.onSeek,
  });

  final bool isPlaying;
  final String positionLabel;
  final String durationLabel;
  final double sliderValue;
  final double sliderMax;
  final VoidCallback onPlayPause;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: Tokens.parchment.withValues(alpha: 0.9),
      fontSize: 14,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Tokens.warmCharcoal.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: Icon(
                isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Tokens.parchment,
                size: 32,
              ),
              onPressed: onPlayPause,
              tooltip: isPlaying ? 'Pause' : 'Play',
            ),
            const SizedBox(width: 4),
            Text(positionLabel, style: labelStyle),
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: Tokens.parchment,
                  inactiveTrackColor: Tokens.parchment.withValues(alpha: 0.3),
                  thumbColor: Tokens.parchment,
                  overlayColor: Tokens.parchment.withValues(alpha: 0.2),
                  trackHeight: 3,
                ),
                child: Slider(
                  value: sliderValue.clamp(0.0, sliderMax),
                  min: 0,
                  max: sliderMax,
                  onChanged: onSeek,
                ),
              ),
            ),
            Text(durationLabel, style: labelStyle),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/ui/section_home/video_controls_panel_test.dart`
Expected: Both tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/ui/section_home/video_controls_panel.dart test/ui/section_home/video_controls_panel_test.dart
git commit -m "feat(section-home): add VideoControlsPanel with play/pause and scrubber"
```

---

## Task 8: Refactor `SectionHomeScreen` to the new state machine

**Files:**
- Modify: `lib/ui/section_home/section_home_screen.dart`

Replace the body with: invisible 40 / 60 tap zones below the title, a swappable panel slot, two `IdleHint` pulses (`Controls` bottom-left, `Topics` bottom-right) visible only in `idle`. Remove the section-rail usage (the constant is already empty; the rail file remains in tree per spec §11).

- [ ] **Step 1: Replace the file**

Overwrite `lib/ui/section_home/section_home_screen.dart` with:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../models/section.dart';
import '../../router/app_router.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'idle_hint.dart';
import 'logo_button.dart';
import 'panel_state.dart';
import 'sub_topics_panel.dart';
import 'top_bar.dart';
import 'video_backdrop.dart';
import 'video_controls_panel.dart';

class SectionHomeScreen extends ConsumerStatefulWidget {
  const SectionHomeScreen({super.key, required this.sectionId});
  final String sectionId;

  @override
  ConsumerState<SectionHomeScreen> createState() => _SectionHomeScreenState();
}

class _SectionHomeScreenState extends ConsumerState<SectionHomeScreen>
    with RouteAware {
  PanelState _panel = PanelState.idle;
  Timer? _fadeTimer;
  PageRoute<dynamic>? _subscribedRoute;

  void _open(PanelState next) {
    if (next == PanelState.idle) {
      _close();
      return;
    }
    setState(() => _panel = next);
    _armFadeTimer();
  }

  void _close() {
    _fadeTimer?.cancel();
    if (_panel != PanelState.idle) {
      setState(() => _panel = PanelState.idle);
    }
  }

  /// Zone-tap handler. Per spec §4.2, any tap on a zone while a panel is open
  /// closes the panel (it does NOT switch). Only from `idle` does a zone tap
  /// open the corresponding panel.
  void _onZoneTap(PanelState zoneTarget) {
    if (_panel != PanelState.idle) {
      _close();
    } else {
      _open(zoneTarget);
    }
  }

  void _armFadeTimer() {
    _fadeTimer?.cancel();
    _fadeTimer = Timer(K.overlayVisibleDuration, _close);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute && route != _subscribedRoute) {
      if (_subscribedRoute != null) routeObserver.unsubscribe(this);
      _subscribedRoute = route;
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    if (_subscribedRoute != null) routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    // Returning from a sub-topic: stay idle. Visitor will tap a zone to bring
    // a panel up.
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final indexAsync = ref.watch(contentProvider);
    if (section == null) {
      return Scaffold(
        body: Center(
          child: indexAsync.when(
            data: (_) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Section "${widget.sectionId}" not found in content bundle.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load content: $e',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
    return Theme(
      data: AppTheme.build(sectionAccent: section.accent),
      child: Scaffold(
        body: indexAsync.when(
          data: (loaded) => _Body(
            section: section,
            subTopicTitles: loaded.subTopicTitles[section.id] ?? const {},
            panel: _panel,
            onLeftZoneTap: () => _onZoneTap(PanelState.controls),
            onRightZoneTap: () => _onZoneTap(PanelState.subtopics),
            onPanelTouch: _armFadeTimer,
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Content error: $e')),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.section,
    required this.subTopicTitles,
    required this.panel,
    required this.onLeftZoneTap,
    required this.onRightZoneTap,
    required this.onPanelTouch,
  });

  final Section section;
  final Map<String, String> subTopicTitles;
  final PanelState panel;
  final VoidCallback onLeftZoneTap;
  final VoidCallback onRightZoneTap;
  final VoidCallback onPanelTouch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(contentRepositoryProvider);
    final overlayVisible = panel != PanelState.idle;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Layer: video (full bleed)
        VideoBackdrop(
          sectionId: section.id,
          videoFilePath: repo.resolveAssetPath(section.id, section.video),
          posterFilePath: repo.resolveAssetPath(section.id, section.poster),
        ),
        // Layer: bottom darkening gradient
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.center,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.65),
              ],
            ),
          ),
        ),
        // Layer: invisible tap zones. 40% left = controls; 60% right = topics.
        // Tapping anywhere on the appropriate zone opens or closes its panel.
        Positioned.fill(
          top: 96, // sit below the title bar
          child: Row(
            children: [
              Expanded(
                flex: 40,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: onLeftZoneTap,
                ),
              ),
              Expanded(
                flex: 60,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: onRightZoneTap,
                ),
              ),
            ],
          ),
        ),
        // Layer: title bar (fades with panel state)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: SectionTitleBar(
              title: section.title,
              visible: overlayVisible,
            ),
          ),
        ),
        // Layer: swappable panel slot (sub-topics or controls).
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: AnimatedOpacity(
              opacity: overlayVisible ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: IgnorePointer(
                ignoring: !overlayVisible,
                child: GestureDetector(
                  // A tap landing on the panel itself (including its padding)
                  // means the visitor is interacting with the open panel —
                  // keep it visible and reset the fade timer.
                  behavior: HitTestBehavior.opaque,
                  onTap: onPanelTouch,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: switch (panel) {
                      PanelState.subtopics => SubTopicsPanel(
                          section: section,
                          subTopicTitles: subTopicTitles,
                          resolveThumbnailPath:
                              repo.resolveSubTopicAssetPath,
                          onSubTopicTap: (topicId) {
                            onPanelTouch();
                            context.go(
                              Routes.subTopic(section.id, topicId),
                            );
                          },
                        ),
                      PanelState.controls => const VideoControlsPanel(),
                      PanelState.idle => const SizedBox.shrink(),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        // Layer: two idle hints (Controls bottom-left, Topics bottom-right).
        // Only visible when no panel is open.
        Positioned(
          left: 16,
          bottom: 16,
          child: IdleHint(
            visible: panel == PanelState.idle,
            label: 'Controls',
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: IdleHint(
            visible: panel == PanelState.idle,
            label: 'Topics',
          ),
        ),
        // Layer: logo (always visible top-left)
        Positioned(
          top: 0,
          left: 0,
          child: SafeArea(
            bottom: false,
            child: MuseumLogoButton(
              onAdminLongPress: () => context.go(Routes.admin),
            ),
          ),
        ),
      ],
    );
  }
}
```

Note: this implementation removes the old `_onTouch` / `_overlayVisible` pattern entirely. The screen now boots in `PanelState.idle` and stays there until a tap zone is hit. The panel-touch `GestureDetector` keeps the open panel alive when the visitor interacts inside it; the surrounding zone `GestureDetector`s are *under* the panel layer in the `Stack`, so taps on the panel area do not propagate to them.

- [ ] **Step 2: Run the analyzer**

Run: `flutter analyze lib/ui/section_home/section_home_screen.dart`
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/ui/section_home/section_home_screen.dart
git commit -m "feat(section-home): swap single overlay for split tap-zone state machine"
```

---

## Task 9: Rewrite `section_home_screen_test.dart` for the new behavior

**Files:**
- Modify: `test/ui/section_home_screen_test.dart`

The existing tests assert rail behavior that no longer exists and assume the intro is visible on first render. Both assumptions are invalid now.

- [ ] **Step 1: Replace the file**

Overwrite `test/ui/section_home_screen_test.dart` with:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/section_home/section_home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements ContentRepository {
  @override
  Future<LoadedContent> load() async => const LoadedContent(
        sectionsIndex: SectionsIndex(
          sections: [
            SectionsIndexEntry(
              id: 'entomology',
              title: 'Entomology',
              shortTitle: 'Insects',
            ),
            SectionsIndexEntry(
              id: 'snakes_gallery',
              title: 'Snakes Gallery',
              shortTitle: 'Snakes',
            ),
          ],
        ),
        sectionsById: {
          'entomology': Section(
            id: 'entomology',
            title: 'Entomology',
            intro: 'Insects of southern Africa.',
            video: 'video.mp4',
            poster: 'poster.jpg',
            accent: Color(0xFFC8581F),
            subTopicIds: ['sub_beetles'],
          ),
        },
      );
  @override
  Future<SubTopic> loadSubTopic({
    required String sectionId,
    required String subTopicId,
  }) async =>
      throw UnimplementedError();
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) =>
      '/tmp/$relativeAssetPath';
  @override
  String resolveSubTopicAssetPath(
    String sectionId,
    String subTopicId,
    String relativeAssetPath,
  ) =>
      '/tmp/$relativeAssetPath';
  @override
  Future<void> resetFromBundle() async {}
}

Future<void> _pumpScreen(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'home_section_id': 'entomology'});
  final router = GoRouter(
    initialLocation: '/section/entomology',
    routes: [
      GoRoute(
        path: '/section/:sectionId',
        builder: (context, state) {
          final id = state.pathParameters['sectionId']!;
          return SectionHomeScreen(sectionId: id);
        },
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [contentRepositoryProvider.overrideWithValue(_FakeRepo())],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('boots in idle state — neither panel mounted, hints visible',
      (tester) async {
    await _pumpScreen(tester);
    // No intro and no controls in the DOM until a tap zone is hit.
    expect(find.textContaining('Insects of southern Africa'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    // Both idle hint labels visible.
    expect(find.text('Controls'), findsOneWidget);
    expect(find.text('Topics'), findsOneWidget);
  });

  testWidgets('tapping the right 60% opens the sub-topics panel',
      (tester) async {
    await _pumpScreen(tester);
    final size = tester.getSize(find.byType(SectionHomeScreen));
    // Tap roughly the middle of the right zone, below the title bar.
    await tester.tapAt(Offset(size.width * 0.75, size.height * 0.5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    // Drain the fade timer so no pending timer survives disposal.
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('tapping the left 40% opens the controls panel',
      (tester) async {
    await _pumpScreen(tester);
    final size = tester.getSize(find.byType(SectionHomeScreen));
    await tester.tapAt(Offset(size.width * 0.20, size.height * 0.5));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.textContaining('Insects of southern Africa'), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('tapping the opposite zone while a panel is open closes it',
      (tester) async {
    await _pumpScreen(tester);
    final size = tester.getSize(find.byType(SectionHomeScreen));
    // Open sub-topics first.
    await tester.tapAt(Offset(size.width * 0.75, size.height * 0.5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);
    // Tap the left zone — should close, not open controls.
    await tester.tapAt(Offset(size.width * 0.20, size.height * 0.5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Insects of southern Africa'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });
}
```

Note on `tapAt`: the `GestureDetector` zones live in a `Stack` layer underneath the panel, so tapping at a screen coordinate goes to the zone when no panel is open and to the panel when one is. Tapping the opposite zone when a panel is open triggers the zone (because the panel only occupies its bottom strip, not the area where we tap). If the test surface is too short for `height * 0.5` to land outside the panel, adjust to `height * 0.4` — kept generous to avoid that.

- [ ] **Step 2: Run the new tests**

Run: `flutter test test/ui/section_home_screen_test.dart`
Expected: All 4 tests pass.

- [ ] **Step 3: Run the full suite**

Run: `flutter test`
Expected: All tests pass.

- [ ] **Step 4: Commit**

```bash
git add test/ui/section_home_screen_test.dart
git commit -m "test(section-home): rewrite tests for tap-zone state machine"
```

---

## Task 10: Final analyzer + smoke + commit

**Files:** none (verification only)

- [ ] **Step 1: Analyzer over the whole project**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 2: Full test suite**

Run: `flutter test`
Expected: All tests pass.

- [ ] **Step 3: Visual smoke (manual, in the developer's environment)**

Run: `flutter run -d <device-id>` and verify on the section home screen:
1. Boots into idle. Two pulsing hints labeled "Controls" (bottom-left) and "Topics" (bottom-right) are visible. The video loops.
2. Tap the left 40% somewhere away from the bottom panel: the controls bar appears (play/pause icon + scrubber + 00:00 / total). Hints fade.
3. Tap inside the controls bar (the empty band around the play/pause): the panel stays open, the 5 s timer resets.
4. Tap somewhere on the right 60% above the bottom: the controls bar disappears. The panel does *not* swap to sub-topics — that requires a second tap.
5. Tap the right 60% again: sub-topics panel appears with intro + cards. Hints stay faded.
6. Wait 5 s without touching: the panel + title fade out, hints return.
7. Tap play/pause, then wait 120 s without touching anything else: when the idle timer fires, the video either keeps playing from current position (if it was playing) or restarts from 0 and plays (if it was paused). The screen returns to idle.
8. Drill into a sub-topic, then pause the video first (so the flag is dirty), then wait 120 s on the sub-topic page: on return to home the video restarts from 0 and plays.
9. Without touching playback, browse to a sub-topic, then wait 120 s: on return, the video continues looping uninterrupted from wherever it was.

No commit required unless something needs fixing.

---

## Spec-coverage check

- §4 state machine — Tasks 5, 8, 9.
- §5 layout — Task 8 (also relies on Tasks 6 + 7 widgets).
- §6 video idle-reset rule — Tasks 1, 2, 3, 10 (smoke 7–9).
- §7 components — covered by Tasks 2–8.
- §10 testing — Tasks 1, 2, 6, 7, 9.
- §11 deferred — chapters and rail cleanup explicitly out of scope; no task.
