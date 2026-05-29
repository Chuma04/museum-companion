import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/router/app_router.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/first_run/first_run_screen.dart';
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
            intro: '',
            video: 'v.mp4',
            poster: 'p.jpg',
            accent: Color(0xFFC8581F),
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
  group('App router', () {
    testWidgets('routes to /first-run when home section is not set',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [contentRepositoryProvider.overrideWithValue(_FakeRepo())],
          child: _Harness(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FirstRunScreen), findsOneWidget);
    });

    testWidgets('routes to section home when home section is set',
        (tester) async {
      SharedPreferences.setMockInitialValues({'home_section_id': 'entomology'});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [contentRepositoryProvider.overrideWithValue(_FakeRepo())],
          child: _Harness(),
        ),
      );
      // The section home renders two IdleHint pulses whose ripple animations
      // never complete (they repeat indefinitely while visible). pumpAndSettle
      // would hang on those; pump a fixed window instead, which is enough for
      // the router redirect + initial frame to land.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SectionHomeScreen), findsOneWidget);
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
