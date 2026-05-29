import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../common/museum_logo.dart';

/// The museum logo, always visible in the top-left of the section home.
class MuseumLogoButton extends StatelessWidget {
  const MuseumLogoButton({super.key, required this.onAdminLongPress});

  final VoidCallback onAdminLongPress;

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
          () => LongPressGestureRecognizer(
            duration: K.adminLongPressDuration,
          ),
          (LongPressGestureRecognizer instance) {
            instance.onLongPress = onAdminLongPress;
          },
        ),
      },
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: MuseumLogo(height: 120),
      ),
    );
  }
}
