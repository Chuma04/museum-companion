import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// The section title banner across the top. Fades with the rest of the
/// interactive overlay (intro paragraph + sub-topic cards) when the screen
/// goes idle. The logo and bottom rail are separate widgets that stay visible.
class SectionTitleBar extends StatelessWidget {
  const SectionTitleBar({
    super.key,
    required this.title,
    required this.visible,
  });

  final String title;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 400),
      child: IgnorePointer(
        ignoring: !visible,
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.55),
                Colors.transparent,
              ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(220, 28, 24, 12),
          alignment: Alignment.topCenter,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: Tokens.parchment,
              shadows: const [
                Shadow(blurRadius: 8, color: Colors.black54),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
