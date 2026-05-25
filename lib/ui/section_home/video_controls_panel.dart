import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/tokens.dart';
import '../../state/providers.dart';

/// Compact play/pause + scrubber + time row for the section-home video.
/// Lives behind the left 40% tap zone. See spec
/// `docs/superpowers/specs/2026-05-25-section-home-video-controls-design.md` §5.
class VideoControlsPanel extends ConsumerWidget {
  const VideoControlsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(videoControllerCacheProvider);
    final controller = cache.current;
    final orientation = MediaQuery.of(context).orientation;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: orientation == Orientation.portrait ? 16 : 32,
        vertical: 16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: controller == null
            ? _ControlsRow(
                isPlaying: false,
                positionLabel: '--:--',
                durationLabel: '--:--',
                sliderValue: 0,
                sliderMax: 1,
                onPlayPause: () {
                  // No controller — still surface the touch so the flag flips,
                  // matching the contract every other interaction observes.
                  cache.markTouched();
                },
                onSeek: (_) {},
              )
            : ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final position = value.position;
                  final duration = value.duration;
                  final maxMs = duration.inMilliseconds == 0
                      ? 1
                      : duration.inMilliseconds;
                  final posMs = position.inMilliseconds
                      .clamp(0, maxMs)
                      .toInt();
                  return _ControlsRow(
                    isPlaying: value.isPlaying,
                    positionLabel: _format(position),
                    durationLabel: _format(duration),
                    sliderValue: posMs.toDouble(),
                    sliderMax: maxMs.toDouble(),
                    onPlayPause: cache.togglePlayPause,
                    onSeek: (v) =>
                        cache.seekTo(Duration(milliseconds: v.toInt())),
                  );
                },
              ),
      ),
    );
  }

  static String _format(Duration d) {
    if (d == Duration.zero && d.inMilliseconds == 0) return '00:00';
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _ControlsRow extends StatelessWidget {
  const _ControlsRow({
    required this.isPlaying,
    required this.positionLabel,
    required this.durationLabel,
    required this.sliderValue,
    required this.sliderMax,
    required this.onPlayPause,
    required this.onSeek,
  });

  final bool isPlaying;
  final String positionLabel;
  final String durationLabel;
  final double sliderValue;
  final double sliderMax;
  final VoidCallback onPlayPause;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: Tokens.parchment.withValues(alpha: 0.9),
      fontSize: 14,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Tokens.warmCharcoal.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: Icon(
                isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Tokens.parchment,
                size: 32,
              ),
              onPressed: onPlayPause,
              tooltip: isPlaying ? 'Pause' : 'Play',
            ),
            const SizedBox(width: 4),
            Text(positionLabel, style: labelStyle),
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: Tokens.parchment,
                  inactiveTrackColor: Tokens.parchment.withValues(alpha: 0.3),
                  thumbColor: Tokens.parchment,
                  overlayColor: Tokens.parchment.withValues(alpha: 0.2),
                  trackHeight: 3,
                ),
                child: Slider(
                  value: sliderValue.clamp(0.0, sliderMax),
                  min: 0,
                  max: sliderMax,
                  onChanged: onSeek,
                ),
              ),
            ),
            Text(durationLabel, style: labelStyle),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
