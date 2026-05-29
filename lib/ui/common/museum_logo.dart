import 'package:flutter/material.dart';

/// Museum logo with a shared [Hero] tag for onboarding → home transitions.
class MuseumLogo extends StatelessWidget {
  const MuseumLogo({super.key, required this.height});

  static const heroTag = 'museum_logo';

  final double height;

  @override
  Widget build(BuildContext context) {
    final width = height * 2.05;
    return Hero(
      tag: heroTag,
      child: Material(
        type: MaterialType.transparency,
        child: Image.asset(
          'assets/logo/museum_logo.png',
          height: height,
          width: width,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
