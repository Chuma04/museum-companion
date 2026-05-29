# Livingstone Museum Kiosk Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Flutter Android-tablet kiosk app for The Livingstone Museum: 5 location-aware sections, looping section video as the idle/default state, two-level navigation into swipeable sub-topic stories, admin-configurable section identity, fully offline.

**Architecture:** Single-APK Flutter app, Riverpod state, go_router navigation, `video_player` for backdrop video, `animations` for Material 3 shared-axis/fade-through. Content lives in package-scoped external storage (USB-accessible without `MANAGE_EXTERNAL_STORAGE`) with bundled fallback. A one-time Python script extracts content from pptx/docx into the bundled `assets/content/` tree.

**Tech Stack:** Flutter (stable), Dart 3, Android API 28+, Riverpod 2.x, go_router 14.x, video_player 2.9.x, animations 2.0.x, shared_preferences 2.3.x, path_provider 2.1.x. Build-time: Python 3.10+ with python-pptx, python-docx, Pillow.

**Spec:** `docs/superpowers/specs/2026-05-16-livingstone-museum-kiosk-design.md`

---

## File Structure

```
livingstone_museum/                            # Flutter project root (re-uses repo root)
├── pubspec.yaml
├── analysis_options.yaml
├── android/                                   # standard Flutter Android scaffolding
├── assets/
│   ├── content/                               # bundled fallback content (populated by extraction script)
│   ├── fonts/                                 # display + UI fonts
│   └── logo/livingstone_museum_logo.png
├── lib/
│   ├── main.dart                              # entrypoint, ProviderScope
│   ├── app.dart                               # MaterialApp.router + theme
│   ├── core/
│   │   ├── constants.dart                     # default PIN, idle duration, content subdir name
│   │   └── theme/
│   │       ├── tokens.dart                    # color + typography tokens
│   │       └── app_theme.dart                 # ThemeData builder, section-accent override
│   ├── router/
│   │   ├── routes.dart                        # route name + path constants
│   │   └── app_router.dart                    # GoRouter config + first-run gate
│   ├── models/
│   │   ├── section.dart
│   │   ├── sub_topic.dart
│   │   ├── slide.dart
│   │   └── sections_index.dart
│   ├── data/
│   │   ├── tablet_config.dart                 # SharedPreferences wrapper
│   │   └── content_repository.dart            # external dir + bundle fallback + JSON parse
│   ├── state/
│   │   ├── providers.dart                     # tabletConfigProvider, contentProvider, sectionByIdProvider
│   │   ├── idle_timer_controller.dart
│   │   └── video_controller_cache.dart
│   └── ui/
│       ├── common/
│       │   ├── idle_listener.dart             # root Listener that resets timer
│       │   ├── adaptive_layout.dart           # landscape/portrait switch
│       │   └── transitions.dart               # sharedAxisTransition / fadeThroughTransition helpers
│       ├── first_run/
│       │   └── first_run_screen.dart
│       ├── section_home/
│       │   ├── section_home_screen.dart
│       │   ├── video_backdrop.dart
│       │   ├── top_bar.dart
│       │   ├── sub_topic_card.dart
│       │   └── section_rail.dart
│       ├── sub_topic/
│       │   ├── sub_topic_screen.dart
│       │   ├── slide_view.dart
│       │   └── pagination_dots.dart
│       └── admin/
│           ├── admin_screen.dart
│           └── pin_pad.dart
├── scripts/
│   ├── extract_content.py
│   └── requirements.txt
└── test/
    ├── models/section_test.dart
    ├── data/
    │   ├── tablet_config_test.dart
    │   └── content_repository_test.dart
    ├── state/
    │   ├── idle_timer_controller_test.dart
    │   └── video_controller_cache_test.dart
    ├── ui/
    │   ├── first_run_screen_test.dart
    │   ├── section_home_screen_test.dart
    │   ├── sub_topic_screen_test.dart
    │   └── admin_screen_test.dart
    └── integration/visitor_flow_test.dart
```

Each `lib/` subdirectory holds one responsibility; files inside are kept small (one widget or one class per file). Tests mirror the lib tree.

---

## Phase 1 — Foundation

### Task 1: Bootstrap the Flutter project

**Files:**
- Create: `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart` (placeholder), entire `android/` and `ios/` scaffolding via `flutter create`
- Stage but do not commit (user commits manually)

- [ ] **Step 1: Verify Flutter is installed**

```bash
flutter --version
```

Expected: prints a Flutter version (3.24 or newer is fine). If missing, install Flutter SDK before proceeding.

- [ ] **Step 2: Scaffold the project in-place**

```bash
cd /Users/chumamhango/IdeaProjects/Mosi-oa-tunia-museum
flutter create --org zm.org.livingstonemuseum --project-name livingstone_museum --platforms=android --empty .
```

Expected: creates `pubspec.yaml`, `lib/main.dart`, `android/`, `test/widget_test.dart`. The `--empty` flag avoids the counter demo.

- [ ] **Step 3: Replace `pubspec.yaml` with the project's dependency list**

Overwrite `pubspec.yaml`:

```yaml
name: livingstone_museum
description: The Livingstone Museum tablet kiosk.
publish_to: "none"
version: 0.1.0+1

environment:
  sdk: ">=3.4.0 <4.0.0"
  flutter: ">=3.24.0"

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.1
  go_router: ^14.2.7
  video_player: ^2.9.1
  animations: ^2.0.11
  shared_preferences: ^2.3.2
  path_provider: ^2.1.4

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0
  integration_test:
    sdk: flutter

flutter:
  uses-material-design: true
  assets:
    - assets/logo/
    - assets/content/
  fonts:
    - family: Fraunces
      fonts:
        - asset: assets/fonts/Fraunces-Regular.ttf
        - asset: assets/fonts/Fraunces-Bold.ttf
          weight: 700
    - family: Inter
      fonts:
        - asset: assets/fonts/Inter-Regular.ttf
        - asset: assets/fonts/Inter-Medium.ttf
          weight: 500
        - asset: assets/fonts/Inter-Bold.ttf
          weight: 700
```

- [ ] **Step 4: Replace `analysis_options.yaml` with a stricter lint config**

Overwrite `analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    prefer_single_quotes: true
    require_trailing_commas: true
    avoid_print: true
    prefer_const_constructors: true
    prefer_const_literals_to_create_immutables: true
    prefer_final_locals: true
    unawaited_futures: true

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
```

- [ ] **Step 5: Create placeholder asset directories so `flutter pub get` doesn't complain**

```bash
mkdir -p assets/content assets/fonts assets/logo
cp /Users/chumamhango/Documents/Mosi-oa-tunia-presentations/livingstone-museum-logo.png assets/logo/livingstone_museum_logo.png
# placeholder so 'assets/content/' is non-empty (real content lands later)
echo '{"version":1,"sections":[]}' > assets/content/sections.json
```

For fonts: download Fraunces and Inter from Google Fonts manually into `assets/fonts/` before running the app for real. Note this in a comment in `pubspec.yaml`. For now, create empty placeholder files so pub get works:

```bash
touch assets/fonts/Fraunces-Regular.ttf assets/fonts/Fraunces-Bold.ttf
touch assets/fonts/Inter-Regular.ttf assets/fonts/Inter-Medium.ttf assets/fonts/Inter-Bold.ttf
```

- [ ] **Step 6: Resolve dependencies**

```bash
flutter pub get
```

Expected: "Got dependencies!" — no errors.

- [ ] **Step 7: Verify a clean build**

```bash
flutter analyze
flutter test
```

Expected: analyze passes (the default `lib/main.dart` is empty). `flutter test` may fail on the auto-generated `test/widget_test.dart` because we used `--empty`; if so, delete `test/widget_test.dart`:

```bash
rm -f test/widget_test.dart
flutter test
```

Expected: "No tests ran." (we'll add ours).

- [ ] **Step 8: Stage**

```bash
git add pubspec.yaml pubspec.lock analysis_options.yaml lib/ android/ assets/ test/
git status
```

Do not commit — user will commit.

---

### Task 2: Theme tokens

**Files:**
- Create: `lib/core/theme/tokens.dart`, `lib/core/theme/app_theme.dart`
- Test: `test/core/theme/app_theme_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/core/theme/app_theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/core/theme/app_theme.dart';
import 'package:livingstone_museum/core/theme/tokens.dart';

void main() {
  group('AppTheme', () {
    test('base theme uses brick-red primary and parchment surface', () {
      final theme = AppTheme.build();
      expect(theme.colorScheme.primary, equals(Tokens.brickRed));
      expect(theme.colorScheme.surface, equals(Tokens.parchment));
      expect(theme.colorScheme.onSurface, equals(Tokens.warmCharcoal));
    });

    test('per-section accent overrides only the secondary swatch', () {
      const accent = Color(0xFF5A7A2F); // plant-diversity olive
      final theme = AppTheme.build(sectionAccent: accent);
      expect(theme.colorScheme.primary, equals(Tokens.brickRed));
      expect(theme.colorScheme.secondary, equals(accent));
    });

    test('typography uses Fraunces for display and Inter for body', () {
      final theme = AppTheme.build();
      expect(theme.textTheme.displayLarge?.fontFamily, equals('Fraunces'));
      expect(theme.textTheme.bodyLarge?.fontFamily, equals('Inter'));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/core/theme/app_theme_test.dart
```

Expected: FAIL with "Target of URI doesn't exist".

- [ ] **Step 3: Implement tokens**

Create `lib/core/theme/tokens.dart`:

```dart
import 'package:flutter/material.dart';

/// Design tokens derived from the museum's rock-art logo palette.
abstract final class Tokens {
  static const brickRed = Color(0xFFA8312D);
  static const amber = Color(0xFFE8842B);
  static const parchment = Color(0xFFFAF4E8);
  static const parchmentDim = Color(0xFFEAE0CC);
  static const warmCharcoal = Color(0xFF2A2522);
  static const warmCharcoalMuted = Color(0xFF6B5F55);

  /// Per-section secondary accents.
  static const accentDavidLivingstone = Color(0xFF8C5A2B);
  static const accentEntomology = Color(0xFFC8581F);
  static const accentEthnography = brickRed;
  static const accentPlantDiversity = Color(0xFF5A7A2F);
  static const accentSnakesGallery = Color(0xFF7A4A24);

  static const minTouchTarget = 64.0;
  static const screenPadding = 32.0;
  static const cardRadius = 16.0;
}
```

- [ ] **Step 4: Implement AppTheme**

Create `lib/core/theme/app_theme.dart`:

```dart
import 'package:flutter/material.dart';
import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData build({Color? sectionAccent}) {
    final secondary = sectionAccent ?? Tokens.amber;
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Tokens.brickRed,
      onPrimary: Tokens.parchment,
      secondary: secondary,
      onSecondary: Tokens.parchment,
      surface: Tokens.parchment,
      onSurface: Tokens.warmCharcoal,
      surfaceContainerHighest: Tokens.parchmentDim,
      onSurfaceVariant: Tokens.warmCharcoalMuted,
      error: const Color(0xFFB3261E),
      onError: Tokens.parchment,
    );

    final textTheme = const TextTheme(
      displayLarge: TextStyle(fontFamily: 'Fraunces', fontSize: 48, fontWeight: FontWeight.w700, height: 1.1),
      displayMedium: TextStyle(fontFamily: 'Fraunces', fontSize: 36, fontWeight: FontWeight.w700, height: 1.15),
      headlineLarge: TextStyle(fontFamily: 'Fraunces', fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
      titleLarge: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 18, height: 1.4),
      bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 16, height: 1.4),
      labelLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w500),
    ).apply(bodyColor: Tokens.warmCharcoal, displayColor: Tokens.warmCharcoal);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Tokens.parchment,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      cardTheme: CardThemeData(
        color: Tokens.parchment,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.cardRadius)),
      ),
    );
  }
}
```

- [ ] **Step 5: Run tests to verify they pass**

```bash
flutter test test/core/theme/app_theme_test.dart
```

Expected: all 3 tests PASS.

- [ ] **Step 6: Stage**

```bash
git add lib/core/theme/ test/core/theme/
```

---

### Task 3: Constants

**Files:**
- Create: `lib/core/constants.dart`
- No test (constants are trivial)

- [ ] **Step 1: Create the file**

Create `lib/core/constants.dart`:

```dart
abstract final class K {
  /// Subdirectory under the app's external-files dir where content lives.
  static const contentSubdir = 'content';

  /// Default idle timeout. Admin can override.
  static const defaultIdleDuration = Duration(seconds: 120);

  /// Default admin PIN. Museum staff should change on first deploy.
  static const defaultAdminPin = '4321';

  /// How long the top bar stays visible after the last touch before auto-fading.
  static const topBarVisibleDuration = Duration(seconds: 5);

  /// Animation duration for shared-axis / fade-through transitions.
  static const transitionDuration = Duration(milliseconds: 300);

  /// Long-press duration to reveal admin entry.
  static const adminLongPressDuration = Duration(seconds: 3);

  /// All section IDs (must match folder names under content/).
  static const sectionIds = <String>[
    'david_livingstone',
    'entomology',
    'ethnography',
    'plant_diversity',
    'snakes_gallery',
  ];
}
```

- [ ] **Step 2: Run analyze to verify**

```bash
flutter analyze
```

Expected: PASS.

- [ ] **Step 3: Stage**

```bash
git add lib/core/constants.dart
```

---

## Phase 2 — Models

### Task 4: Section, SubTopic, Slide, SectionsIndex models

**Files:**
- Create: `lib/models/section.dart`, `lib/models/sub_topic.dart`, `lib/models/slide.dart`, `lib/models/sections_index.dart`
- Test: `test/models/section_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/models/section_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/slide.dart';

void main() {
  group('SectionsIndex.fromJson', () {
    test('parses a v1 sections.json with 5 sections', () {
      final json = {
        'version': 1,
        'sections': [
          {'id': 'entomology', 'title': 'Entomology', 'shortTitle': 'Insects'},
          {'id': 'plant_diversity', 'title': 'Plant Diversity', 'shortTitle': 'Botany'},
        ],
      };
      final idx = SectionsIndex.fromJson(json);
      expect(idx.sections.length, 2);
      expect(idx.sections.first.id, 'entomology');
      expect(idx.sections.last.shortTitle, 'Botany');
    });

    test('throws FormatException on unsupported version', () {
      final json = {'version': 99, 'sections': <dynamic>[]};
      expect(() => SectionsIndex.fromJson(json), throwsFormatException);
    });
  });

  group('Section.fromJson', () {
    test('parses section.json including subTopics and accent', () {
      final json = {
        'id': 'entomology',
        'title': 'Entomology',
        'intro': 'The insects of southern Africa.',
        'video': 'video.mp4',
        'poster': 'poster.jpg',
        'accent': '#C8581F',
        'subTopics': ['sub_beetles', 'sub_butterflies'],
      };
      final s = Section.fromJson(json);
      expect(s.id, 'entomology');
      expect(s.video, 'video.mp4');
      expect(s.accent, const Color(0xFFC8581F));
      expect(s.subTopicIds, ['sub_beetles', 'sub_butterflies']);
    });
  });

  group('Slide.fromJson', () {
    test('parses a slide entry', () {
      final json = {'image': 'images/01.jpg', 'title': 'Jewel Beetle', 'body': 'Family Buprestidae...'};
      final s = Slide.fromJson(json);
      expect(s.image, 'images/01.jpg');
      expect(s.title, 'Jewel Beetle');
      expect(s.body, 'Family Buprestidae...');
    });

    test('parses a slide with empty body', () {
      final s = Slide.fromJson({'image': 'images/02.jpg', 'title': 'Field Notes', 'body': ''});
      expect(s.body, isEmpty);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/models/section_test.dart
```

Expected: FAIL with "Target of URI doesn't exist".

- [ ] **Step 3: Create `lib/models/slide.dart`**

```dart
class Slide {
  const Slide({required this.image, required this.title, required this.body});

  final String image;
  final String title;
  final String body;

  factory Slide.fromJson(Map<String, dynamic> json) => Slide(
        image: json['image'] as String,
        title: json['title'] as String,
        body: (json['body'] as String?) ?? '',
      );
}
```

- [ ] **Step 4: Create `lib/models/sub_topic.dart`**

```dart
import 'slide.dart';

class SubTopic {
  const SubTopic({
    required this.id,
    required this.title,
    required this.intro,
    required this.slides,
  });

  final String id;
  final String title;
  final String intro;
  final List<Slide> slides;

  factory SubTopic.fromJson({
    required String id,
    required Map<String, dynamic> topicJson,
    required Map<String, dynamic> slidesJson,
  }) =>
      SubTopic(
        id: id,
        title: topicJson['title'] as String,
        intro: (topicJson['intro'] as String?) ?? '',
        slides: (slidesJson['slides'] as List<dynamic>)
            .map((e) => Slide.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}
```

- [ ] **Step 5: Create `lib/models/section.dart`**

```dart
import 'package:flutter/material.dart';

class Section {
  const Section({
    required this.id,
    required this.title,
    required this.intro,
    required this.video,
    required this.poster,
    required this.accent,
    required this.subTopicIds,
  });

  final String id;
  final String title;
  final String intro;
  final String video;
  final String poster;
  final Color accent;
  final List<String> subTopicIds;

  factory Section.fromJson(Map<String, dynamic> json) => Section(
        id: json['id'] as String,
        title: json['title'] as String,
        intro: (json['intro'] as String?) ?? '',
        video: json['video'] as String,
        poster: json['poster'] as String,
        accent: _parseHexColor(json['accent'] as String),
        subTopicIds:
            (json['subTopics'] as List<dynamic>).map((e) => e as String).toList(growable: false),
      );

  static Color _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.parse(cleaned, radix: 16);
    return Color(0xFF000000 | value);
  }
}
```

- [ ] **Step 6: Create `lib/models/sections_index.dart`**

```dart
class SectionsIndexEntry {
  const SectionsIndexEntry({required this.id, required this.title, required this.shortTitle});

  final String id;
  final String title;
  final String shortTitle;

  factory SectionsIndexEntry.fromJson(Map<String, dynamic> json) => SectionsIndexEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        shortTitle: (json['shortTitle'] as String?) ?? json['title'] as String,
      );
}

class SectionsIndex {
  const SectionsIndex({required this.sections});

  final List<SectionsIndexEntry> sections;

  factory SectionsIndex.fromJson(Map<String, dynamic> json) {
    final version = json['version'] as int?;
    if (version != 1) {
      throw FormatException('Unsupported sections.json version: $version');
    }
    return SectionsIndex(
      sections: (json['sections'] as List<dynamic>)
          .map((e) => SectionsIndexEntry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
```

- [ ] **Step 7: Run tests to verify they pass**

```bash
flutter test test/models/section_test.dart
```

Expected: all 5 tests PASS.

- [ ] **Step 8: Stage**

```bash
git add lib/models/ test/models/
```

---

## Phase 3 — Data layer

### Task 5: TabletConfig (SharedPreferences wrapper)

**Files:**
- Create: `lib/data/tablet_config.dart`
- Test: `test/data/tablet_config_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/data/tablet_config_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/tablet_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TabletConfig', () {
    test('homeSectionId is null when never set', () async {
      final config = await TabletConfig.load();
      expect(config.homeSectionId, isNull);
    });

    test('setHomeSectionId persists and is observable on reload', () async {
      final config = await TabletConfig.load();
      await config.setHomeSectionId('entomology');
      expect(config.homeSectionId, 'entomology');

      final reloaded = await TabletConfig.load();
      expect(reloaded.homeSectionId, 'entomology');
    });

    test('idleDuration defaults to 120s, can be overridden', () async {
      final config = await TabletConfig.load();
      expect(config.idleDuration.inSeconds, 120);
      await config.setIdleDurationSeconds(90);
      expect(config.idleDuration.inSeconds, 90);
    });

    test('adminPin defaults to 4321, can be changed', () async {
      final config = await TabletConfig.load();
      expect(config.adminPin, '4321');
      await config.setAdminPin('9876');
      expect(config.adminPin, '9876');
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/data/tablet_config_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement TabletConfig**

Create `lib/data/tablet_config.dart`:

```dart
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class TabletConfig {
  TabletConfig._(this._prefs);

  final SharedPreferences _prefs;

  static const _keyHomeSection = 'home_section_id';
  static const _keyIdleSeconds = 'idle_seconds';
  static const _keyAdminPin = 'admin_pin';

  static Future<TabletConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return TabletConfig._(prefs);
  }

  String? get homeSectionId => _prefs.getString(_keyHomeSection);

  Duration get idleDuration {
    final seconds = _prefs.getInt(_keyIdleSeconds) ?? K.defaultIdleDuration.inSeconds;
    return Duration(seconds: seconds);
  }

  String get adminPin => _prefs.getString(_keyAdminPin) ?? K.defaultAdminPin;

  Future<void> setHomeSectionId(String id) => _prefs.setString(_keyHomeSection, id);

  Future<void> setIdleDurationSeconds(int seconds) => _prefs.setInt(_keyIdleSeconds, seconds);

  Future<void> setAdminPin(String pin) => _prefs.setString(_keyAdminPin, pin);
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/data/tablet_config_test.dart
```

Expected: all 4 tests PASS.

- [ ] **Step 5: Stage**

```bash
git add lib/data/tablet_config.dart test/data/tablet_config_test.dart
```

---

### Task 6: ContentRepository (external-first, bundle fallback)

**Files:**
- Create: `lib/data/content_repository.dart`
- Test: `test/data/content_repository_test.dart`

This is one of the trickier classes. It must:
1. Resolve a content root (external-files dir on Android, a temp dir in tests)
2. If the root has no `sections.json`, seed it from bundled assets
3. Parse `sections.json` and each section's `section.json` lazily

For testability, the class accepts a path resolver and an asset bundle reader as constructor params.

- [ ] **Step 1: Write the failing test**

Create `test/data/content_repository_test.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lm_repo_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  ContentRepository makeRepo({required Map<String, String> bundle}) {
    return ContentRepository(
      resolveRoot: () async => Directory(p.join(tempDir.path, 'content')),
      readBundle: (key) async => bundle[key] ?? (throw FileSystemException('missing asset: $key')),
      listBundle: () async => bundle.keys.toList(),
    );
  }

  group('ContentRepository.load', () {
    test('seeds from bundle when external folder is empty', () async {
      final bundle = {
        'assets/content/sections.json': jsonEncode({
          'version': 1,
          'sections': [
            {'id': 'entomology', 'title': 'Entomology', 'shortTitle': 'Insects'},
          ],
        }),
        'assets/content/entomology/section.json': jsonEncode({
          'id': 'entomology',
          'title': 'Entomology',
          'intro': 'Insects of southern Africa.',
          'video': 'video.mp4',
          'poster': 'poster.jpg',
          'accent': '#C8581F',
          'subTopics': <String>[],
        }),
      };
      final repo = makeRepo(bundle: bundle);
      final result = await repo.load();
      expect(result.sectionsIndex.sections.length, 1);
      expect(result.sectionsById['entomology']?.title, 'Entomology');

      // Verify seeded to disk
      final seededIndex = File(p.join(tempDir.path, 'content', 'sections.json'));
      expect(seededIndex.existsSync(), isTrue);
    });

    test('uses external folder when populated, ignores bundle', () async {
      final root = Directory(p.join(tempDir.path, 'content'))..createSync(recursive: true);
      File(p.join(root.path, 'sections.json')).writeAsStringSync(jsonEncode({
        'version': 1,
        'sections': [
          {'id': 'snakes_gallery', 'title': 'Snakes Gallery', 'shortTitle': 'Snakes'},
        ],
      }));
      Directory(p.join(root.path, 'snakes_gallery')).createSync();
      File(p.join(root.path, 'snakes_gallery', 'section.json')).writeAsStringSync(jsonEncode({
        'id': 'snakes_gallery',
        'title': 'Snakes Gallery',
        'intro': 'Live reptile-house intro.',
        'video': 'video.mp4',
        'poster': 'poster.jpg',
        'accent': '#7A4A24',
        'subTopics': <String>[],
      }));

      final repo = makeRepo(bundle: const {});
      final result = await repo.load();
      expect(result.sectionsById['snakes_gallery']?.title, 'Snakes Gallery');
    });

    test('returns absolute file paths for video and images', () async {
      final root = Directory(p.join(tempDir.path, 'content'))..createSync(recursive: true);
      File(p.join(root.path, 'sections.json')).writeAsStringSync(jsonEncode({
        'version': 1,
        'sections': [
          {'id': 'plant_diversity', 'title': 'Plant Diversity', 'shortTitle': 'Botany'},
        ],
      }));
      Directory(p.join(root.path, 'plant_diversity')).createSync();
      File(p.join(root.path, 'plant_diversity', 'section.json')).writeAsStringSync(jsonEncode({
        'id': 'plant_diversity',
        'title': 'Plant Diversity',
        'intro': '',
        'video': 'video.mp4',
        'poster': 'poster.jpg',
        'accent': '#5A7A2F',
        'subTopics': <String>[],
      }));

      final repo = makeRepo(bundle: const {});
      final result = await repo.load();
      final videoPath = repo.resolveAssetPath('plant_diversity', 'video.mp4');
      expect(videoPath, equals(p.join(root.path, 'plant_diversity', 'video.mp4')));
    });
  });
}
```

- [ ] **Step 2: Add the `path` dev dependency**

```bash
flutter pub add --dev path
```

- [ ] **Step 3: Run test to verify it fails**

```bash
flutter test test/data/content_repository_test.dart
```

Expected: FAIL (missing class).

- [ ] **Step 4: Implement ContentRepository**

Create `lib/data/content_repository.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../models/section.dart';
import '../models/sections_index.dart';
import '../models/sub_topic.dart';

class LoadedContent {
  const LoadedContent({required this.sectionsIndex, required this.sectionsById});

  final SectionsIndex sectionsIndex;
  final Map<String, Section> sectionsById;
}

typedef RootResolver = Future<Directory> Function();
typedef BundleReader = Future<String> Function(String assetKey);
typedef BundleLister = Future<List<String>> Function();

class ContentRepository {
  ContentRepository({
    RootResolver? resolveRoot,
    BundleReader? readBundle,
    BundleLister? listBundle,
  })  : _resolveRoot = resolveRoot ?? _defaultResolveRoot,
        _readBundle = readBundle ?? _defaultReadBundle,
        _listBundle = listBundle ?? _defaultListBundle;

  final RootResolver _resolveRoot;
  final BundleReader _readBundle;
  final BundleLister _listBundle;

  Directory? _root;

  static Future<Directory> _defaultResolveRoot() async {
    final ext = await getExternalStorageDirectory();
    if (ext == null) {
      throw const FileSystemException('No external storage directory available');
    }
    return Directory(p.join(ext.path, K.contentSubdir));
  }

  static Future<String> _defaultReadBundle(String key) => rootBundle.loadString(key);

  static Future<List<String>> _defaultListBundle() async {
    final manifestJson = await rootBundle.loadString('AssetManifest.json');
    final manifest = jsonDecode(manifestJson) as Map<String, dynamic>;
    return manifest.keys.where((k) => k.startsWith('assets/content/')).toList(growable: false);
  }

  Future<LoadedContent> load() async {
    final root = await _resolveRoot();
    _root = root;
    final indexFile = File(p.join(root.path, 'sections.json'));
    if (!indexFile.existsSync()) {
      await _seedFromBundle(root);
    }
    final indexJson = jsonDecode(indexFile.readAsStringSync()) as Map<String, dynamic>;
    final index = SectionsIndex.fromJson(indexJson);
    final sectionsById = <String, Section>{};
    for (final entry in index.sections) {
      final sectionFile = File(p.join(root.path, entry.id, 'section.json'));
      if (!sectionFile.existsSync()) continue;
      final sectionJson = jsonDecode(sectionFile.readAsStringSync()) as Map<String, dynamic>;
      sectionsById[entry.id] = Section.fromJson(sectionJson);
    }
    return LoadedContent(sectionsIndex: index, sectionsById: sectionsById);
  }

  Future<SubTopic> loadSubTopic({required String sectionId, required String subTopicId}) async {
    final root = _root!;
    final topicFile = File(p.join(root.path, sectionId, subTopicId, 'topic.json'));
    final slidesFile = File(p.join(root.path, sectionId, subTopicId, 'slides.json'));
    final topicJson = jsonDecode(topicFile.readAsStringSync()) as Map<String, dynamic>;
    final slidesJson = jsonDecode(slidesFile.readAsStringSync()) as Map<String, dynamic>;
    return SubTopic.fromJson(id: subTopicId, topicJson: topicJson, slidesJson: slidesJson);
  }

  String resolveAssetPath(String sectionId, String relativeAssetPath) {
    final root = _root!;
    return p.join(root.path, sectionId, relativeAssetPath);
  }

  String resolveSubTopicAssetPath(String sectionId, String subTopicId, String relativeAssetPath) {
    final root = _root!;
    return p.join(root.path, sectionId, subTopicId, relativeAssetPath);
  }

  Future<void> resetFromBundle() async {
    final root = _root ?? await _resolveRoot();
    if (root.existsSync()) await root.delete(recursive: true);
    await _seedFromBundle(root);
  }

  Future<void> _seedFromBundle(Directory root) async {
    if (!root.existsSync()) root.createSync(recursive: true);
    final assetKeys = await _listBundle();
    for (final key in assetKeys) {
      final relative = key.replaceFirst('assets/content/', '');
      if (relative.isEmpty) continue;
      final dest = File(p.join(root.path, relative));
      if (!dest.parent.existsSync()) dest.parent.createSync(recursive: true);
      if (key.endsWith('.json') || key.endsWith('.md') || key.endsWith('.txt')) {
        final contents = await _readBundle(key);
        dest.writeAsStringSync(contents);
      } else {
        final bytes = await rootBundle.load(key);
        dest.writeAsBytesSync(bytes.buffer.asUint8List());
      }
    }
  }
}
```

- [ ] **Step 5: Run tests to verify they pass**

```bash
flutter test test/data/content_repository_test.dart
```

Expected: all 3 tests PASS.

- [ ] **Step 6: Stage**

```bash
git add lib/data/content_repository.dart test/data/content_repository_test.dart pubspec.yaml pubspec.lock
```

---

## Phase 4 — Sample bundled content

### Task 7: Seed `assets/content/` with a minimal working example

We need at least one fully populated section in `assets/content/` so the app can be developed and tested. The Python extraction script (Task 22) will eventually replace this with the full content, but for now we hand-write a tiny example for **entomology** so widget/integration tests have real data.

**Files:**
- Create: `assets/content/sections.json`, `assets/content/entomology/section.json`, `assets/content/entomology/sub_beetles/{topic.json,slides.json}`
- Create: placeholder video and image files

- [ ] **Step 1: Write `sections.json` with all 5 sections**

Overwrite `assets/content/sections.json`:

```json
{
  "version": 1,
  "sections": [
    {"id": "david_livingstone", "title": "David Livingstone", "shortTitle": "Livingstone"},
    {"id": "entomology", "title": "Entomology", "shortTitle": "Insects"},
    {"id": "ethnography", "title": "Ethnography", "shortTitle": "Peoples"},
    {"id": "plant_diversity", "title": "Plant Diversity", "shortTitle": "Botany"},
    {"id": "snakes_gallery", "title": "Snakes Gallery", "shortTitle": "Snakes"}
  ]
}
```

- [ ] **Step 2: Create directory structure and entomology content**

```bash
mkdir -p assets/content/entomology/sub_beetles/images
mkdir -p assets/content/david_livingstone
mkdir -p assets/content/ethnography
mkdir -p assets/content/plant_diversity
mkdir -p assets/content/snakes_gallery
```

Create `assets/content/entomology/section.json`:

```json
{
  "id": "entomology",
  "title": "Entomology",
  "intro": "The insects of southern Africa, their roles in ecosystems, and the JICA-supported research collection.",
  "video": "video.mp4",
  "poster": "poster.jpg",
  "accent": "#C8581F",
  "subTopics": ["sub_beetles"]
}
```

Create `assets/content/entomology/sub_beetles/topic.json`:

```json
{
  "id": "sub_beetles",
  "title": "Beetles",
  "intro": "Order Coleoptera — the largest order of insects, with over 5,000 species recorded in Zambia."
}
```

Create `assets/content/entomology/sub_beetles/slides.json`:

```json
{
  "slides": [
    {"image": "images/01.jpg", "title": "The Jewel Beetle", "body": "Family Buprestidae — brilliantly iridescent beetles that bore into wood as larvae."},
    {"image": "images/02.jpg", "title": "Dung Beetles", "body": "Family Scarabaeidae — vital decomposers that roll dung balls many times their own size."},
    {"image": "images/03.jpg", "title": "Field Collecting", "body": "Museum researchers use light traps and pitfall traps to survey populations across the Zambezi basin."}
  ]
}
```

- [ ] **Step 3: Create minimal stub section.json for the other 4 sections**

(So the app loads them without errors during development. Real content replaces these via the extraction script later.)

Create `assets/content/david_livingstone/section.json`:

```json
{
  "id": "david_livingstone",
  "title": "David Livingstone",
  "intro": "The Scottish missionary-explorer who gave his name to this museum and town.",
  "video": "video.mp4",
  "poster": "poster.jpg",
  "accent": "#8C5A2B",
  "subTopics": []
}
```

Create `assets/content/ethnography/section.json`:

```json
{
  "id": "ethnography",
  "title": "Ethnography",
  "intro": "The peoples of Zambia — material culture, language, ritual life.",
  "video": "video.mp4",
  "poster": "poster.jpg",
  "accent": "#A8312D",
  "subTopics": []
}
```

Create `assets/content/plant_diversity/section.json`:

```json
{
  "id": "plant_diversity",
  "title": "Plant Diversity",
  "intro": "Trees, grasses, and miombo woodland of the Zambezi region.",
  "video": "video.mp4",
  "poster": "poster.jpg",
  "accent": "#5A7A2F",
  "subTopics": []
}
```

Create `assets/content/snakes_gallery/section.json`:

```json
{
  "id": "snakes_gallery",
  "title": "Snakes Gallery",
  "intro": "Africa's serpents — venomous, constrictor, and harmless alike.",
  "video": "video.mp4",
  "poster": "poster.jpg",
  "accent": "#7A4A24",
  "subTopics": []
}
```

- [ ] **Step 4: Copy the section videos and placeholder images into the asset tree**

```bash
SRC=/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/drive-download-20260515T120307Z-3-001
cp "$SRC/David Livingstone-2.mp4" assets/content/david_livingstone/video.mp4
cp "$SRC/Entomology.mp4" assets/content/entomology/video.mp4
cp "$SRC/Ethnography.mp4" assets/content/ethnography/video.mp4
cp "$SRC/Plant Diversity.mp4" assets/content/plant_diversity/video.mp4
cp "$SRC/Snakes Gallery-.mp4" assets/content/snakes_gallery/video.mp4
```

Note: these videos are large (180MB–420MB each). The APK will be huge. This is acceptable for v1 since the kiosk is offline and the tablet has plenty of storage. If size becomes a problem later, switch to side-loading the videos into the external content folder via USB instead of bundling.

For posters and beetle images, generate placeholders (a single solid-color JPG per file is enough for development; the extraction script produces real ones later):

```bash
# Requires ImageMagick installed. If unavailable, copy any 1920x1080 jpg as a stand-in.
for sid in david_livingstone entomology ethnography plant_diversity snakes_gallery; do
  magick -size 1920x1080 xc:'#2A2522' assets/content/$sid/poster.jpg 2>/dev/null \
    || cp /System/Library/Desktop\ Pictures/Solid\ Colors/Cyan.png assets/content/$sid/poster.jpg
done
for n in 01 02 03; do
  magick -size 1920x1080 xc:'#C8581F' assets/content/entomology/sub_beetles/images/$n.jpg 2>/dev/null \
    || cp assets/content/entomology/poster.jpg assets/content/entomology/sub_beetles/images/$n.jpg
done
```

- [ ] **Step 5: Run analyze to verify still clean**

```bash
flutter analyze
flutter test
```

Expected: PASS. All previous tests still green.

- [ ] **Step 6: Stage**

```bash
git add assets/content/
```

Note: videos are large; the user may want to use Git LFS for the content directory. Mention this when handing back.

---

## Phase 5 — State

### Task 8: Riverpod providers

**Files:**
- Create: `lib/state/providers.dart`
- Test: `test/state/providers_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/state/providers_test.dart`:

```dart
import 'package:flutter/material.dart' show Color;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/data/tablet_config.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements ContentRepository {
  _FakeRepo(this._loaded);
  final LoadedContent _loaded;
  @override
  Future<LoadedContent> load() async => _loaded;
  @override
  Future<dynamic> loadSubTopic({required String sectionId, required String subTopicId}) async =>
      throw UnimplementedError();
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) =>
      '/fake/$sectionId/$relativeAssetPath';
  @override
  String resolveSubTopicAssetPath(String sectionId, String subTopicId, String relativeAssetPath) =>
      '/fake/$sectionId/$subTopicId/$relativeAssetPath';
  @override
  Future<void> resetFromBundle() async {}
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('contentProvider returns loaded content', () async {
    final fakeSection = Section(
      id: 'entomology',
      title: 'Entomology',
      intro: '',
      video: 'video.mp4',
      poster: 'poster.jpg',
      accent: const Color(0xFFC8581F),
      subTopicIds: const [],
    );
    final fakeContent = LoadedContent(
      sectionsIndex: const SectionsIndex(sections: [
        SectionsIndexEntry(id: 'entomology', title: 'Entomology', shortTitle: 'Insects'),
      ]),
      sectionsById: {'entomology': fakeSection},
    );
    final container = ProviderContainer(overrides: [
      contentRepositoryProvider.overrideWithValue(_FakeRepo(fakeContent)),
    ]);
    addTearDown(container.dispose);

    final loaded = await container.read(contentProvider.future);
    expect(loaded.sectionsById['entomology']?.title, 'Entomology');
  });

  test('tabletConfigProvider exposes a loaded config', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final config = await container.read(tabletConfigProvider.future);
    expect(config.homeSectionId, isNull);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/state/providers_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement providers**

Create `lib/state/providers.dart`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content_repository.dart';
import '../data/tablet_config.dart';
import '../models/section.dart';

final contentRepositoryProvider = Provider<ContentRepository>((ref) => ContentRepository());

final contentProvider = FutureProvider<LoadedContent>((ref) async {
  final repo = ref.watch(contentRepositoryProvider);
  return repo.load();
});

final tabletConfigProvider = FutureProvider<TabletConfig>((ref) => TabletConfig.load());

final sectionByIdProvider = Provider.family<Section?, String>((ref, sectionId) {
  final content = ref.watch(contentProvider).valueOrNull;
  return content?.sectionsById[sectionId];
});
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/state/providers_test.dart
```

Expected: PASS.

- [ ] **Step 5: Stage**

```bash
git add lib/state/providers.dart test/state/providers_test.dart
```

---

### Task 9: IdleTimerController

**Files:**
- Create: `lib/state/idle_timer_controller.dart`
- Test: `test/state/idle_timer_controller_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/state/idle_timer_controller_test.dart`:

```dart
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/idle_timer_controller.dart';

void main() {
  group('IdleTimerController', () {
    test('fires onIdle after the duration elapses with no resets', () {
      fakeAsync((async) {
        var fired = 0;
        final controller = IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        async.elapse(const Duration(seconds: 9));
        expect(fired, 0);
        async.elapse(const Duration(seconds: 2));
        expect(fired, 1);
      });
    });

    test('reset() postpones the firing', () {
      fakeAsync((async) {
        var fired = 0;
        final controller = IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        async.elapse(const Duration(seconds: 8));
        controller.reset();
        async.elapse(const Duration(seconds: 9));
        expect(fired, 0);
        async.elapse(const Duration(seconds: 2));
        expect(fired, 1);
      });
    });

    test('pause() prevents firing; resume() restarts the timer', () {
      fakeAsync((async) {
        var fired = 0;
        final controller = IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        controller.pause();
        async.elapse(const Duration(seconds: 20));
        expect(fired, 0);
        controller.resume();
        async.elapse(const Duration(seconds: 11));
        expect(fired, 1);
      });
    });

    test('updateDuration() applies on next reset', () {
      fakeAsync((async) {
        var fired = 0;
        final controller = IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        controller.updateDuration(const Duration(seconds: 30));
        controller.reset();
        async.elapse(const Duration(seconds: 11));
        expect(fired, 0);
        async.elapse(const Duration(seconds: 20));
        expect(fired, 1);
      });
    });
  });
}
```

- [ ] **Step 2: Add fake_async dev dep**

```bash
flutter pub add --dev fake_async
```

- [ ] **Step 3: Run test to verify it fails**

```bash
flutter test test/state/idle_timer_controller_test.dart
```

Expected: FAIL.

- [ ] **Step 4: Implement IdleTimerController**

Create `lib/state/idle_timer_controller.dart`:

```dart
import 'dart:async';

import 'package:flutter/foundation.dart';

class IdleTimerController extends ChangeNotifier {
  IdleTimerController({required Duration duration}) : _duration = duration;

  Duration _duration;
  Timer? _timer;
  bool _paused = false;

  Duration get duration => _duration;

  void start() {
    _arm();
  }

  void reset() {
    _arm();
  }

  void pause() {
    _paused = true;
    _timer?.cancel();
    _timer = null;
  }

  void resume() {
    _paused = false;
    _arm();
  }

  void updateDuration(Duration value) {
    _duration = value;
  }

  void _arm() {
    if (_paused) return;
    _timer?.cancel();
    _timer = Timer(_duration, () {
      _timer = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
```

- [ ] **Step 5: Run tests to verify they pass**

```bash
flutter test test/state/idle_timer_controller_test.dart
```

Expected: all 4 tests PASS.

- [ ] **Step 6: Add an idle controller provider**

Append to `lib/state/providers.dart`:

```dart
import '../core/constants.dart';
import 'idle_timer_controller.dart';

final idleTimerControllerProvider = ChangeNotifierProvider<IdleTimerController>((ref) {
  final controller = IdleTimerController(duration: K.defaultIdleDuration);
  ref.onDispose(controller.dispose);
  return controller;
});
```

(Merge imports with the existing ones at top.)

- [ ] **Step 7: Verify**

```bash
flutter test
flutter analyze
```

Expected: PASS.

- [ ] **Step 8: Stage**

```bash
git add lib/state/ test/state/ pubspec.yaml pubspec.lock
```

---

### Task 10: VideoControllerCache

A small cache that keeps one `VideoPlayerController` alive per `(sectionId, asset path)` so navigation away and back doesn't re-buffer. For v1, capacity is **1** — enough since we only ever need the currently-displayed section's backdrop.

**Files:**
- Create: `lib/state/video_controller_cache.dart`
- Test: skipped — wrapping `VideoPlayerController` in a unit test requires platform plugins. The class is small and covered by widget/integration tests downstream.

- [ ] **Step 1: Create the file**

Create `lib/state/video_controller_cache.dart`:

```dart
import 'dart:io';

import 'package:video_player/video_player.dart';

class VideoControllerCache {
  VideoPlayerController? _current;
  String? _currentKey;

  Future<VideoPlayerController> get({required String key, required String filePath}) async {
    if (_currentKey == key && _current != null) return _current!;
    await _current?.dispose();
    final controller = VideoPlayerController.file(File(filePath))..setLooping(true);
    await controller.initialize();
    _current = controller;
    _currentKey = key;
    return controller;
  }

  Future<void> disposeAll() async {
    await _current?.dispose();
    _current = null;
    _currentKey = null;
  }
}
```

- [ ] **Step 2: Add a provider**

Append to `lib/state/providers.dart`:

```dart
import 'video_controller_cache.dart';

final videoControllerCacheProvider = Provider<VideoControllerCache>((ref) {
  final cache = VideoControllerCache();
  ref.onDispose(cache.disposeAll);
  return cache;
});
```

- [ ] **Step 3: Verify**

```bash
flutter analyze
flutter test
```

Expected: PASS.

- [ ] **Step 4: Stage**

```bash
git add lib/state/video_controller_cache.dart lib/state/providers.dart
```

---

## Phase 6 — Router & app shell

### Task 11: Routes constants

**Files:**
- Create: `lib/router/routes.dart`

- [ ] **Step 1: Create the file**

```dart
abstract final class Routes {
  static const firstRun = '/first-run';
  static const admin = '/admin';

  /// Section home — `/section/:sectionId`
  static String section(String sectionId) => '/section/$sectionId';

  /// Sub-topic story — `/section/:sectionId/:topicId`
  static String subTopic(String sectionId, String topicId) =>
      '/section/$sectionId/$topicId';

  static const sectionPattern = '/section/:sectionId';
  static const subTopicPattern = '/section/:sectionId/:topicId';
}
```

- [ ] **Step 2: Stage**

```bash
git add lib/router/routes.dart
```

---

### Task 12: GoRouter config with first-run gate

**Files:**
- Create: `lib/router/app_router.dart`
- Test: `test/router/app_router_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/router/app_router_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/router/app_router.dart';
import 'package:livingstone_museum/router/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('App router', () {
    testWidgets('routes to /first-run when home section is not set', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(child: _Harness()),
      );
      await tester.pumpAndSettle();
      expect(find.text('FIRST RUN STUB'), findsOneWidget);
    });

    testWidgets('routes to section home when home section is set', (tester) async {
      SharedPreferences.setMockInitialValues({'home_section_id': 'entomology'});
      await tester.pumpWidget(
        ProviderScope(child: _Harness()),
      );
      await tester.pumpAndSettle();
      expect(find.text('SECTION STUB entomology'), findsOneWidget);
    });
  });
}

class _Harness extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(routerConfig: router);
  }
}
```

The test relies on the screen widgets returning specific text. For this task we use **placeholder screens** that we'll replace in later tasks.

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/router/app_router_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement app_router**

Create `lib/router/app_router.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/providers.dart';
import 'routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.firstRun,
    redirect: (context, state) async {
      final config = await ref.read(tabletConfigProvider.future);
      final loc = state.matchedLocation;
      if (config.homeSectionId == null && loc != Routes.firstRun) {
        return Routes.firstRun;
      }
      if (config.homeSectionId != null && loc == Routes.firstRun) {
        return Routes.section(config.homeSectionId!);
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.firstRun,
        builder: (context, state) => const _FirstRunStub(),
      ),
      GoRoute(
        path: Routes.sectionPattern,
        builder: (context, state) {
          final id = state.pathParameters['sectionId']!;
          return _SectionStub(sectionId: id);
        },
        routes: [
          GoRoute(
            path: ':topicId',
            builder: (context, state) {
              final sid = state.pathParameters['sectionId']!;
              final tid = state.pathParameters['topicId']!;
              return _SubTopicStub(sectionId: sid, topicId: tid);
            },
          ),
        ],
      ),
      GoRoute(
        path: Routes.admin,
        builder: (context, state) => const _AdminStub(),
      ),
    ],
  );
});

// Placeholders — replaced by real screens in later tasks.
class _FirstRunStub extends StatelessWidget {
  const _FirstRunStub();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('FIRST RUN STUB')));
}

class _SectionStub extends StatelessWidget {
  const _SectionStub({required this.sectionId});
  final String sectionId;
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('SECTION STUB $sectionId')));
}

class _SubTopicStub extends StatelessWidget {
  const _SubTopicStub({required this.sectionId, required this.topicId});
  final String sectionId;
  final String topicId;
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('TOPIC STUB $sectionId/$topicId')));
}

class _AdminStub extends StatelessWidget {
  const _AdminStub();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ADMIN STUB')));
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
flutter test test/router/app_router_test.dart
```

Expected: PASS.

- [ ] **Step 5: Stage**

```bash
git add lib/router/app_router.dart test/router/app_router_test.dart
```

---

### Task 13: App shell + main

**Files:**
- Create: `lib/app.dart`, overwrite `lib/main.dart`
- Test: (covered by widget tests later)

- [ ] **Step 1: Overwrite `lib/main.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Allow all orientations — content adapts.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const ProviderScope(child: LivingstoneMuseumApp()));
}
```

- [ ] **Step 2: Create `lib/app.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'state/providers.dart';
import 'ui/common/idle_listener.dart';

class LivingstoneMuseumApp extends ConsumerWidget {
  const LivingstoneMuseumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'The Livingstone Museum',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      routerConfig: router,
      builder: (context, child) => IdleListener(child: child ?? const SizedBox.shrink()),
    );
  }
}
```

This file references `IdleListener` which doesn't exist yet — but we create it in Task 21. To keep the project compiling now, create an empty stub first:

```bash
mkdir -p lib/ui/common
```

Create `lib/ui/common/idle_listener.dart` (temporary stub):

```dart
import 'package:flutter/widgets.dart';

class IdleListener extends StatelessWidget {
  const IdleListener({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}
```

- [ ] **Step 3: Verify**

```bash
flutter analyze
flutter test
```

Expected: PASS.

- [ ] **Step 4: Stage**

```bash
git add lib/main.dart lib/app.dart lib/ui/common/idle_listener.dart
```

---

## Phase 7 — Screens

### Task 14: First-run screen

**Files:**
- Create: `lib/ui/first_run/first_run_screen.dart`
- Test: `test/ui/first_run_screen_test.dart`
- Modify: `lib/router/app_router.dart` — replace `_FirstRunStub` with the real screen

- [ ] **Step 1: Write the failing widget test**

Create `test/ui/first_run_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/first_run/first_run_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements ContentRepository {
  @override
  Future<LoadedContent> load() async => LoadedContent(
        sectionsIndex: const SectionsIndex(sections: [
          SectionsIndexEntry(id: 'entomology', title: 'Entomology', shortTitle: 'Insects'),
          SectionsIndexEntry(id: 'snakes_gallery', title: 'Snakes Gallery', shortTitle: 'Snakes'),
        ]),
        sectionsById: {
          'entomology': Section(
            id: 'entomology', title: 'Entomology', intro: '', video: 'v.mp4', poster: 'p.jpg',
            accent: const Color(0xFFC8581F), subTopicIds: const [],
          ),
        },
      );
  @override
  Future<dynamic> loadSubTopic({required String sectionId, required String subTopicId}) async => throw UnimplementedError();
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) => '';
  @override
  String resolveSubTopicAssetPath(String sectionId, String subTopicId, String relativeAssetPath) => '';
  @override
  Future<void> resetFromBundle() async {}
}

void main() {
  testWidgets('shows section choices and persists selection', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [contentRepositoryProvider.overrideWithValue(_FakeRepo())],
        child: const MaterialApp(home: FirstRunScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Entomology'), findsOneWidget);
    expect(find.text('Snakes Gallery'), findsOneWidget);

    await tester.tap(find.text('Entomology'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_section_id'), 'entomology');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/ui/first_run_screen_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement FirstRunScreen**

Create `lib/ui/first_run/first_run_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';

class FirstRunScreen extends ConsumerWidget {
  const FirstRunScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contentAsync = ref.watch(contentProvider);
    return Scaffold(
      backgroundColor: Tokens.parchment,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Tokens.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(color: Tokens.brickRed),
              ),
              const SizedBox(height: 8),
              Text(
                'Which gallery is this tablet in?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              Expanded(
                child: contentAsync.when(
                  data: (loaded) => _SectionGrid(entries: loaded.sectionsIndex.sections),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Could not load content: $e')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionGrid extends ConsumerWidget {
  const _SectionGrid({required this.entries});
  final List<dynamic> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.4,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return InkWell(
          borderRadius: BorderRadius.circular(Tokens.cardRadius),
          onTap: () async {
            final config = await ref.read(tabletConfigProvider.future);
            await config.setHomeSectionId(entry.id as String);
            ref.invalidate(tabletConfigProvider);
            if (!context.mounted) return;
            context.go(Routes.section(entry.id as String));
          },
          child: Container(
            decoration: BoxDecoration(
              color: Tokens.parchmentDim,
              borderRadius: BorderRadius.circular(Tokens.cardRadius),
              border: Border.all(color: Tokens.brickRed.withValues(alpha: 0.2)),
            ),
            padding: const EdgeInsets.all(24),
            alignment: Alignment.bottomLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  entry.title as String,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: Tokens.brickRed),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.shortTitle as String,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Tokens.warmCharcoalMuted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 4: Replace the stub in `app_router.dart`**

Edit `lib/router/app_router.dart`:
- Remove `class _FirstRunStub`
- Add `import '../ui/first_run/first_run_screen.dart';`
- Replace `builder: (context, state) => const _FirstRunStub()` with `builder: (context, state) => const FirstRunScreen()`

- [ ] **Step 5: Run tests**

```bash
flutter test test/ui/first_run_screen_test.dart
flutter test test/router/app_router_test.dart
```

The router test expects `'FIRST RUN STUB'` — update it to expect `find.byType(FirstRunScreen)` instead:

```dart
// In test/router/app_router_test.dart, change:
expect(find.text('FIRST RUN STUB'), findsOneWidget);
// to:
expect(find.byType(FirstRunScreen), findsOneWidget);
```

Re-run, expect PASS.

- [ ] **Step 6: Stage**

```bash
git add lib/ui/first_run/ test/ui/first_run_screen_test.dart lib/router/app_router.dart test/router/app_router_test.dart
```

---

### Task 15: Section home — video backdrop widget

The section home is large enough to split into pieces. Start with the video backdrop, which is the foundation of the screen.

**Files:**
- Create: `lib/ui/section_home/video_backdrop.dart`
- No test (uses real `video_player` plugin which needs platform — covered by integration test)

- [ ] **Step 1: Create the widget**

Create `lib/ui/section_home/video_backdrop.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../state/providers.dart';

class VideoBackdrop extends ConsumerStatefulWidget {
  const VideoBackdrop({
    super.key,
    required this.sectionId,
    required this.videoFilePath,
    required this.posterFilePath,
  });

  final String sectionId;
  final String videoFilePath;
  final String posterFilePath;

  @override
  ConsumerState<VideoBackdrop> createState() => _VideoBackdropState();
}

class _VideoBackdropState extends ConsumerState<VideoBackdrop> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cache = ref.read(videoControllerCacheProvider);
    final controller = await cache.get(
      key: widget.sectionId,
      filePath: widget.videoFilePath,
    );
    if (!mounted) return;
    setState(() => _controller = controller);
    await controller.play();
  }

  @override
  void didUpdateWidget(covariant VideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sectionId != widget.sectionId) {
      _controller = null;
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          File(widget.posterFilePath),
          fit: BoxFit.cover,
        ),
        if (controller != null && controller.value.isInitialized)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: FittedBox(
              key: ValueKey(widget.sectionId),
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
      ],
    );
  }
}
```

Add the `dart:io` import at the top:

```dart
import 'dart:io';
```

- [ ] **Step 2: Verify it compiles**

```bash
flutter analyze
```

Expected: PASS.

- [ ] **Step 3: Stage**

```bash
git add lib/ui/section_home/video_backdrop.dart
```

---

### Task 16: Section home — top bar

**Files:**
- Create: `lib/ui/section_home/top_bar.dart`

- [ ] **Step 1: Create the widget**

Create `lib/ui/section_home/top_bar.dart`:

```dart
import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class SectionTopBar extends StatelessWidget {
  const SectionTopBar({
    super.key,
    required this.title,
    required this.visible,
    required this.onLogoLongPress,
  });

  final String title;
  final bool visible;
  final VoidCallback onLogoLongPress;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !visible,
        child: Container(
          height: 88,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.55),
                Colors.transparent,
              ],
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onLongPress: onLogoLongPress,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(
                    'assets/logo/livingstone_museum_logo.png',
                    height: 56,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: Tokens.parchment,
                      shadows: const [Shadow(blurRadius: 8, color: Colors.black54)],
                    ),
              ),
              const Spacer(),
              const SizedBox(width: 72),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze
```

Expected: PASS.

- [ ] **Step 3: Stage**

```bash
git add lib/ui/section_home/top_bar.dart
```

---

### Task 17: Section home — sub-topic card

**Files:**
- Create: `lib/ui/section_home/sub_topic_card.dart`

- [ ] **Step 1: Create the widget**

Create `lib/ui/section_home/sub_topic_card.dart`:

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class SubTopicCard extends StatelessWidget {
  const SubTopicCard({
    super.key,
    required this.title,
    required this.thumbnailFilePath,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String thumbnailFilePath;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Tokens.cardRadius),
          child: Ink(
            decoration: BoxDecoration(
              color: Tokens.parchment,
              borderRadius: BorderRadius.circular(Tokens.cardRadius),
              boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black26, offset: Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(Tokens.cardRadius)),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Image.file(File(thumbnailFilePath), fit: BoxFit.cover),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 32, height: 3, color: accent),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Tokens.warmCharcoal),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Stage**

```bash
git add lib/ui/section_home/sub_topic_card.dart
```

---

### Task 18: Section home — section rail (other sections)

**Files:**
- Create: `lib/ui/section_home/section_rail.dart`

- [ ] **Step 1: Create the widget**

Create `lib/ui/section_home/section_rail.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../models/sections_index.dart';
import '../../router/routes.dart';

class SectionRail extends StatelessWidget {
  const SectionRail({
    super.key,
    required this.sections,
    required this.currentSectionId,
  });

  final List<SectionsIndexEntry> sections;
  final String currentSectionId;

  @override
  Widget build(BuildContext context) {
    final others = sections.where((s) => s.id != currentSectionId).toList();
    return Container(
      height: 72,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final s in others)
            _RailButton(label: s.shortTitle, onTap: () => context.go(Routes.section(s.id))),
        ],
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Tokens.parchment.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Tokens.parchment.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Tokens.parchment),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Stage**

```bash
git add lib/ui/section_home/section_rail.dart
```

---

### Task 19: Section home screen — bring it all together

**Files:**
- Create: `lib/ui/section_home/section_home_screen.dart`
- Test: `test/ui/section_home_screen_test.dart`
- Modify: `lib/router/app_router.dart` — replace `_SectionStub`

- [ ] **Step 1: Write the failing widget test**

Create `test/ui/section_home_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/section_home/section_home_screen.dart';

class _FakeRepo implements ContentRepository {
  @override
  Future<LoadedContent> load() async => LoadedContent(
        sectionsIndex: const SectionsIndex(sections: [
          SectionsIndexEntry(id: 'entomology', title: 'Entomology', shortTitle: 'Insects'),
          SectionsIndexEntry(id: 'snakes_gallery', title: 'Snakes Gallery', shortTitle: 'Snakes'),
        ]),
        sectionsById: {
          'entomology': Section(
            id: 'entomology',
            title: 'Entomology',
            intro: 'Insects of southern Africa.',
            video: 'video.mp4', poster: 'poster.jpg',
            accent: const Color(0xFFC8581F),
            subTopicIds: const ['sub_beetles'],
          ),
        },
      );
  @override
  Future<dynamic> loadSubTopic({required String sectionId, required String subTopicId}) async => throw UnimplementedError();
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) => '/tmp/$relativeAssetPath';
  @override
  String resolveSubTopicAssetPath(String sectionId, String subTopicId, String relativeAssetPath) => '/tmp/$relativeAssetPath';
  @override
  Future<void> resetFromBundle() async {}
}

void main() {
  testWidgets('renders intro and section rail for other sections', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [contentRepositoryProvider.overrideWithValue(_FakeRepo())],
        child: const MaterialApp(home: SectionHomeScreen(sectionId: 'entomology')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);
    expect(find.text('Snakes'), findsOneWidget); // section rail
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/ui/section_home_screen_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement SectionHomeScreen**

Create `lib/ui/section_home/section_home_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../models/section.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'section_rail.dart';
import 'sub_topic_card.dart';
import 'top_bar.dart';
import 'video_backdrop.dart';

class SectionHomeScreen extends ConsumerStatefulWidget {
  const SectionHomeScreen({super.key, required this.sectionId});
  final String sectionId;

  @override
  ConsumerState<SectionHomeScreen> createState() => _SectionHomeScreenState();
}

class _SectionHomeScreenState extends ConsumerState<SectionHomeScreen> {
  bool _topBarVisible = true;

  void _onTouch() {
    if (!_topBarVisible) setState(() => _topBarVisible = true);
    Future.delayed(K.topBarVisibleDuration, () {
      if (mounted) setState(() => _topBarVisible = false);
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTouch());
  }

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final indexAsync = ref.watch(contentProvider);
    if (section == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Theme(
      data: AppTheme.build(sectionAccent: section.accent),
      child: Listener(
        onPointerDown: (_) => _onTouch(),
        child: Scaffold(
          body: indexAsync.when(
            data: (loaded) => _Body(
              section: section,
              indexEntries: loaded.sectionsIndex.sections,
              topBarVisible: _topBarVisible,
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Content error: $e')),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.section, required this.indexEntries, required this.topBarVisible});

  final Section section;
  final List<dynamic> indexEntries;
  final bool topBarVisible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(contentRepositoryProvider);
    final orientation = MediaQuery.of(context).orientation;
    return Stack(
      fit: StackFit.expand,
      children: [
        VideoBackdrop(
          sectionId: section.id,
          videoFilePath: repo.resolveAssetPath(section.id, section.video),
          posterFilePath: repo.resolveAssetPath(section.id, section.poster),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.center,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)],
            ),
          ),
        ),
        Positioned.fill(
          child: SafeArea(
            child: Column(
              children: [
                SectionTopBar(
                  title: section.title,
                  visible: topBarVisible,
                  onLogoLongPress: () => context.go(Routes.admin),
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: orientation == Orientation.portrait ? 24 : 56,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Text(
                      section.intro,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Tokens.parchment,
                            fontSize: orientation == Orientation.portrait ? 18 : 22,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 200,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: section.subTopicIds.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 16),
                    itemBuilder: (context, i) {
                      final topicId = section.subTopicIds[i];
                      return SubTopicCard(
                        title: _titleize(topicId),
                        thumbnailFilePath:
                            repo.resolveSubTopicAssetPath(section.id, topicId, 'images/01.jpg'),
                        accent: section.accent,
                        onTap: () => context.go(Routes.subTopic(section.id, topicId)),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                SectionRail(
                  sections: indexEntries.cast(),
                  currentSectionId: section.id,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _titleize(String topicId) {
    final clean = topicId.replaceFirst('sub_', '').replaceAll('_', ' ');
    return clean[0].toUpperCase() + clean.substring(1);
  }
}
```

(The `_titleize` helper exists because v1 sub-topic IDs follow `sub_<name>` and we use them directly for now. When we wire up real topic.json loading on tap, the card titles will come from there.)

- [ ] **Step 4: Replace the stub in `app_router.dart`**

In `lib/router/app_router.dart`, replace `_SectionStub` references:
- Remove `class _SectionStub`
- Add `import '../ui/section_home/section_home_screen.dart';`
- Replace the section route builder:

```dart
GoRoute(
  path: Routes.sectionPattern,
  builder: (context, state) {
    final id = state.pathParameters['sectionId']!;
    return SectionHomeScreen(sectionId: id);
  },
  routes: [ ... ],
),
```

- [ ] **Step 5: Update router test**

In `test/router/app_router_test.dart`, replace `find.text('SECTION STUB entomology')` with `find.byType(SectionHomeScreen)` and add the necessary import + provider override (use the `_FakeRepo` pattern from `first_run_screen_test.dart`).

- [ ] **Step 6: Run tests**

```bash
flutter test
```

Note: the section home test won't render the actual video (no platform), but the body and rail render fine. If the video plugin throws in tests, wrap `VideoBackdrop` usage to no-op when running in test mode by adding to its build method:

```dart
if (kIsWeb || !Platform.isAndroid && !Platform.isIOS) return Image.file(File(widget.posterFilePath), fit: BoxFit.cover);
```

Or — simpler for tests — accept a `videoEnabled` widget param that defaults to true. For now: run the test and if `VideoPlayer` throws in test, add `MethodChannelMock` or skip the test on widget-test platform. Document this and move on; the integration test (Task 25) covers real playback on a device.

Expected: section home test PASSES the intro and rail assertions. Skip the visual video check.

- [ ] **Step 7: Stage**

```bash
git add lib/ui/section_home/ test/ui/section_home_screen_test.dart lib/router/app_router.dart test/router/app_router_test.dart
```

---

### Task 20: Sub-topic story screen

**Files:**
- Create: `lib/ui/sub_topic/slide_view.dart`, `lib/ui/sub_topic/pagination_dots.dart`, `lib/ui/sub_topic/sub_topic_screen.dart`
- Test: `test/ui/sub_topic_screen_test.dart`
- Modify: `lib/router/app_router.dart`

- [ ] **Step 1: Write the failing widget test**

Create `test/ui/sub_topic_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/slide.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/sub_topic/sub_topic_screen.dart';

class _FakeRepo implements ContentRepository {
  @override
  Future<LoadedContent> load() async => LoadedContent(
        sectionsIndex: const SectionsIndex(sections: []),
        sectionsById: {
          'entomology': Section(
            id: 'entomology', title: 'Entomology', intro: '',
            video: 'v.mp4', poster: 'p.jpg', accent: const Color(0xFFC8581F),
            subTopicIds: const ['sub_beetles'],
          ),
        },
      );
  @override
  Future<SubTopic> loadSubTopic({required String sectionId, required String subTopicId}) async =>
      const SubTopic(id: 'sub_beetles', title: 'Beetles', intro: 'Order Coleoptera...', slides: [
        Slide(image: 'images/01.jpg', title: 'Jewel Beetle', body: 'Family Buprestidae.'),
        Slide(image: 'images/02.jpg', title: 'Dung Beetles', body: 'Scarabaeidae.'),
      ]);
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) => '/tmp/$relativeAssetPath';
  @override
  String resolveSubTopicAssetPath(String sectionId, String subTopicId, String relativeAssetPath) =>
      '/tmp/$sectionId/$subTopicId/$relativeAssetPath';
  @override
  Future<void> resetFromBundle() async {}
}

void main() {
  testWidgets('shows slide titles and pagination', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [contentRepositoryProvider.overrideWithValue(_FakeRepo())],
        child: const MaterialApp(
          home: SubTopicScreen(sectionId: 'entomology', topicId: 'sub_beetles'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Beetles'), findsOneWidget);
    expect(find.text('Jewel Beetle'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```bash
flutter test test/ui/sub_topic_screen_test.dart
```

Expected: FAIL.

- [ ] **Step 3: Implement `slide_view.dart`**

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import '../../models/slide.dart';

class SlideView extends StatelessWidget {
  const SlideView({super.key, required this.slide, required this.imageFilePath});
  final Slide slide;
  final String imageFilePath;

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(Tokens.cardRadius),
      child: Image.file(File(imageFilePath), fit: BoxFit.cover),
    );
    final text = Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(slide.title, style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 16),
          Container(width: 48, height: 3, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(height: 20),
          Text(slide.body, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
    if (orientation == Orientation.landscape) {
      return Row(
        children: [
          Expanded(child: Padding(padding: const EdgeInsets.all(32), child: image)),
          Expanded(child: text),
        ],
      );
    }
    return Column(
      children: [
        Expanded(child: Padding(padding: const EdgeInsets.all(24), child: image)),
        Expanded(child: text),
      ],
    );
  }
}
```

- [ ] **Step 4: Implement `pagination_dots.dart`**

```dart
import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class PaginationDots extends StatelessWidget {
  const PaginationDots({super.key, required this.count, required this.activeIndex});
  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive ? Theme.of(context).colorScheme.secondary : Tokens.warmCharcoalMuted,
          ),
        );
      }),
    );
  }
}
```

- [ ] **Step 5: Implement `sub_topic_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'pagination_dots.dart';
import 'slide_view.dart';

class SubTopicScreen extends ConsumerStatefulWidget {
  const SubTopicScreen({super.key, required this.sectionId, required this.topicId});
  final String sectionId;
  final String topicId;

  @override
  ConsumerState<SubTopicScreen> createState() => _SubTopicScreenState();
}

class _SubTopicScreenState extends ConsumerState<SubTopicScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final accent = section?.accent ?? Tokens.amber;
    final repo = ref.read(contentRepositoryProvider);

    return Theme(
      data: AppTheme.build(sectionAccent: accent),
      child: Scaffold(
        backgroundColor: Tokens.parchment,
        body: SafeArea(
          child: FutureBuilder(
            future: repo.loadSubTopic(sectionId: widget.sectionId, subTopicId: widget.topicId),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final topic = snap.data!;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          iconSize: 32,
                          tooltip: 'Back',
                          onPressed: () => context.go(Routes.section(widget.sectionId)),
                        ),
                        const SizedBox(width: 8),
                        Text(topic.title, style: Theme.of(context).textTheme.headlineLarge),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemCount: topic.slides.length,
                      itemBuilder: (context, i) {
                        final slide = topic.slides[i];
                        return SlideView(
                          slide: slide,
                          imageFilePath: repo.resolveSubTopicAssetPath(
                            widget.sectionId, widget.topicId, slide.image,
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: PaginationDots(count: topic.slides.length, activeIndex: _index),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
```

- [ ] **Step 6: Wire route**

In `lib/router/app_router.dart`, replace `_SubTopicStub`:

```dart
import '../ui/sub_topic/sub_topic_screen.dart';

// inside the GoRoute with path ':topicId':
builder: (context, state) {
  final sid = state.pathParameters['sectionId']!;
  final tid = state.pathParameters['topicId']!;
  return SubTopicScreen(sectionId: sid, topicId: tid);
},
```

Remove the `_SubTopicStub` class.

- [ ] **Step 7: Run tests**

```bash
flutter test
```

Expected: PASS.

- [ ] **Step 8: Stage**

```bash
git add lib/ui/sub_topic/ test/ui/sub_topic_screen_test.dart lib/router/app_router.dart
```

---

### Task 21: Admin screen

**Files:**
- Create: `lib/ui/admin/pin_pad.dart`, `lib/ui/admin/admin_screen.dart`
- Test: `test/ui/admin_screen_test.dart`
- Modify: `lib/router/app_router.dart`

- [ ] **Step 1: Implement `pin_pad.dart`**

```dart
import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.expectedPin, required this.onSuccess});
  final String expectedPin;
  final VoidCallback onSuccess;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _entered = '';
  String? _error;

  void _press(String digit) {
    setState(() {
      _entered = (_entered + digit).substring(0, _entered.length + 1 > 4 ? 4 : _entered.length + 1);
      _error = null;
    });
    if (_entered.length == 4) _submit();
  }

  void _submit() {
    if (_entered == widget.expectedPin) {
      widget.onSuccess();
    } else {
      setState(() {
        _entered = '';
        _error = 'Incorrect PIN';
      });
    }
  }

  void _clear() => setState(() {
        _entered = '';
        _error = null;
      });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Enter admin PIN', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final filled = i < _entered.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? Tokens.brickRed : Tokens.parchmentDim,
              ),
            );
          }),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 24),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', 'CLR'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final cell in row)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: SizedBox(
                      width: Tokens.minTouchTarget,
                      height: Tokens.minTouchTarget,
                      child: cell.isEmpty
                          ? const SizedBox.shrink()
                          : OutlinedButton(
                              onPressed: cell == 'CLR' ? _clear : () => _press(cell),
                              child: Text(cell),
                            ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
```

- [ ] **Step 2: Implement `admin_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme/tokens.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'pin_pad.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  bool _unlocked = false;

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(tabletConfigProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            final id = configAsync.valueOrNull?.homeSectionId;
            context.go(id == null ? Routes.firstRun : Routes.section(id));
          },
        ),
      ),
      body: configAsync.when(
        data: (config) => _unlocked
            ? _Form(config: config)
            : Center(
                child: PinPad(
                  expectedPin: config.adminPin,
                  onSuccess: () => setState(() => _unlocked = true),
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.config});
  final dynamic config;
  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late String _sectionId = widget.config.homeSectionId as String? ?? K.sectionIds.first;
  late int _idleSeconds = widget.config.idleDuration.inSeconds as int;
  final _pinController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final indexAsync = ref.watch(contentProvider);
    return Padding(
      padding: const EdgeInsets.all(Tokens.screenPadding),
      child: indexAsync.when(
        data: (loaded) => ListView(
          children: [
            const Text('This tablet represents'),
            DropdownButton<String>(
              value: _sectionId,
              isExpanded: true,
              onChanged: (v) => setState(() => _sectionId = v!),
              items: [
                for (final s in loaded.sectionsIndex.sections)
                  DropdownMenuItem(value: s.id, child: Text(s.title)),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Idle timeout (seconds)'),
            Slider(
              min: 30,
              max: 300,
              divisions: 27,
              label: '$_idleSeconds s',
              value: _idleSeconds.toDouble(),
              onChanged: (v) => setState(() => _idleSeconds = v.round()),
            ),
            const SizedBox(height: 24),
            const Text('Change admin PIN (leave blank to keep current)'),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                await widget.config.setHomeSectionId(_sectionId);
                await widget.config.setIdleDurationSeconds(_idleSeconds);
                if (_pinController.text.length == 4) {
                  await widget.config.setAdminPin(_pinController.text);
                }
                ref.invalidate(tabletConfigProvider);
                if (!context.mounted) return;
                context.go(Routes.section(_sectionId));
              },
              child: const Text('Save'),
            ),
            const SizedBox(height: 48),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Reset content from bundled defaults'),
              style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Reset content?'),
                    content: const Text('Wipes the external content folder and re-seeds from the APK bundle.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(contentRepositoryProvider).resetFromBundle();
                  ref.invalidate(contentProvider);
                }
              },
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }
}
```

- [ ] **Step 3: Wire route**

In `lib/router/app_router.dart`, replace `_AdminStub` with `AdminScreen`:

```dart
import '../ui/admin/admin_screen.dart';

GoRoute(
  path: Routes.admin,
  builder: (context, state) => const AdminScreen(),
),
```

Remove the `_AdminStub` class.

- [ ] **Step 4: Write a smoke widget test**

Create `test/ui/admin_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/ui/admin/admin_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('PIN gate blocks form until correct PIN', (tester) async {
    SharedPreferences.setMockInitialValues({'admin_pin': '4321'});
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AdminScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enter admin PIN'), findsOneWidget);

    for (final d in '4321'.split('')) {
      await tester.tap(find.widgetWithText(OutlinedButton, d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
  });
}
```

- [ ] **Step 5: Run tests**

```bash
flutter test test/ui/admin_screen_test.dart
```

Expected: PASS. (You may need to wrap the Form contents in a smaller area; if it lays out off-screen, the test should still find the Save button.)

- [ ] **Step 6: Stage**

```bash
git add lib/ui/admin/ test/ui/admin_screen_test.dart lib/router/app_router.dart
```

---

## Phase 8 — Idle wiring & polish

### Task 22: Real IdleListener

Replace the stub from Task 13.

**Files:**
- Modify: `lib/ui/common/idle_listener.dart`

- [ ] **Step 1: Replace the stub**

Overwrite `lib/ui/common/idle_listener.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../router/routes.dart';
import '../../state/providers.dart';

class IdleListener extends ConsumerStatefulWidget {
  const IdleListener({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<IdleListener> createState() => _IdleListenerState();
}

class _IdleListenerState extends ConsumerState<IdleListener> with WidgetsBindingObserver {
  late final VoidCallback _idleHandler;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final controller = ref.read(idleTimerControllerProvider);
    _idleHandler = () => _onIdle();
    controller.addListener(_idleHandler);
    // Sync configured duration once it's loaded.
    Future(() async {
      final config = await ref.read(tabletConfigProvider.future);
      controller.updateDuration(config.idleDuration);
      controller.start();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ref.read(idleTimerControllerProvider).removeListener(_idleHandler);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onIdle();
  }

  Future<void> _onIdle() async {
    final config = await ref.read(tabletConfigProvider.future);
    final id = config.homeSectionId;
    if (id == null) return; // first-run will handle
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    router.go(Routes.section(id));
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => ref.read(idleTimerControllerProvider).reset(),
      child: widget.child,
    );
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze
flutter test
```

Expected: PASS.

- [ ] **Step 3: Stage**

```bash
git add lib/ui/common/idle_listener.dart
```

---

### Task 23: Transition wiring (shared-axis + fade-through)

`go_router` supports custom transitions via `pageBuilder`. Wire shared-axis for section → sub-topic and fade-through for section → section.

**Files:**
- Modify: `lib/router/app_router.dart`
- Create: `lib/ui/common/transitions.dart`

- [ ] **Step 1: Create transition helpers**

Create `lib/ui/common/transitions.dart`:

```dart
import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

CustomTransitionPage<T> sharedAxisPage<T>({required GoRouterState state, required Widget child}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.horizontal,
        child: child,
      );
    },
  );
}

CustomTransitionPage<T> fadeThroughPage<T>({required GoRouterState state, required Widget child}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeThroughTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: child,
      );
    },
  );
}
```

- [ ] **Step 2: Use them in router**

Update `lib/router/app_router.dart`:
- Replace each `GoRoute(builder: ...)` with `pageBuilder` where transitions matter
- Section route → `fadeThroughPage` (sibling switch)
- Sub-topic route → `sharedAxisPage` (forward navigation)
- Admin and first-run → default (no special transition)

Example change for the section route:

```dart
GoRoute(
  path: Routes.sectionPattern,
  pageBuilder: (context, state) {
    final id = state.pathParameters['sectionId']!;
    return fadeThroughPage(state: state, child: SectionHomeScreen(sectionId: id));
  },
  routes: [
    GoRoute(
      path: ':topicId',
      pageBuilder: (context, state) {
        final sid = state.pathParameters['sectionId']!;
        final tid = state.pathParameters['topicId']!;
        return sharedAxisPage(state: state, child: SubTopicScreen(sectionId: sid, topicId: tid));
      },
    ),
  ],
),
```

- [ ] **Step 3: Verify**

```bash
flutter analyze
flutter test
```

Expected: PASS.

- [ ] **Step 4: Stage**

```bash
git add lib/ui/common/transitions.dart lib/router/app_router.dart
```

---

## Phase 9 — Content extraction script

### Task 24: Python pptx/docx extraction script

**Files:**
- Create: `scripts/extract_content.py`, `scripts/requirements.txt`, `scripts/README.md`
- One-time build-time only — not part of the app runtime.

- [ ] **Step 1: Create `scripts/requirements.txt`**

```
python-pptx==1.0.2
python-docx==1.1.2
Pillow==10.4.0
```

- [ ] **Step 2: Create `scripts/extract_content.py`**

```python
"""
Extract content from the museum's pptx/docx files into the bundled
assets/content/ tree.

Usage:
  python3 -m venv .venv && source .venv/bin/activate
  pip install -r scripts/requirements.txt
  python scripts/extract_content.py \
    --source /Users/chumamhango/Documents/Mosi-oa-tunia-presentations \
    --videos /Users/chumamhango/Documents/Mosi-oa-tunia-presentations/drive-download-20260515T120307Z-3-001 \
    --out assets/content

This produces a rough draft. Each pptx maps to one section. Slide clusters
become sub-topics — you must regroup them by hand after running.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
from pathlib import Path

from pptx import Presentation
from PIL import Image
import io


# Maps source filename -> (section_id, expected video filename)
PPTX_TO_SECTION = {
    "David Livingstone PPT.pptx": ("david_livingstone", "David Livingstone-2.mp4"),
    "JICA Entomology content.pptx": ("entomology", "Entomology.mp4"),
    "Botany content with flowchart.pptx": ("plant_diversity", "Plant Diversity.mp4"),
    # Add ethnography / snakes_gallery here when their pptx files exist.
}

SECTION_TITLES = {
    "david_livingstone": "David Livingstone",
    "entomology": "Entomology",
    "ethnography": "Ethnography",
    "plant_diversity": "Plant Diversity",
    "snakes_gallery": "Snakes Gallery",
}

SECTION_ACCENTS = {
    "david_livingstone": "#8C5A2B",
    "entomology": "#C8581F",
    "ethnography": "#A8312D",
    "plant_diversity": "#5A7A2F",
    "snakes_gallery": "#7A4A24",
}


def slug(text: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    return s or "untitled"


def extract_slide_text(slide) -> tuple[str, str]:
    """Returns (title, body) from a slide's text frames."""
    title = ""
    body_parts: list[str] = []
    for shape in slide.shapes:
        if not shape.has_text_frame:
            continue
        for para in shape.text_frame.paragraphs:
            text = " ".join(run.text for run in para.runs).strip()
            if not text:
                continue
            if not title and shape.is_placeholder and shape.placeholder_format.idx == 0:
                title = text
            else:
                body_parts.append(text)
    if not title and body_parts:
        title = body_parts.pop(0)
    return title or "Untitled", " ".join(body_parts)


def extract_slide_images(slide, dest_dir: Path, slide_index: int) -> list[str]:
    """Saves all picture shapes to dest_dir, returns list of relative paths."""
    paths: list[str] = []
    img_no = 1
    for shape in slide.shapes:
        if shape.shape_type != 13:  # MSO_SHAPE_TYPE.PICTURE
            continue
        try:
            image = shape.image
            ext = image.ext.lower() if image.ext else "jpg"
            if ext == "jpeg":
                ext = "jpg"
            filename = f"slide{slide_index:02d}_{img_no:02d}.{ext}"
            (dest_dir / filename).write_bytes(image.blob)
            paths.append(f"images/{filename}")
            img_no += 1
        except Exception as e:
            print(f"  ! could not extract image on slide {slide_index}: {e}")
    return paths


def process_pptx(pptx_path: Path, out_section_dir: Path, section_id: str):
    print(f"Processing {pptx_path.name} -> {section_id}")
    pres = Presentation(pptx_path)
    out_section_dir.mkdir(parents=True, exist_ok=True)

    # One sub-topic per slide (rough draft). Curator regroups manually after.
    sub_topic_ids: list[str] = []
    for i, slide in enumerate(pres.slides, start=1):
        title, body = extract_slide_text(slide)
        topic_id = f"sub_{i:02d}_{slug(title)[:30]}"
        topic_dir = out_section_dir / topic_id
        images_dir = topic_dir / "images"
        images_dir.mkdir(parents=True, exist_ok=True)

        images = extract_slide_images(slide, images_dir, i)
        # Rename to sequential images/01.jpg, 02.jpg ... for predictability
        for n, rel in enumerate(images, start=1):
            old = topic_dir / rel
            new = topic_dir / "images" / f"{n:02d}{old.suffix}"
            if old != new:
                old.rename(new)
        sequential = [f"images/{n:02d}.jpg" for n in range(1, len(images) + 1)] or []

        (topic_dir / "topic.json").write_text(json.dumps({
            "id": topic_id,
            "title": title,
            "intro": "",
        }, indent=2))

        slides_payload = {
            "slides": [
                {"image": img, "title": title, "body": body}
                for img in (sequential or [""])
            ],
        }
        (topic_dir / "slides.json").write_text(json.dumps(slides_payload, indent=2))
        sub_topic_ids.append(topic_id)

    # section.json
    (out_section_dir / "section.json").write_text(json.dumps({
        "id": section_id,
        "title": SECTION_TITLES[section_id],
        "intro": "",
        "video": "video.mp4",
        "poster": "poster.jpg",
        "accent": SECTION_ACCENTS[section_id],
        "subTopics": sub_topic_ids,
    }, indent=2))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, help="Folder containing the .pptx files")
    ap.add_argument("--videos", required=True, help="Folder containing the section .mp4 files")
    ap.add_argument("--out", required=True, help="assets/content/")
    args = ap.parse_args()

    source = Path(args.source)
    videos = Path(args.videos)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    # sections.json
    sections_payload = {
        "version": 1,
        "sections": [
            {"id": sid, "title": title, "shortTitle": title.split(" ")[0]}
            for sid, title in SECTION_TITLES.items()
        ],
    }
    (out / "sections.json").write_text(json.dumps(sections_payload, indent=2))

    for pptx_name, (section_id, video_name) in PPTX_TO_SECTION.items():
        pptx_path = source / pptx_name
        if not pptx_path.exists():
            print(f"WARN missing {pptx_path}")
            continue
        section_dir = out / section_id
        process_pptx(pptx_path, section_dir, section_id)
        video_src = videos / video_name
        if video_src.exists():
            shutil.copy(video_src, section_dir / "video.mp4")
        # Poster: first image from the first sub-topic, if any
        first_img = next(section_dir.rglob("images/01.jpg"), None)
        if first_img:
            shutil.copy(first_img, section_dir / "poster.jpg")

    print("Done. Hand-curate the result before shipping.")


if __name__ == "__main__":
    main()
```

- [ ] **Step 3: Create `scripts/README.md`**

```markdown
# Content extraction

This is a **one-time build-time** script. It does NOT run on the tablet.

## Run

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r scripts/requirements.txt

python scripts/extract_content.py \
  --source "/Users/chumamhango/Documents/Mosi-oa-tunia-presentations" \
  --videos "/Users/chumamhango/Documents/Mosi-oa-tunia-presentations/drive-download-20260515T120307Z-3-001" \
  --out assets/content
```

After running:
1. The result is a **rough draft** — one sub-topic per slide. You must regroup slides into meaningful sub-topics by editing `section.json`'s `subTopics` array and moving/merging the per-slide folders.
2. Hand-edit `topic.json` titles, `slides.json` body text (slide bullets read poorly verbatim).
3. Commit the cleaned `assets/content/` tree as the source of truth. Re-running the script clobbers your edits.

## Adding ethnography / snakes_gallery later

These don't have pptx yet in the source folder. When they arrive, add an entry to `PPTX_TO_SECTION` in `extract_content.py` and re-run for those two sections only (delete the existing folder first if you want a fresh draft).
```

- [ ] **Step 4: Stage**

```bash
git add scripts/
```

(Do not run the script yet — content extraction is up to the user when they're ready. The hand-written sample in Task 7 is enough for development.)

---

## Phase 10 — Integration test

### Task 25: Critical visitor flow integration test

**Files:**
- Create: `integration_test/visitor_flow_test.dart`
- Create: `test_driver/integration_test.dart`

This test runs on a device or emulator. It exercises the full path: launch → first-run pick section → land on section home → tap sub-topic → swipe slides → back to section home → wait for idle reset.

- [ ] **Step 1: Create `test_driver/integration_test.dart`**

```dart
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
```

- [ ] **Step 2: Create `integration_test/visitor_flow_test.dart`**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:livingstone_museum/app.dart';
import 'package:livingstone_museum/ui/first_run/first_run_screen.dart';
import 'package:livingstone_museum/ui/section_home/section_home_screen.dart';
import 'package:livingstone_museum/ui/sub_topic/sub_topic_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('full visitor flow: first-run -> section -> sub-topic -> swipe -> back', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: LivingstoneMuseumApp()));
    await tester.pumpAndSettle();
    expect(find.byType(FirstRunScreen), findsOneWidget);

    await tester.tap(find.text('Entomology'));
    await tester.pumpAndSettle();
    expect(find.byType(SectionHomeScreen), findsOneWidget);
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);

    // Tap sub_beetles card
    await tester.tap(find.text('Beetles'));
    await tester.pumpAndSettle();
    expect(find.byType(SubTopicScreen), findsOneWidget);
    expect(find.text('Jewel Beetle'), findsOneWidget);

    // Swipe to next slide
    await tester.drag(find.text('Family Buprestidae — brilliantly iridescent beetles that bore into wood as larvae.'),
        const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Dung Beetles'), findsOneWidget);

    // Back to section home
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SectionHomeScreen), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run on a connected device or emulator**

```bash
flutter test integration_test/visitor_flow_test.dart -d <device-id>
```

Expected: PASS. (List devices with `flutter devices`.)

If no Android device is available, this test can be deferred — the unit and widget tests cover most logic. Mention this clearly when handing off.

- [ ] **Step 4: Stage**

```bash
git add integration_test/ test_driver/
```

---

## Phase 11 — Final pass

### Task 26: Lint, format, and analyze

- [ ] **Step 1: Format**

```bash
dart format lib/ test/ integration_test/
```

- [ ] **Step 2: Analyze**

```bash
flutter analyze
```

Expected: no warnings, no errors.

- [ ] **Step 3: Run the full test suite**

```bash
flutter test
```

Expected: all PASS.

- [ ] **Step 4: Stage any reformatting**

```bash
git add lib/ test/ integration_test/
```

---

### Task 27: Manual smoke on a real tablet

This is a **manual checklist**, not an automated test. Run before the user commits.

- [ ] Connect an Android tablet (Android 9+) via USB; `flutter devices` shows it
- [ ] `flutter run --release -d <device-id>` — verify the APK installs and launches
- [ ] First-run screen appears; pick **Entomology**
- [ ] Section home loads, **Entomology video plays full-bleed with audio**
- [ ] Top bar fades after 5s; tap anywhere brings it back
- [ ] Tap **Beetles** card → smooth shared-axis forward transition
- [ ] Swipe slides; pagination dots animate
- [ ] Tap back → smooth shared-axis backward transition to section home
- [ ] Tap **Snakes** in the bottom rail → fade-through transition; Snakes video plays
- [ ] Tap **Insects** in the bottom rail → returns to Entomology
- [ ] Long-press logo → PIN pad → enter 4321 → admin form
- [ ] Change idle timeout to 30s, save
- [ ] Return to section home; do nothing for 30s — confirm the app resets to **Entomology** (the configured home) even though we were viewing Snakes last
- [ ] Rotate the tablet 90° mid-video — layout reflows, video continues
- [ ] Plug tablet into computer; verify `/storage/emulated/0/Android/data/zm.org.livingstonemuseum.livingstone_museum/files/content/` is visible and editable via the Files app

---

## Spec coverage notes

- **§3 Decision: Location-aware tablets** → Task 14 (first-run picks section), Task 21 (admin can change), Task 22 (idle resets to home section)
- **§3 Decision: Hybrid (D) content shape** → Task 19 (section home with sub-topic cards), Task 20 (story slides)
- **§3 Decision: Content from pptx via script** → Task 24
- **§3 Decision: Auto-rotate** → Task 13 (`SystemChrome` allows all orientations), Tasks 19/20 (orientation-aware layouts)
- **§3 Decision: Sound on by default** → Task 15 (`VideoPlayerController` plays at default device volume; not muted)
- **§3 Decision: 120s idle, hard reset** → Tasks 9, 22 (controller + listener)
- **§3 Decision: English only, structurable for i18n** → JSON shapes have no language key; adding `content.<lang>.json` later is non-breaking
- **§3 Decision: 2-level cap** → Router only has `/section/:id/:topicId`; no deeper route exists
- **§3 Decision: PIN-protected admin** → Task 21
- **§3 Decision: Drop-in folder updates** → Task 6 (ContentRepository reads from external dir, seeds from bundle)
- **§3 Decision: No analytics** → No analytics code in any task
- **§4 Architecture: Riverpod / go_router / video_player / animations** → All wired through Tasks 1, 8, 11, 12, 23
- **§5 Content model: folder layout, JSON shapes** → Tasks 4 (models), 6 (repository), 7 (sample), 24 (extraction)
- **§5.3 First-run seeding** → Task 6, step 4 (`_seedFromBundle`)
- **§6.1–6.4 Screens** → Tasks 14, 15–19, 20, 21
- **§7 Idle lifecycle** → Tasks 9, 22
- **§8 Theme tokens, per-section accent, motion** → Tasks 2, 23
- **§9 Error handling** → Task 6 (graceful fallback), Task 19 (loading/error states), Task 21 (PIN error)
- **§10 Testing strategy** → Tasks 4, 5, 6, 9, 12, 14, 19, 20, 21, 25

## Open spec items deliberately left to content authoring (out of scope for this plan)

- Final sub-topic ordering and titles (curator decides during content cleanup)
- Real intro text per section (curator writes)
- Final default admin PIN (museum staff sets via admin screen on first deploy)
- Locked kiosk mode at the OS level (handled in deployment runbook, not in the app)

---

**Plan complete and saved to `docs/superpowers/plans/2026-05-16-livingstone-museum-kiosk.md`. Two execution options:**

**1. Subagent-Driven (recommended)** — I dispatch a fresh subagent per task, review between tasks, fast iteration.

**2. Inline Execution** — Execute tasks in this session using executing-plans, batch execution with checkpoints.

**Which approach?**
