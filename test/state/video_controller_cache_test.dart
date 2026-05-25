import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/video_controller_cache.dart';
import 'package:livingstone_museum/state/video_reset_decision.dart';

void main() {
  group('VideoControllerCache touched-flag behavior', () {
    test('starts with touchedSinceLastReset = false', () {
      final cache = VideoControllerCache();
      expect(cache.touchedSinceLastReset, isFalse);
    });

    test('markTouched() sets the flag', () {
      final cache = VideoControllerCache();
      cache.markTouched();
      expect(cache.touchedSinceLastReset, isTrue);
    });

    test('applyIdleReset clears the flag and returns noop with no controller',
        () async {
      final cache = VideoControllerCache();
      cache.markTouched();
      final decision = await cache.applyIdleReset();
      expect(decision, VideoResetDecision.noop);
      expect(cache.touchedSinceLastReset, isFalse);
    });

    test('applyIdleReset returns noop and clears flag when flag was false',
        () async {
      final cache = VideoControllerCache();
      final decision = await cache.applyIdleReset();
      expect(decision, VideoResetDecision.noop);
      expect(cache.touchedSinceLastReset, isFalse);
    });
  });
}
