import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../models/section.dart';
import '../../state/providers.dart';
import 'sub_topic_card.dart';

/// The intro paragraph + horizontal card strip on the section home.
class SubTopicsPanel extends ConsumerStatefulWidget {
  const SubTopicsPanel({
    super.key,
    required this.section,
    required this.subTopicTitles,
    required this.resolveThumbnailPath,
    required this.onSubTopicTap,
  });

  final Section section;
  final Map<String, String> subTopicTitles;
  final String Function(String sectionId, String topicId) resolveThumbnailPath;
  final void Function(String topicId) onSubTopicTap;

  @override
  ConsumerState<SubTopicsPanel> createState() => _SubTopicsPanelState();
}

class _SubTopicsPanelState extends ConsumerState<SubTopicsPanel> {
  ScrollController? _scrollController;

  @override
  void initState() {
    super.initState();
    final saved =
        ref.read(sectionHomeTopicsScrollProvider(widget.section.id));
    _scrollController = ScrollController(initialScrollOffset: saved);
    _scrollController!.addListener(_persistScroll);
  }

  @override
  void dispose() {
    _scrollController?.removeListener(_persistScroll);
    _scrollController?.dispose();
    super.dispose();
  }

  void _persistScroll() {
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    ref
        .read(sectionHomeTopicsScrollProvider(widget.section.id).notifier)
        .state = controller.offset;
  }

  String _titleize(String topicId) {
    final clean = topicId.replaceFirst('sub_', '').replaceAll('_', ' ');
    if (clean.isEmpty) return topicId;
    return clean[0].toUpperCase() + clean.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;
    final hasSubTopics = widget.section.subTopicIds.isNotEmpty;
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
              widget.section.intro,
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
            height: 268,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: widget.section.subTopicIds.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, i) {
                final topicId = widget.section.subTopicIds[i];
                final title =
                    widget.subTopicTitles[topicId] ?? _titleize(topicId);
                return SubTopicCard(
                  title: title,
                  thumbnailFilePath:
                      widget.resolveThumbnailPath(widget.section.id, topicId),
                  accent: widget.section.accent,
                  width: 280,
                  height: 268,
                  maxTitleLines: 3,
                  titleSectionHeight: 84,
                  onTap: () => widget.onSubTopicTap(topicId),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
