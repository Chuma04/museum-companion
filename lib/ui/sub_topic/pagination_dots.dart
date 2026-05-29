import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// Slide position indicator. Uses dots when there is room; otherwise a compact
/// "n of m" label with a progress bar (e.g. Lepidoptera with many slides).
class PaginationDots extends StatelessWidget {
  const PaginationDots({
    super.key,
    required this.count,
    required this.activeIndex,
    this.maxDots = 12,
  });

  final int count;
  final int activeIndex;

  /// Show individual dots only when slide count is at most this value.
  final int maxDots;

  static const double _inactiveWidth = 8;
  static const double _activeWidth = 24;
  static const double _dotHeight = 8;
  static const double _gap = 8;

  double _dotsRowWidth(int n) {
    if (n <= 0) return 0;
    final inactive = n - 1;
    return inactive * (_inactiveWidth + _gap) + (_activeWidth + _gap);
  }

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final useDots =
            count <= maxDots && _dotsRowWidth(count) <= constraints.maxWidth;

        if (useDots) {
          return _DotsRow(count: count, activeIndex: activeIndex);
        }
        return _CompactIndicator(count: count, activeIndex: activeIndex);
      },
    );
  }
}

class _DotsRow extends StatelessWidget {
  const _DotsRow({required this.count, required this.activeIndex});

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final isActive = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive
              ? PaginationDots._activeWidth
              : PaginationDots._inactiveWidth,
          height: PaginationDots._dotHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive
                ? Theme.of(context).colorScheme.secondary
                : Tokens.warmCharcoalMuted,
          ),
        );
      }),
    );
  }
}

class _CompactIndicator extends StatelessWidget {
  const _CompactIndicator({required this.count, required this.activeIndex});

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.secondary;
    final progress = count > 1 ? (activeIndex + 1) / count : 1.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${activeIndex + 1} of $count',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Tokens.warmCharcoalMuted,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Tokens.warmCharcoalMuted.withValues(alpha: 0.25),
            color: accent,
          ),
        ),
      ],
    );
  }
}
