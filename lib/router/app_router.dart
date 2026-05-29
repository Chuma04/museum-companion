import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/providers.dart';
import '../ui/admin/admin_screen.dart';
import '../ui/common/transitions.dart';
import '../ui/first_run/first_run_screen.dart';
import '../ui/onboarding/gallery_video_setup_screen.dart';
import '../ui/section_home/section_home_screen.dart';
import '../ui/sub_topic/sub_topic_screen.dart';
import 'routes.dart';

/// Global route observer so screens can be notified when they're popped back
/// to (used by SectionHomeScreen to restart its overlay timer on return from
/// a sub-topic).
final routeObserver = RouteObserver<PageRoute<dynamic>>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    observers: [routeObserver],
    initialLocation: Routes.firstRun,
    redirect: (context, state) async {
      final config = await ref.read(tabletConfigProvider.future);
      final loc = state.matchedLocation;
      if (config.homeSectionId == null &&
          loc != Routes.firstRun &&
          !loc.startsWith('/setup-video/')) {
        return Routes.firstRun;
      }
      if (config.homeSectionId != null &&
          (loc == Routes.firstRun || loc.startsWith('/setup-video/'))) {
        return Routes.section(config.homeSectionId!);
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.firstRun,
        builder: (context, state) => const FirstRunScreen(),
      ),
      GoRoute(
        path: Routes.galleryVideoSetupPattern,
        pageBuilder: (context, state) {
          final id = state.pathParameters['sectionId']!;
          return fadeThroughPage(
            state: state,
            child: GalleryVideoSetupScreen(sectionId: id),
          );
        },
      ),
      GoRoute(
        path: Routes.sectionPattern,
        pageBuilder: (context, state) {
          final id = state.pathParameters['sectionId']!;
          // Default material transition keeps the logo Hero flight smooth
          // from onboarding (top-right) to home (top-left).
          return MaterialPage<void>(
            key: state.pageKey,
            child: SectionHomeScreen(sectionId: id),
          );
        },
        routes: [
          GoRoute(
            path: ':topicId',
            pageBuilder: (context, state) {
              final sid = state.pathParameters['sectionId']!;
              final tid = state.pathParameters['topicId']!;
              return sharedAxisPage(
                state: state,
                child: SubTopicScreen(sectionId: sid, topicId: tid),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: Routes.admin,
        builder: (context, state) => const AdminScreen(),
      ),
    ],
  );
});
