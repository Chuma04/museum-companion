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
  String resolveSubTopicThumbnailPath(String sectionId, String topicId) =>
      '/tmp/poster.jpg';
}

// Pumps the SectionHomeScreen and lets the async content provider resolve.
// We cannot use `pumpAndSettle()` because the new screen renders two IdleHint
// pulses with perpetually-repeating ripple animations.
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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

// Tap at a screen coordinate. Tap zones sit below the panel layer in the
// stack, so a tap above the panel's bottom band hits the zone.
Future<void> _tapAtRatio(
  WidgetTester tester,
  double xRatio, {
  double yRatio = 0.4,
}) async {
  final size = tester.getSize(find.byType(SectionHomeScreen));
  await tester.tapAt(Offset(size.width * xRatio, size.height * yRatio));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

// Drains the overlay fade timer (K.overlayVisibleDuration) when a panel opens.
Future<void> _drainFadeTimer(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 13));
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
    // Tap roughly the middle of the right zone, above the panel band.
    await _tapAtRatio(tester, 0.75);
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    await _drainFadeTimer(tester);
  });

  testWidgets('tapping the left 40% opens the controls panel',
      (tester) async {
    await _pumpScreen(tester);
    await _tapAtRatio(tester, 0.20);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.textContaining('Insects of southern Africa'), findsNothing);
    await _drainFadeTimer(tester);
  });

  testWidgets('tapping the opposite zone while a panel is open closes it',
      (tester) async {
    await _pumpScreen(tester);
    // Open sub-topics first.
    await _tapAtRatio(tester, 0.75);
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);
    // Tap the left zone — should close, not open controls.
    await _tapAtRatio(tester, 0.20);
    expect(find.textContaining('Insects of southern Africa'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    await _drainFadeTimer(tester);
  });

  testWidgets(
      'a drag inside the open panel resets the overlay fade timer',
      (tester) async {
    await _pumpScreen(tester);
    await _tapAtRatio(tester, 0.75);
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);

    // 10 s elapse — still short of the 12 s fade.
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);

    // Simulate a scroll-style drag inside the panel band.
    final size = tester.getSize(find.byType(SectionHomeScreen));
    final gesture = await tester.startGesture(
      Offset(size.width * 0.7, size.height * 0.85),
    );
    await gesture.moveBy(const Offset(-60, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    // 10 s after drag — timer was reset, panel still open.
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);

    // 3 s later → 12 s since drag, panel closes.
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('Insects of southern Africa'), findsNothing);
  });
}
