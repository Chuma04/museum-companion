import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../models/sections_index.dart';
import '../../router/routes.dart';

class SectionRail extends StatelessWidget {
  const SectionRail({
    super.key,
    required this.sections,
    required this.currentSectionId,
    required this.solid,
  });

  final List<SectionsIndexEntry> sections;
  final String currentSectionId;

  /// When `true`, paints a solid background — used when the section home's
  /// interactive overlay is visible. When `false`, fades to a soft gradient so
  /// the rail recedes against the looping idle video.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final others = sections.where((s) => s.id != currentSectionId).toList();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      height: 84,
      decoration: BoxDecoration(
        color: solid ? Tokens.warmCharcoal : Colors.transparent,
        gradient: solid
            ? null
            : LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.6),
                  Colors.transparent,
                ],
              ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final s in others)
            _RailButton(
              label: s.shortTitle,
              onTap: () => context.go(Routes.section(s.id)),
            ),
        ],
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Tokens.parchment.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Tokens.parchment.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: Tokens.parchment),
        ),
      ),
    );
  }
}
