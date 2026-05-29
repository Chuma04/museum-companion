import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SubTopicsPanel(
            section: section,
            subTopicTitles: const {
              'sub_beetles': 'Beetles',
              'sub_butterflies': 'Butterflies',
            },
            resolveThumbnailPath: (sectionId, topicId) =>
                '/tmp/$topicId/images/01.jpg',
            onSubTopicTap: (_) {},
            ),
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
