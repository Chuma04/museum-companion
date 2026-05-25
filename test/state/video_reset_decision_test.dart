import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/video_reset_decision.dart';

void main() {
  group('VideoResetDecision.decide', () {
    test('flag false → noop regardless of play state', () {
      expect(
        VideoResetDecision.decide(touched: false, isPlaying: true),
        VideoResetDecision.noop,
      );
      expect(
        VideoResetDecision.decide(touched: false, isPlaying: false),
        VideoResetDecision.noop,
      );
    });

    test('flag true and playing → noop (keep position, keep playing)', () {
      expect(
        VideoResetDecision.decide(touched: true, isPlaying: true),
        VideoResetDecision.noop,
      );
    });

    test('flag true and paused → seek to zero and play', () {
      expect(
        VideoResetDecision.decide(touched: true, isPlaying: false),
        VideoResetDecision.restart,
      );
    });
  });
}