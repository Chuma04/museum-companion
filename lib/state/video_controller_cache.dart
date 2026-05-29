import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import 'video_reset_decision.dart';

class VideoControllerCache extends ChangeNotifier {
  VideoPlayerController? _current;
  String? _currentKey;
  bool _touchedSinceLastReset = false;

  bool get touchedSinceLastReset => _touchedSinceLastReset;

  /// The currently cached controller, if any. Returned by `get()` once
  /// initialized; exposed for read access (e.g. the controls panel needs to
  /// attach a `ValueListenableBuilder` to it).
  VideoPlayerController? get current => _current;

  Future<VideoPlayerController> get({
    required String key,
    required String filePath,
  }) async {
    if (_currentKey == key && _current != null) return _current!;
    await _current?.dispose();
    final controller = VideoPlayerController.file(File(filePath))
      ..setLooping(true).ignore();
    await controller.initialize();
    _current = controller;
    _currentKey = key;
    notifyListeners();
    return controller;
  }

  /// Toggles play / pause on the current controller and marks the video as
  /// touched. Safe no-op when no controller is cached (e.g. in widget tests).
  Future<void> togglePlayPause() async {
    final c = _current;
    if (c == null) return;
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
    _touchedSinceLastReset = true;
  }

  /// Seeks the current controller and marks the video as touched.
  Future<void> seekTo(Duration position) async {
    final c = _current;
    if (c == null) return;
    await c.seekTo(position);
    _touchedSinceLastReset = true;
  }

  /// Explicit touch marker, used by tests and any future control surface that
  /// needs to flip the flag without performing a video action.
  void markTouched() {
    _touchedSinceLastReset = true;
  }

  /// Consults `VideoResetDecision`, applies the action to the controller (if
  /// any), and clears the flag. Returns the decision that was taken so callers
  /// can log / test the outcome. See spec §6.
  Future<VideoResetDecision> applyIdleReset() async {
    final c = _current;
    if (c == null) {
      _touchedSinceLastReset = false;
      return VideoResetDecision.noop;
    }
    final decision = VideoResetDecision.decide(
      touched: _touchedSinceLastReset,
      isPlaying: c.value.isPlaying,
    );
    if (decision == VideoResetDecision.restart) {
      await c.seekTo(Duration.zero);
      await c.play();
    }
    _touchedSinceLastReset = false;
    return decision;
  }

  Future<void> disposeAll() async {
    await _releaseController();
    notifyListeners();
  }

  /// Provider teardown — release the video without notifying (notifier is
  /// shutting down).
  @override
  void dispose() {
    unawaited(_releaseController());
    super.dispose();
  }

  Future<void> _releaseController() async {
    await _current?.dispose();
    _current = null;
    _currentKey = null;
    _touchedSinceLastReset = false;
  }
}
