import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.expectedPin, required this.onSuccess});
  final String expectedPin;
  final VoidCallback onSuccess;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _entered = '';
  String? _error;

  void _press(String digit) {
    if (_entered.length >= 4) return;
    setState(() {
      _entered = _entered + digit;
      _error = null;
    });
    if (_entered.length == 4) _submit();
  }

  void _backspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = null;
    });
  }

  void _submit() {
    if (_entered == widget.expectedPin) {
      widget.onSuccess();
    } else {
      setState(() {
        _entered = '';
        _error = 'Incorrect PIN';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Enter admin PIN',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final filled = i < _entered.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: filled ? 18 : 14,
              height: filled ? 18 : 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? scheme.primary : scheme.outlineVariant,
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 20,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _error == null
                ? const SizedBox.shrink()
                : Text(
                    _error!,
                    key: const ValueKey('error'),
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final row in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
                ['', '0', 'BS'],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final cell in row)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: _Key(
                            cell: cell,
                            onDigit: _press,
                            onBackspace: _backspace,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One circular key in the PIN pad. Handles digits ('0'–'9'), the backspace
/// key ('BS'), and a blank placeholder ('') used to keep the grid 3-wide.
class _Key extends StatelessWidget {
  const _Key({
    required this.cell,
    required this.onDigit,
    required this.onBackspace,
  });

  final String cell;
  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;

  static const _size = 72.0;

  @override
  Widget build(BuildContext context) {
    if (cell.isEmpty) {
      return const SizedBox(width: _size, height: _size);
    }
    final scheme = Theme.of(context).colorScheme;
    final isBackspace = cell == 'BS';
    final onTap = isBackspace ? onBackspace : () => onDigit(cell);
    return SizedBox(
      width: _size,
      height: _size,
      child: Material(
        color: isBackspace ? scheme.surfaceContainerHigh : Tokens.orangeSoft,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: isBackspace
                ? Icon(
                    Icons.backspace_outlined,
                    size: 28,
                    color: scheme.onSurfaceVariant,
                    semanticLabel: 'Backspace',
                  )
                : Text(
                    cell,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: Tokens.warmCharcoal,
                      letterSpacing: 0,
                    ),
                    semanticsLabel: cell,
                  ),
          ),
        ),
      ),
    );
  }
}