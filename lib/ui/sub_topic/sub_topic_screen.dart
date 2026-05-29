import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../models/sub_topic.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'pagination_dots.dart';
import 'swipe_for_more_hint.dart';
import 'slide_view.dart';
import 'topic_hub_screen.dart';

class SubTopicScreen extends ConsumerStatefulWidget {
  const SubTopicScreen({
    super.key,
    required this.sectionId,
    required this.topicId,
  });

  final String sectionId;
  final String topicId;

  @override
  ConsumerState<SubTopicScreen> createState() => _SubTopicScreenState();
}

class _SubTopicScreenState extends ConsumerState<SubTopicScreen> {
  bool _forward = true;

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final accent = section?.accent ?? Tokens.orangeDeep;
    final repo = ref.read(contentRepositoryProvider);

    return Theme(
      data: AppTheme.build(sectionAccent: accent),
      child: Scaffold(
        backgroundColor: Tokens.parchment,
        body: PageTransitionSwitcher(
          duration: const Duration(milliseconds: 320),
          reverse: !_forward,
          transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
            return SharedAxisTransition(
              animation: primaryAnimation,
              secondaryAnimation: secondaryAnimation,
              transitionType: SharedAxisTransitionType.horizontal,
              child: child,
            );
          },
          child: FutureBuilder<SubTopic>(
            key: ValueKey('${widget.sectionId}-${widget.topicId}'),
            future: repo.loadSubTopic(
              sectionId: widget.sectionId,
              subTopicId: widget.topicId,
            ),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final topic = snap.data!;
              if (topic.isHub) {
                return TopicHubPane(
                  sectionId: widget.sectionId,
                  topic: topic,
                  accent: accent,
                  onBack: () =>
                      context.go(Routes.section(widget.sectionId)),
                );
              }
              return _StoryTopicPane(
                sectionId: widget.sectionId,
                topic: topic,
                accent: accent,
                onJumpToTopic: (newTopicId, isForward) {
                  setState(() => _forward = isForward);
                  context.go(Routes.subTopic(widget.sectionId, newTopicId));
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

String _siblingJumpLabel(String sectionId, SubTopic topic) {
  if (topic.parentId == 'sub_provinces_hub') return 'Province';
  if (sectionId == 'snakes_gallery') return 'Specie';
  return 'Topic';
}

class _StoryTopicPane extends ConsumerStatefulWidget {
  const _StoryTopicPane({
    required this.sectionId,
    required this.topic,
    required this.accent,
    required this.onJumpToTopic,
  });

  final String sectionId;
  final SubTopic topic;
  final Color accent;
  final void Function(String topicId, bool isForward) onJumpToTopic;

  @override
  ConsumerState<_StoryTopicPane> createState() => _StoryTopicPaneState();
}

class _StoryTopicPaneState extends ConsumerState<_StoryTopicPane> {
  final _controller = PageController();
  int _index = 0;
  List<String>? _siblingIds;
  String? _backTopicId;

  @override
  void initState() {
    super.initState();
    _loadNavigation();
  }

  @override
  void didUpdateWidget(_StoryTopicPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topic.id != widget.topic.id) {
      _loadNavigation();
    }
  }

  Future<void> _loadNavigation() async {
    final repo = ref.read(contentRepositoryProvider);
    final section = ref.read(sectionByIdProvider(widget.sectionId));
    List<String> siblings;
    String? backId;
    if (widget.topic.parentId != null) {
      final parent = await repo.loadSubTopic(
        sectionId: widget.sectionId,
        subTopicId: widget.topic.parentId!,
      );
      siblings = parent.children;
      backId = parent.id;
    } else {
      siblings = section?.subTopicIds ?? const [];
      backId = null;
    }
    if (!mounted) return;
    setState(() {
      _siblingIds = siblings;
      _backTopicId = backId;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(contentRepositoryProvider);
    final siblings = _siblingIds;
    final currentIndex = siblings?.indexOf(widget.topic.id) ?? -1;
    final prevTopicId = siblings != null && currentIndex > 0
        ? siblings[currentIndex - 1]
        : null;
    final nextTopicId = (currentIndex >= 0 &&
            siblings != null &&
            currentIndex < siblings.length - 1)
        ? siblings[currentIndex + 1]
        : null;

    void onBack() {
      if (_backTopicId != null) {
        context.go(Routes.subTopic(widget.sectionId, _backTopicId!));
      } else {
        context.go(Routes.section(widget.sectionId));
      }
    }

    final siblingLabel = _siblingJumpLabel(widget.sectionId, widget.topic);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 16, 4),
          child: Row(
            children: [
              IconButton.filledTonal(
                icon: const Icon(Icons.arrow_back_rounded),
                iconSize: 28,
                tooltip: _backTopicId != null ? 'Back to list' : 'Back to section',
                onPressed: onBack,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.topic.title,
                  style: Theme.of(context).textTheme.headlineLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: widget.topic.slides.isEmpty
              ? Center(
                  child: Text(
                    'No slides available.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemCount: widget.topic.slides.length,
                  itemBuilder: (context, i) {
                    final slide = widget.topic.slides[i];
                    return SlideView(
                      slide: slide,
                      imageFilePath: repo.resolveSubTopicAssetPath(
                        widget.sectionId,
                        widget.topic.id,
                        slide.image,
                      ),
                    );
                  },
                ),
        ),
        if (widget.topic.slides.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.topic.slides.length > 1) ...[
                  Center(child: SwipeForMoreHint(color: widget.accent)),
                  const SizedBox(height: 8),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _TopicJumpButton(
                      label: 'Previous $siblingLabel',
                      icon: Icons.arrow_back_rounded,
                      iconOnLeft: true,
                      accent: widget.accent,
                      onPressed: prevTopicId == null
                          ? null
                          : () => widget.onJumpToTopic(prevTopicId, false),
                    ),
                    Expanded(
                      child: Center(
                        child: PaginationDots(
                          count: widget.topic.slides.length,
                          activeIndex: _index,
                        ),
                      ),
                    ),
                    _TopicJumpButton(
                      label: 'Next $siblingLabel',
                      icon: Icons.arrow_forward_rounded,
                      iconOnLeft: false,
                      accent: widget.accent,
                      onPressed: nextTopicId == null
                          ? null
                          : () => widget.onJumpToTopic(nextTopicId, true),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TopicJumpButton extends StatelessWidget {
  const _TopicJumpButton({
    required this.label,
    required this.icon,
    required this.iconOnLeft,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool iconOnLeft;
  final Color accent;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon, size: 22);
    final labelWidget = Text(
      label,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
    return FilledButton.tonal(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: accent.withValues(alpha: 0.15),
        foregroundColor: accent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconOnLeft
            ? [iconWidget, const SizedBox(width: 8), labelWidget]
            : [labelWidget, const SizedBox(width: 8), iconWidget],
      ),
    );
  }
}
