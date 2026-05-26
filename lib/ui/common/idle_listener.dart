import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/tablet_config.dart';
import '../../router/app_router.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';

class IdleListener extends ConsumerStatefulWidget {
  const IdleListener({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<IdleListener> createState() => _IdleListenerState();
}

class _IdleListenerState extends ConsumerState<IdleListener>
    with WidgetsBindingObserver {
  late final VoidCallback _idleHandler;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final controller = ref.read(idleTimerControllerProvider);
    _idleHandler = () => _onIdle();
    controller.addListener(_idleHandler);
    // Initial duration sync: as soon as the tablet config first loads, push
    // its idleDuration into the controller and arm the timer. Subsequent
    // updates (admin save → invalidate) are picked up by the ref.listen in
    // build() — fireImmediately would do both, but it's Riverpod 3.x only.
    Future(() async {
      final config = await ref.read(tabletConfigProvider.future);
      if (!mounted) return;
      controller.updateDuration(config.idleDuration);
      controller.reset();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ref.read(idleTimerControllerProvider).removeListener(_idleHandler);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Skip the auto-route-home when something legitimately backgrounded us —
    // e.g. the file picker on the admin screen, which pauses the idle timer
    // for its duration. Otherwise pressing back from the picker would dump
    // the user out of admin onto the section home.
    if (ref.read(idleTimerControllerProvider).isPaused) return;
    _onIdle();
  }

  Future<void> _onIdle() async {
    final config = await ref.read(tabletConfigProvider.future);
    final id = config.homeSectionId;
    if (id == null) return; // first-run will handle
    if (!mounted) return;
    // Apply the looping video's idle-reset rule before any navigation, so the
    // video state is correct by the time the home section rebuilds. See spec
    // `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §6.
    await ref.read(videoControllerCacheProvider).applyIdleReset();
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    router.go(Routes.section(id));
  }

  @override
  Widget build(BuildContext context) {
    // Re-sync the controller whenever the admin saves a new idle timeout.
    // The admin form calls ref.invalidate(tabletConfigProvider) after Save,
    // which re-runs the provider and fires this listener with the new value.
    ref.listen<AsyncValue<TabletConfig>>(
      tabletConfigProvider,
      (prev, next) {
        final config = next.valueOrNull;
        if (config == null) return;
        final controller = ref.read(idleTimerControllerProvider);
        controller.updateDuration(config.idleDuration);
        controller.reset();
      },
    );
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => ref.read(idleTimerControllerProvider).reset(),
      child: widget.child,
    );
  }
}
