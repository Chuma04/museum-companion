import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    // Sync configured duration once it's loaded.
    Future(() async {
      final config = await ref.read(tabletConfigProvider.future);
      controller.updateDuration(config.idleDuration);
      controller.start();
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
    if (state == AppLifecycleState.resumed) _onIdle();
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
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => ref.read(idleTimerControllerProvider).reset(),
      child: widget.child,
    );
  }
}
