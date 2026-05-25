import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// A pulsing prompt with spreading ripple rings, anchored to the bottom-right
/// corner of the section home. Shown over the idle video when the interactive
/// overlay has faded — invites visitors to touch without crowding the video.
class IdleHint extends StatefulWidget {
  const IdleHint({
    super.key,
    required this.visible,
    this.label,
  });

  final bool visible;

  /// If non-null, the central pill shows this text instead of the touch icon.
  /// Used by the section home's two-hint pair ("Controls" / "Topics").
  final String? label;

  @override
  State<IdleHint> createState() => _IdleHintState();
}

class _IdleHintState extends State<IdleHint>
    with TickerProviderStateMixin {
  // Three concentric rings, staggered so a new wave starts before the previous
  // one has fully faded — gives a continuous "breathing" sense.
  late final List<AnimationController> _ringControllers;
  late final AnimationController _pulse;
  late final Animation<double> _pulseOpacity;
  final List<Timer> _startupTimers = [];

  // Pixel size of the central pill — rings expand around it.
  static const _coreSize = 84.0;
  // Outer radius the ripple rings reach.
  static const _rippleExtent = 220.0;
  static const _ringCount = 3;

  @override
  void initState() {
    super.initState();
    _ringControllers = List.generate(_ringCount, (i) {
      final c = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2400),
      );
      return c;
    });
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _pulseOpacity = Tween<double>(begin: 0.55, end: 0.95)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    if (widget.visible) _startAll();
  }

  void _startAll() {
    _cancelStartupTimers();
    _pulse.repeat(reverse: true);
    for (var i = 0; i < _ringControllers.length; i++) {
      final c = _ringControllers[i];
      _startupTimers.add(
        Timer(Duration(milliseconds: 800 * i), () {
          if (mounted) c.repeat();
        }),
      );
    }
  }

  void _stopAll() {
    _cancelStartupTimers();
    _pulse.stop();
    for (final c in _ringControllers) {
      c.stop();
    }
  }

  void _cancelStartupTimers() {
    for (final t in _startupTimers) {
      t.cancel();
    }
    _startupTimers.clear();
  }

  @override
  void didUpdateWidget(covariant IdleHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !_pulse.isAnimating) _startAll();
    if (!widget.visible && _pulse.isAnimating) _stopAll();
  }

  @override
  void dispose() {
    _cancelStartupTimers();
    _pulse.dispose();
    for (final c in _ringControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: widget.visible ? 1 : 0,
        duration: const Duration(milliseconds: 500),
        child: SizedBox(
          width: _rippleExtent,
          height: _rippleExtent,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final c in _ringControllers)
                AnimatedBuilder(
                  animation: c,
                  builder: (context, _) {
                    // Scale 0 → 1, opacity 1 → 0.
                    final t = c.value;
                    final size = _coreSize + (_rippleExtent - _coreSize) * t;
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Tokens.parchment.withValues(
                            alpha: (1 - t) * 0.45,
                          ),
                          width: 2,
                        ),
                      ),
                    );
                  },
                ),
              FadeTransition(
                opacity: _pulseOpacity,
                child: Container(
                  height: _coreSize,
                  constraints: const BoxConstraints(minWidth: _coreSize),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.label != null ? 20 : 0,
                  ),
                  decoration: BoxDecoration(
                    shape: widget.label != null
                        ? BoxShape.rectangle
                        : BoxShape.circle,
                    borderRadius: widget.label != null
                        ? BorderRadius.circular(_coreSize / 2)
                        : null,
                    color: Colors.black.withValues(alpha: 0.32),
                    border: Border.all(
                      color: Tokens.parchment.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: widget.label != null
                        ? Text(
                            widget.label!,
                            style: TextStyle(
                              color: Tokens.parchment.withValues(alpha: 0.95),
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          )
                        : Icon(
                            Icons.touch_app_outlined,
                            size: 36,
                            color: Tokens.parchment.withValues(alpha: 0.95),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
