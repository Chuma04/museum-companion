import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:livingstone_museum/state/video_controller_cache.dart';
import 'package:livingstone_museum/ui/section_home/video_controls_panel.dart';

void main() {
  testWidgets('renders placeholder time when no controller is initialized',
      (tester) async {
    final cache = VideoControllerCache();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoControllerCacheProvider.overrideWith((ref) => cache),
        ],
        child: const MaterialApp(
          home: Scaffold(body: VideoControlsPanel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Placeholder rendered twice (current / total).
    expect(find.text('--:--'), findsNWidgets(2));
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });

  testWidgets('tapping play/pause calls cache.togglePlayPause (flag flips)',
      (tester) async {
    final cache = VideoControllerCache();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoControllerCacheProvider.overrideWith((ref) => cache),
        ],
        child: const MaterialApp(
          home: Scaffold(body: VideoControlsPanel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(cache.touchedSinceLastReset, isFalse);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    // No controller is attached so the underlying play/pause is a no-op, but
    // the panel should still surface the touch by flipping the flag itself.
    expect(cache.touchedSinceLastReset, isTrue);
  });
}
