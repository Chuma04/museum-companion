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