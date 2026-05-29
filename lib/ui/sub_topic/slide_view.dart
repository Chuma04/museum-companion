import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import '../../models/slide.dart';

class SlideView extends StatelessWidget {
  const SlideView({
    super.key,
    required this.slide,
    required this.imageFilePath,
  });

  final Slide slide;
  final String imageFilePath;

  @override
  Widget build(BuildContext context) {
    if (slide.isImageHero) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Center(
          child: _ImageHeroPane(filePath: imageFilePath),
        ),
      );
    }

    if (slide.isTextCenter || !slide.hasImage) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
        child: Center(
          child: _TextPane(
            slide: slide,
            titleStyle: Theme.of(context).textTheme.displayLarge,
            centerContent: true,
          ),
        ),
      );
    }

    final orientation = MediaQuery.of(context).orientation;
    final imagePane = _ImagePane(filePath: imageFilePath);
    final textPane = _TextPane(slide: slide);

    if (orientation == Orientation.landscape) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: imagePane),
            const SizedBox(width: 24),
            Expanded(child: textPane),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: imagePane),
          const SizedBox(height: 16),
          Expanded(flex: 4, child: textPane),
        ],
      ),
    );
  }
}

/// Full-bleed hero image for intro / map slides (white parchment background).
class _ImageHeroPane extends StatelessWidget {
  const _ImageHeroPane({required this.filePath});
  final String filePath;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(Tokens.cardRadius),
          child: Image.file(
            File(filePath),
            fit: BoxFit.contain,
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                size: 56,
                color: Tokens.warmCharcoalMuted,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Shrink-wraps to the image's natural aspect ratio so there's no parchment
/// "frame" empty space above or below the image. While the source image is
/// being decoded, shows a small loading indicator at the same position the
/// image will land — minimises layout jump.
class _ImagePane extends StatefulWidget {
  const _ImagePane({required this.filePath});
  final String filePath;

  @override
  State<_ImagePane> createState() => _ImagePaneState();
}

class _ImagePaneState extends State<_ImagePane> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  double? _aspectRatio;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _resolveImage();
  }

  @override
  void didUpdateWidget(_ImagePane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filePath != widget.filePath) {
      setState(() {
        _aspectRatio = null;
        _failed = false;
      });
      _resolveImage();
    }
  }

  void _resolveImage() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    final provider = FileImage(File(widget.filePath));
    final stream = provider.resolve(const ImageConfiguration());
    final listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        setState(() {
          _aspectRatio = info.image.width / info.image.height;
        });
      },
      onError: (e, _) {
        if (!mounted) return;
        setState(() => _failed = true);
      },
    );
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(
        child: SizedBox.square(
          dimension: 180,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Tokens.parchmentDim,
              borderRadius: BorderRadius.all(
                Radius.circular(Tokens.cardRadius),
              ),
            ),
            child: Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                size: 56,
                color: Tokens.warmCharcoalMuted,
              ),
            ),
          ),
        ),
      );
    }
    if (_aspectRatio == null) {
      // Brief placeholder while FileImage decodes — usually a frame or two for
      // local files. A static icon avoids an indeterminate progress animation
      // that would never settle in widget tests.
      return const Center(
        child: SizedBox.square(
          dimension: 48,
          child: Icon(
            Icons.image_outlined,
            size: 48,
            color: Tokens.warmCharcoalMuted,
          ),
        ),
      );
    }
    return Center(
      child: AspectRatio(
        aspectRatio: _aspectRatio!,
        child: Container(
          decoration: BoxDecoration(
            color: Tokens.parchmentDim,
            borderRadius: BorderRadius.circular(Tokens.cardRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.file(File(widget.filePath), fit: BoxFit.cover),
        ),
      ),
    );
  }
}

/// Text + body for one slide. Vertically centers content when it fits the
/// viewport, scrolls when it doesn't, and shows a small bouncing chevron
/// hinting "more below" while there's room to scroll down.
class _TextPane extends StatefulWidget {
  const _TextPane({
    required this.slide,
    this.titleStyle,
    this.centerContent = false,
  });
  final Slide slide;
  final TextStyle? titleStyle;
  final bool centerContent;

  @override
  State<_TextPane> createState() => _TextPaneState();
}

class _TextPaneState extends State<_TextPane> {
  final _scrollController = ScrollController();
  bool _canScrollDown = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateHint);
    // First post-frame: scroll metrics aren't ready until after layout, so
    // defer the first read.
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateHint());
  }

  @override
  void didUpdateWidget(_TextPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slide.body != widget.slide.body ||
        oldWidget.slide.title != widget.slide.title) {
      // Content changed; re-evaluate after the new layout.
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateHint());
    }
  }

  void _updateHint() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final canScrollDown = pos.maxScrollExtent > pos.pixels + 8;
    if (canScrollDown != _canScrollDown && mounted) {
      setState(() => _canScrollDown = canScrollDown);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 56),
              child: ConstrainedBox(
                // minHeight = viewport so short content can vertically center.
                // When content exceeds minHeight, IntrinsicHeight grows and the
                // ScrollView scrolls.
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 72,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: widget.centerContent
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      if (widget.slide.title.isNotEmpty)
                        Text(
                          widget.slide.title,
                          textAlign: widget.centerContent
                              ? TextAlign.center
                              : TextAlign.start,
                          style: widget.titleStyle ??
                              Theme.of(context).textTheme.displayMedium,
                        ),
                      if (widget.slide.title.isNotEmpty)
                        const SizedBox(height: 16),
                      if (!widget.centerContent)
                        Container(
                          width: 48,
                          height: 3,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      if (!widget.centerContent) const SizedBox(height: 20),
                      if (widget.slide.body.isNotEmpty)
                        Text(
                          widget.slide.body,
                          textAlign: widget.centerContent
                              ? TextAlign.center
                              : TextAlign.start,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: _ScrollMoreHint(visible: _canScrollDown),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Small bouncing chevron with a parchment fade-up gradient at the bottom of
/// the text pane. Tells visitors there's more body text to scroll to.
class _ScrollMoreHint extends StatefulWidget {
  const _ScrollMoreHint({required this.visible});
  final bool visible;

  @override
  State<_ScrollMoreHint> createState() => _ScrollMoreHintState();
}

class _ScrollMoreHintState extends State<_ScrollMoreHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _bounce;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _bounce = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: const Offset(0, 0.25),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    if (widget.visible) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_ScrollMoreHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.visible && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: widget.visible ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Tokens.parchment.withValues(alpha: 0),
              Tokens.parchment.withValues(alpha: 0.95),
            ],
          ),
        ),
        alignment: Alignment.bottomCenter,
        padding: const EdgeInsets.only(bottom: 6),
        child: SlideTransition(
          position: _bounce,
          child: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 34,
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ),
    );
  }
}
