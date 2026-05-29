import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/first_run/first_run_screen.dart';
import 'package:livingstone_museum/ui/onboarding/gallery_video_setup_screen.dart';
import 'package:livingstone_museum/ui/onboarding/section_poster_backdrop.dart';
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
            intro: '',
            video: 'v.mp4',
            poster: 'poster.jpg',
            accent: Color(0xFFC8581F),
            subTopicIds: [],
          ),
          'snakes_gallery': Section(
            id: 'snakes_gallery',
            title: 'Snakes Gallery',
            intro: '',
            video: 'v.mp4',
            poster: 'poster.jpg',
            accent: Color(0xFF7A4A24),
            subTopicIds: [],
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
  String resolveAssetPath(String sectionId, String relativeAssetPath) => '';
  @override
  String resolveSubTopicAssetPath(
    String sectionId,
    String subTopicId,
    String relativeAssetPath,
  ) =>
      '';

  @override
  String resolveSubTopicThumbnailPath(String sectionId, String topicId) => '';
}

void main() {
  testWidgets('shows section choices and navigates to video setup',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final router = GoRouter(
      initialLocation: '/first-run',
      routes: [
        GoRoute(
          path: '/first-run',
          builder: (context, state) => const FirstRunScreen(),
        ),
        GoRoute(
          path: '/setup-video/:sectionId',
          builder: (context, state) {
            final id = state.pathParameters['sectionId']!;
            return GalleryVideoSetupScreen(sectionId: id);
          },
        ),
        GoRoute(
          path: '/section/:sectionId',
          builder: (context, state) => const Scaffold(body: Text('SECTION')),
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
    expect(find.text('Entomology'), findsOneWidget);
    expect(find.byType(SectionPosterBackdrop), findsNWidgets(2));

    await tester.tap(find.text('Entomology'));
    await tester.pumpAndSettle();

    expect(find.byType(GalleryVideoSetupScreen), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_section_id'), isNull);

    await tester.tap(find.byKey(const Key('onboarding_back')));
    await tester.pumpAndSettle();
    expect(find.byType(FirstRunScreen), findsOneWidget);
    expect(prefs.getString('home_section_id'), isNull);

    await tester.tap(find.text('Snakes Gallery'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryVideoSetupScreen), findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('snakes_gallery')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('onboarding_back')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entomology'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();

    expect(
      (await SharedPreferences.getInstance()).getString('home_section_id'),
      'entomology',
    );
    expect(find.text('SECTION'), findsOneWidget);
  });
}
