import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/sub_topic.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import '../section_home/sub_topic_card.dart';

/// Hub topic: intro text + horizontal child cards (parchment, no video).
class TopicHubPane extends ConsumerWidget {
  const TopicHubPane({
    super.key,
    required this.sectionId,
    required this.topic,
    required this.accent,
    required this.onBack,
  });

  final String sectionId;
  final SubTopic topic;
  final Color accent;
  final VoidCallback onBack;

  bool get _cardsAtBottom =>
      topic.id == 'sub_provinces_hub' || topic.id == 'sub_importance_hub';

  bool get _cardsCentered =>
      topic.id == 'sub_threats_hub' || topic.id == 'sub_protected_hub';

  double get _cardWidth {
    if (topic.id == 'sub_protected_hub') return 288;
    if (_cardsAtBottom) return 268;
    if (_cardsCentered) return 272;
    return 248;
  }

  double get _cardHeight {
    if (topic.id == 'sub_protected_hub') return 320;
    if (_cardsAtBottom || _cardsCentered) return 300;
    return 280;
  }

  int get _maxTitleLines =>
      topic.id == 'sub_conservation_hub' ? 3 : 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider).valueOrNull;
    final titles = content?.subTopicTitles[sectionId] ?? const {};
    final repo = ref.read(contentRepositoryProvider);

    final cardStrip = SizedBox(
      height: _cardHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: topic.children.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          final childId = topic.children[i];
          final title = titles[childId] ?? _titleFromId(childId);
          final thumbPath =
              repo.resolveSubTopicThumbnailPath(sectionId, childId);
          return SubTopicCard(
            title: title,
            thumbnailFilePath: thumbPath,
            accent: accent,
            width: _cardWidth,
            height: _cardHeight,
            maxTitleLines: _maxTitleLines,
            titleSectionHeight: topic.id == 'sub_protected_hub'
                ? 88
                : (_maxTitleLines == 3 ? 88 : 76),
            onTap: () => context.go(Routes.subTopic(sectionId, childId)),
          );
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 16, 4),
          child: Row(
            children: [
              IconButton.filledTonal(
                icon: const Icon(Icons.arrow_back_rounded),
                iconSize: 28,
                tooltip: 'Back',
                onPressed: onBack,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  topic.title,
                  style: Theme.of(context).textTheme.headlineLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        if (topic.intro.isNotEmpty)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text(
                topic.intro,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          )
        else if (_cardsCentered)
          const Spacer(),
        if (_cardsCentered)
          Center(child: cardStrip)
        else
          cardStrip,
        if (_cardsCentered) const Spacer(),
        if (_cardsAtBottom) const SizedBox(height: 20),
      ],
    );
  }

  static String _titleFromId(String id) {
    final base = id.replaceFirst(RegExp(r'^sub_\d+_'), '');
    return base
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}
