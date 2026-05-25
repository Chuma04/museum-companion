/// Encodes the action to take on the looping section-home video when the idle
/// timer fires. See `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §6.
enum VideoResetDecision {
  /// Leave position and play state alone.
  noop,

  /// Seek to `Duration.zero` and resume playback.
  restart;

  static VideoResetDecision decide({
    required bool touched,
    required bool isPlaying,
  }) {
    if (!touched) return VideoResetDecision.noop;
    if (isPlaying) return VideoResetDecision.noop;
    return VideoResetDecision.restart;
  }
}
