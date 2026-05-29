import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/slide.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/ui/sub_topic/sub_topic_screen.dart';

class _FakeRepo implements ContentRepository {
  @override
  Future<LoadedContent> load() async => const LoadedContent(
        sectionsIndex: SectionsIndex(sections: []),
        sectionsById: {
          'entomology': Section(
            id: 'entomology',
            title: 'Entomology',
            intro: '',
            video: 'v.mp4',
            poster: 'p.jpg',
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
      const SubTopic(
        id: 'sub_beetles',
        title: 'Beetles',
        intro: 'Order Coleoptera...',
        slides: [
          Slide(
            image: 'images/01.jpg',
            title: 'Jewel Beetle',
            body: 'Family Buprestidae.',
          ),
          Slide(
            image: 'images/02.jpg',
            title: 'Dung Beetles',
            body: 'Scarabaeidae.',
          ),
        ],
      );
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) =>
      '/tmp/$relativeAssetPath';
  @override
  String resolveSubTopicAssetPath(
    String sectionId,
    String subTopicId,
    String relativeAssetPath,
  ) =>
      '/tmp/$sectionId/$subTopicId/$relativeAssetPath';

  @override
  String resolveSubTopicThumbnailPath(String sectionId, String topicId) =>
      resolveSubTopicAssetPath(sectionId, topicId, 'images/01.jpg');
}

void main() {
  testWidgets('shows slide titles and pagination', (tester) async {
    final router = GoRouter(
      initialLocation: '/section/entomology/sub_beetles',
      routes: [
        GoRoute(
          path: '/section/:sectionId',
          builder: (context, state) => const SizedBox.shrink(),
          routes: [
            GoRoute(
              path: ':topicId',
              builder: (context, state) {
                final sid = state.pathParameters['sectionId']!;
                final tid = state.pathParameters['topicId']!;
                return SubTopicScreen(sectionId: sid, topicId: tid);
              },
            ),
          ],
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
    expect(find.text('Beetles'), findsOneWidget);
    expect(find.text('Jewel Beetle'), findsOneWidget);
    expect(find.text('Swipe for more'), findsOneWidget);
    // Drain any pending timers (e.g., AnimatedContainer in PaginationDots).
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('snakes gallery uses Specie labels and compact pagination',
      (tester) async {
    final manySlides = List.generate(
      70,
      (i) => Slide(
        image: 'images/01.jpg',
        title: 'Slide ${i + 1}',
        body: 'Body $i',
      ),
    );
    final repo = _SnakesFakeRepo(slides: manySlides);
    final router = GoRouter(
      initialLocation: '/section/snakes_gallery/sub_02_puff_adder',
      routes: [
        GoRoute(
          path: '/section/:sectionId',
          builder: (context, state) => const SizedBox.shrink(),
          routes: [
            GoRoute(
              path: ':topicId',
              builder: (context, state) {
                final sid = state.pathParameters['sectionId']!;
                final tid = state.pathParameters['topicId']!;
                return SubTopicScreen(sectionId: sid, topicId: tid);
              },
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [contentRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Previous Specie'), findsOneWidget);
    expect(find.text('Next Specie'), findsOneWidget);
    expect(find.text('1 of 70'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _SnakesFakeRepo implements ContentRepository {
  _SnakesFakeRepo({required this.slides});

  final List<Slide> slides;

  @override
  Future<LoadedContent> load() async => const LoadedContent(
        sectionsIndex: SectionsIndex(sections: []),
        sectionsById: {
          'snakes_gallery': Section(
            id: 'snakes_gallery',
            title: 'Snakes Gallery',
            intro: '',
            video: 'v.mp4',
            poster: 'p.jpg',
            accent: Color(0xFF7A4A24),
            subTopicIds: ['sub_01_black_mamba', 'sub_02_puff_adder', 'sub_03_cobra'],
          ),
        },
      );

  @override
  Future<SubTopic> loadSubTopic({
    required String sectionId,
    required String subTopicId,
  }) async {
    if (subTopicId == 'sub_02_puff_adder') {
      return SubTopic(
        id: subTopicId,
        title: 'Puff Adder',
        intro: '',
        slides: slides,
      );
    }
    return const SubTopic(
      id: 'sub_01_black_mamba',
      title: 'Black Mamba',
      intro: '',
      slides: [
        Slide(image: 'images/01.jpg', title: 'Black Mamba', body: ''),
      ],
    );
  }

  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) =>
      '/tmp/$relativeAssetPath';

  @override
  String resolveSubTopicAssetPath(
    String sectionId,
    String subTopicId,
    String relativeAssetPath,
  ) =>
      '/tmp/$sectionId/$subTopicId/$relativeAssetPath';

  @override
  String resolveSubTopicThumbnailPath(String sectionId, String topicId) =>
      resolveSubTopicAssetPath(sectionId, topicId, 'images/01.jpg');
}
