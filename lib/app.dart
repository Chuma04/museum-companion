import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'router/app_router.dart';
import 'ui/common/idle_listener.dart';

class LivingstoneMuseumApp extends ConsumerWidget {
  const LivingstoneMuseumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'The Livingstone Museum',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      routerConfig: router,
      builder: (context, child) =>
          IdleListener(child: child ?? const SizedBox.shrink()),
    );
  }
}
