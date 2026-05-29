import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// Label above slide pagination when more than one slide can be swiped.
class SwipeForMoreHint extends StatelessWidget {
  const SwipeForMoreHint({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.secondary;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Tokens.warmCharcoalMuted,
          letterSpacing: 0.2,
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.chevron_left_rounded, size: 22, color: tint),
        const SizedBox(width: 4),
        Text('Swipe for more', style: style),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, size: 22, color: tint),
      ],
    );
  }
}
