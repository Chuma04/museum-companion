import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../state/providers.dart';

/// Section [poster] from content, with an optional bottom gradient for text.
class SectionPosterBackdrop extends ConsumerWidget {
  const SectionPosterBackdrop({
    super.key,
    required this.sectionId,
    this.overlayGradient = false,
    this.child,
  });

  final String sectionId;
  final bool overlayGradient;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(sectionByIdProvider(sectionId));
    final scheme = Theme.of(context).colorScheme;
    String? posterPath;
    if (section != null) {
      posterPath = ref
          .read(contentRepositoryProvider)
          .resolveAssetPath(sectionId, section.poster);
    }

    final file = posterPath != null ? File(posterPath) : null;
    final hasPoster = file != null && file.existsSync();

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasPoster)
          Image.file(
            file,
            key: ValueKey(posterPath),
            fit: BoxFit.cover,
            gaplessPlayback: true,
          )
        else
          ColoredBox(
            color: section?.accent.withValues(alpha: 0.25) ??
                scheme.surfaceContainerHighest,
          ),
        if (overlayGradient)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xD9000000),
                  Color(0x66000000),
                  Colors.transparent,
                ],
                stops: [0.0, 0.4, 1.0],
              ),
            ),
          ),
        if (child != null) child!,
      ],
    );
  }
}

/// Gallery title styled for use on top of [SectionPosterBackdrop].
class SectionPosterCardTitle extends StatelessWidget {
  const SectionPosterCardTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Tokens.parchment,
                shadows: const [
                  Shadow(blurRadius: 12, color: Colors.black87),
                ],
              ),
        ),
      ),
    );
  }
}
