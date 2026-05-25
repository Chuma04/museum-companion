import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../models/section.dart';
import '../../router/app_router.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'idle_hint.dart';
import 'logo_button.dart';
import 'panel_state.dart';
import 'sub_topics_panel.dart';
import 'top_bar.dart';
import 'video_backdrop.dart';
import 'video_controls_panel.dart';

class SectionHomeScreen extends ConsumerStatefulWidget {
  const SectionHomeScreen({super.key, required this.sectionId});
  final String sectionId;

  @override
  ConsumerState<SectionHomeScreen> createState() => _SectionHomeScreenState();
}

class _SectionHomeScreenState extends ConsumerState<SectionHomeScreen>
    with RouteAware {
  PanelState _panel = PanelState.idle;
  Timer? _fadeTimer;
  PageRoute<dynamic>? _subscribedRoute;

  void _open(PanelState next) {
    if (next == PanelState.idle) {
      _close();
      return;
    }
    setState(() => _panel = next);
    _armFadeTimer();
  }

  void _close() {
    _fadeTimer?.cancel();
    if (_panel != PanelState.idle) {
      setState(() => _panel = PanelState.idle);
    }
  }

  void _armFadeTimer() {
    _fadeTimer?.cancel();
    _fadeTimer = Timer(K.overlayVisibleDuration, _close);
  }

  /// Zone-tap handler. Per spec §4.2, any tap on a zone while a panel is open
  /// closes the panel (it does NOT switch). Only from `idle` does a zone tap
  /// open the corresponding panel.
  void _onZoneTap(PanelState zoneTarget) {
    if (_panel != PanelState.idle) {
      _close();
    } else {
      _open(zoneTarget);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute && route != _subscribedRoute) {
      if (_subscribedRoute != null) routeObserver.unsubscribe(this);
      _subscribedRoute = route;
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    if (_subscribedRoute != null) routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    // Returning from a sub-topic: stay idle. Visitor will tap a zone to bring
    // a panel up.
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final indexAsync = ref.watch(contentProvider);
    if (section == null) {
      return Scaffold(
        body: Center(
          child: indexAsync.when(
            data: (_) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Section "${widget.sectionId}" not found in content bundle.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load content: $e',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
    return Theme(
      data: AppTheme.build(sectionAccent: section.accent),
      child: Scaffold(
        body: indexAsync.when(
          data: (loaded) => _Body(
            section: section,
            subTopicTitles: loaded.subTopicTitles[section.id] ?? const {},
            panel: _panel,
            onLeftZoneTap: () => _onZoneTap(PanelState.controls),
            onRightZoneTap: () => _onZoneTap(PanelState.subtopics),
            onPanelTouch: _armFadeTimer,
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Content error: $e')),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.section,
    required this.subTopicTitles,
    required this.panel,
    required this.onLeftZoneTap,
    required this.onRightZoneTap,
    required this.onPanelTouch,
  });

  final Section section;
  final Map<String, String> subTopicTitles;
  final PanelState panel;
  final VoidCallback onLeftZoneTap;
  final VoidCallback onRightZoneTap;
  final VoidCallback onPanelTouch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(contentRepositoryProvider);
    final overlayVisible = panel != PanelState.idle;
    final videoPath = repo.resolveAssetPath(section.id, section.video);
    final videoMissing = !File(videoPath).existsSync();
    return Stack(
      fit: StackFit.expand,
      children: [
        // Layer: video (full bleed)
        VideoBackdrop(
          sectionId: section.id,
          videoFilePath: videoPath,
          posterFilePath: repo.resolveAssetPath(section.id, section.poster),
        ),
        // Layer: bottom darkening gradient
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.center,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.65),
              ],
            ),
          ),
        ),
        // Layer: invisible tap zones. 40% left = controls; 60% right = topics.
        // Sits below the panel layer in the stack, so taps land here only when
        // they don't hit the open panel.
        Positioned(
          top: 96, // sit below the title bar
          left: 0,
          right: 0,
          bottom: 0,
          child: Row(
            children: [
              Expanded(
                flex: 40,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: onLeftZoneTap,
                ),
              ),
              Expanded(
                flex: 60,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: onRightZoneTap,
                ),
              ),
            ],
          ),
        ),
        // Layer: title bar (fades with panel state)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: SectionTitleBar(
              title: section.title,
              visible: overlayVisible,
            ),
          ),
        ),
        // Layer: swappable panel slot (sub-topics or controls).
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: AnimatedOpacity(
              opacity: overlayVisible ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: IgnorePointer(
                ignoring: !overlayVisible,
                child: Listener(
                  // Any pointer activity inside the panel — taps, drags,
                  // scrolls through the cards, scrubber-thumb dragging — keeps
                  // the panel alive. Re-arm the 5 s fade timer on every event,
                  // not just `onTap`, so a long scroll through the cards
                  // doesn't time out mid-interaction.
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) => onPanelTouch(),
                  onPointerMove: (_) => onPanelTouch(),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: switch (panel) {
                      PanelState.subtopics => SubTopicsPanel(
                          section: section,
                          subTopicTitles: subTopicTitles,
                          resolveThumbnailPath:
                              repo.resolveSubTopicAssetPath,
                          onSubTopicTap: (topicId) {
                            onPanelTouch();
                            context.go(
                              Routes.subTopic(section.id, topicId),
                            );
                          },
                        ),
                      PanelState.controls => const VideoControlsPanel(),
                      PanelState.idle => const SizedBox.shrink(),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        // Layer: two idle hints (Controls bottom-left, Topics bottom-right).
        // Only visible when no panel is open.
        Positioned(
          left: 16,
          bottom: 16,
          child: IdleHint(
            visible: panel == PanelState.idle,
            label: 'Controls',
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: IdleHint(
            visible: panel == PanelState.idle,
            label: 'Topics',
          ),
        ),
        // Layer: logo (always visible top-left)
        Positioned(
          top: 0,
          left: 0,
          child: SafeArea(
            bottom: false,
            child: MuseumLogoButton(
              onAdminLongPress: () => context.go(Routes.admin),
            ),
          ),
        ),
        // Layer: video-missing banner (only if the section's video file is
        // not on disk — guides staff to the Admin → Import videos flow).
        if (videoMissing)
          const Positioned(
            top: 110,
            left: 24,
            right: 24,
            child: SafeArea(
              bottom: false,
              child: Center(child: _VideoMissingBanner()),
            ),
          ),
      ],
    );
  }
}

class _VideoMissingBanner extends StatelessWidget {
  const _VideoMissingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 640),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Tokens.orange.withValues(alpha: 0.65),
          width: 1.2,
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.videocam_off_outlined,
            color: Tokens.orange,
            size: 22,
          ),
          SizedBox(width: 12),
          Flexible(
            child: Text(
              'Video missing for this gallery. Long-press the logo to open '
              'Admin → Import videos.',
              style: TextStyle(
                color: Tokens.parchment,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
