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
import 'slide_view.dart';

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
  // Forward = "Next topic", reverse = "Previous topic". Used to set the
  // shared-axis transition direction.
  bool _forward = true;

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final accent = section?.accent ?? Tokens.orangeDeep;

    final topicIds = section?.subTopicIds ?? const <String>[];
    final currentIndex = topicIds.indexOf(widget.topicId);
    final prevTopicId =
        (currentIndex > 0) ? topicIds[currentIndex - 1] : null;
    final nextTopicId =
        (currentIndex >= 0 && currentIndex < topicIds.length - 1)
            ? topicIds[currentIndex + 1]
            : null;

    return Theme(
      data: AppTheme.build(sectionAccent: accent),
      child: Scaffold(
        backgroundColor: Tokens.parchment,
        // PageTransitionSwitcher swaps the inner content with a shared-axis
        // animation whenever the topicId key changes — this is what gives us
        // a smooth slide between sub-topics, since go_router doesn't animate
        // same-route parameter changes on its own.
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
          child: _TopicPane(
            // Key changes per topic — that's the trigger PageTransitionSwitcher
            // watches to run the animation.
            key: ValueKey('${widget.sectionId}-${widget.topicId}'),
            sectionId: widget.sectionId,
            topicId: widget.topicId,
            accent: accent,
            prevTopicId: prevTopicId,
            nextTopicId: nextTopicId,
            onJumpToTopic: (newTopicId, isForward) {
              setState(() => _forward = isForward);
              context.go(Routes.subTopic(widget.sectionId, newTopicId));
            },
            onBackToSection: () =>
                context.go(Routes.section(widget.sectionId)),
          ),
        ),
      ),
    );
  }
}

/// One sub-topic's worth of content. Lives inside `PageTransitionSwitcher` so
/// it can animate in/out as a unit when the visitor jumps between topics.
class _TopicPane extends ConsumerStatefulWidget {
  const _TopicPane({
    super.key,
    required this.sectionId,
    required this.topicId,
    required this.accent,
    required this.prevTopicId,
    required this.nextTopicId,
    required this.onJumpToTopic,
    required this.onBackToSection,
  });

  final String sectionId;
  final String topicId;
  final Color accent;
  final String? prevTopicId;
  final String? nextTopicId;
  final void Function(String topicId, bool isForward) onJumpToTopic;
  final VoidCallback onBackToSection;

  @override
  ConsumerState<_TopicPane> createState() => _TopicPaneState();
}

class _TopicPaneState extends ConsumerState<_TopicPane> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(contentRepositoryProvider);
    return SafeArea(
      child: FutureBuilder<SubTopic>(
        future: repo.loadSubTopic(
          sectionId: widget.sectionId,
          subTopicId: widget.topicId,
        ),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final topic = snap.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 16, 4),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      icon: const Icon(Icons.arrow_back_rounded),
                      iconSize: 28,
                      tooltip: 'Back to section',
                      onPressed: widget.onBackToSection,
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
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemCount: topic.slides.length,
                  itemBuilder: (context, i) {
                    final slide = topic.slides[i];
                    return SlideView(
                      slide: slide,
                      imageFilePath: repo.resolveSubTopicAssetPath(
                        widget.sectionId,
                        widget.topicId,
                        slide.image,
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _TopicJumpButton(
                      label: 'Previous topic',
                      icon: Icons.arrow_back_rounded,
                      iconOnLeft: true,
                      accent: widget.accent,
                      onPressed: widget.prevTopicId == null
                          ? null
                          : () => widget.onJumpToTopic(
                                widget.prevTopicId!,
                                false,
                              ),
                    ),
                    Expanded(
                      child: Center(
                        child: PaginationDots(
                          count: topic.slides.length,
                          activeIndex: _index,
                        ),
                      ),
                    ),
                    _TopicJumpButton(
                      label: 'Next topic',
                      icon: Icons.arrow_forward_rounded,
                      iconOnLeft: false,
                      accent: widget.accent,
                      onPressed: widget.nextTopicId == null
                          ? null
                          : () => widget.onJumpToTopic(
                                widget.nextTopicId!,
                                true,
                              ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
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
