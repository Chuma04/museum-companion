import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/admin/admin_screen.dart';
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
  testWidgets('PIN gate blocks form until correct PIN', (tester) async {
    SharedPreferences.setMockInitialValues(
      {'admin_pin': '4321', 'home_section_id': 'entomology'},
    );
    // Plan deviation: AdminScreen's close button uses context.go(), so we wrap
    // in MaterialApp.router with a minimal GoRouter so the navigation API is
    // available. Also override contentRepositoryProvider with a fake repo so
    // the form's section dropdown has data to render once unlocked.
    final router = GoRouter(
      initialLocation: '/admin',
      routes: [
        GoRoute(
          path: '/admin',
          builder: (context, state) => const AdminScreen(),
        ),
        GoRoute(
          path: '/first-run',
          builder: (context, state) => const Scaffold(body: Text('FIRST RUN')),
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
    expect(find.text('Enter admin PIN'), findsOneWidget);

    for (final d in '4321'.split('')) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
  });
}
