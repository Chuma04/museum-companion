import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../data/content_repository.dart';
import '../data/tablet_config.dart';
import '../models/section.dart';
import 'idle_timer_controller.dart';
import 'video_controller_cache.dart';

final contentRepositoryProvider =
    Provider<ContentRepository>((ref) => ContentRepository());

final contentProvider = FutureProvider<LoadedContent>((ref) async {
  final repo = ref.watch(contentRepositoryProvider);
  return repo.load();
});

final tabletConfigProvider =
    FutureProvider<TabletConfig>((ref) => TabletConfig.load());

final sectionByIdProvider = Provider.family<Section?, String>((ref, sectionId) {
  final content = ref.watch(contentProvider).valueOrNull;
  return content?.sectionsById[sectionId];
});

/// Horizontal scroll offset for section-home topic cards (restored after back).
final sectionHomeTopicsScrollProvider =
    StateProvider.family<double, String>((ref, sectionId) => 0);

final idleTimerControllerProvider =
    ChangeNotifierProvider<IdleTimerController>((ref) {
  // ChangeNotifierProvider auto-disposes the returned notifier — no need
  // for an explicit ref.onDispose(controller.dispose), which would double-
  // dispose and trip ChangeNotifier's "used after dispose" assert.
  return IdleTimerController(duration: K.defaultIdleDuration);
});

final videoControllerCacheProvider =
    ChangeNotifierProvider<VideoControllerCache>((ref) {
  return VideoControllerCache();
});
