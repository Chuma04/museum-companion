import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../state/providers.dart';

class VideoBackdrop extends ConsumerStatefulWidget {
  const VideoBackdrop({
    super.key,
    required this.sectionId,
    required this.videoFilePath,
    required this.posterFilePath,
  });

  final String sectionId;
  final String videoFilePath;
  final String posterFilePath;

  @override
  ConsumerState<VideoBackdrop> createState() => _VideoBackdropState();
}

class _VideoBackdropState extends ConsumerState<VideoBackdrop> {
  VideoPlayerController? _controller;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    try {
      final cache = ref.read(videoControllerCacheProvider);
      final controller = await cache.get(
        key: widget.sectionId,
        filePath: widget.videoFilePath,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _controller = controller);
      if (generation != _loadGeneration) return;
      await controller.play();
    } catch (_) {
      // Video plugin unavailable (e.g. in widget tests). Poster fallback covers it.
    }
  }

  @override
  void didUpdateWidget(covariant VideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sectionId != widget.sectionId ||
        oldWidget.videoFilePath != widget.videoFilePath) {
      setState(() => _controller = null);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cache = ref.watch(videoControllerCacheProvider);
    final controller = _controller;
    final active = controller != null && identical(controller, cache.current);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          File(widget.posterFilePath),
          fit: BoxFit.cover,
        ),
        if (active && controller.value.isInitialized)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: FittedBox(
              key: ValueKey(widget.sectionId),
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
      ],
    );
  }
}
