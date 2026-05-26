import 'dart:async';

import 'package:flutter/foundation.dart';

class IdleTimerController extends ChangeNotifier {
  IdleTimerController({required Duration duration}) : _duration = duration;

  Duration _duration;
  Timer? _timer;
  bool _paused = false;
  bool _disposed = false;

  Duration get duration => _duration;

  /// True while [pause] is in effect; [resume] flips it back. Consumers like
  /// the global idle listener check this before treating an app-lifecycle
  /// resume as a "kick visitor back to home" event.
  bool get isPaused => _paused;

  void start() {
    _arm();
  }

  void reset() {
    _arm();
  }

  void pause() {
    if (_disposed) return;
    _paused = true;
    _timer?.cancel();
    _timer = null;
  }

  void resume() {
    if (_disposed) return;
    _paused = false;
    _arm();
  }

  void updateDuration(Duration value) {
    _duration = value;
  }

  void _arm() {
    if (_paused || _disposed) return;
    _timer?.cancel();
    _timer = Timer(_duration, () {
      _timer = null;
      if (_disposed) return;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
