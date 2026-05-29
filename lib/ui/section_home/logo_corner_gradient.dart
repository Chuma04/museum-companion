import 'package:flutter/material.dart';

/// Dark diagonal fade from the top-left screen corner for the home logo.
class LogoCornerGradient extends StatelessWidget {
  const LogoCornerGradient({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Positioned(
      top: 0,
      left: 0,
      width: size.width * 0.52,
      height: size.height * 0.4,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.black.withValues(alpha: 0.68),
                Colors.black.withValues(alpha: 0.22),
                Colors.transparent,
              ],
              stops: const [0.0, 0.42, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}
