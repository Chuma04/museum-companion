import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/tablet_config.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import 'pin_pad.dart';

/// Bootstrap-style "container" width — the form sits centered in a column no
/// wider than this regardless of tablet orientation.
const double _containerMaxWidth = 720;

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  bool _unlocked = false;

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(tabletConfigProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            final id = configAsync.valueOrNull?.homeSectionId;
            context.go(id == null ? Routes.firstRun : Routes.section(id));
          },
        ),
      ),
      body: configAsync.when(
        data: (config) => _unlocked
            ? _Form(config: config)
            : Center(
                child: PinPad(
                  expectedPin: config.adminPin,
                  onSuccess: () => setState(() => _unlocked = true),
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.config});
  final TabletConfig config;
  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late String _sectionId = widget.config.homeSectionId ?? K.sectionIds.first;
  late int _idleSeconds = widget.config.idleDuration.inSeconds;
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.config.setHomeSectionId(_sectionId);
    await widget.config.setIdleDurationSeconds(_idleSeconds);
    if (_pinController.text.length == 4) {
      await widget.config.setAdminPin(_pinController.text);
    }
    ref.invalidate(tabletConfigProvider);
    if (!mounted) return;
    context.go(Routes.section(_sectionId));
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset content?'),
        content: const Text(
          'Wipes the external content folder and re-seeds from the APK bundle.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(contentRepositoryProvider).resetFromBundle();
      ref.invalidate(contentProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final indexAsync = ref.watch(contentProvider);
    final scheme = Theme.of(context).colorScheme;
    return indexAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (loaded) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _containerMaxWidth),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            children: [
              Card(
                elevation: 0,
                color: scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionHeader(
                        title: 'This tablet represents',
                        subtitle:
                            'Determines which gallery loops as the idle backdrop.',
                      ),
                      const SizedBox(height: 12),
                      DropdownMenu<String>(
                        initialSelection: _sectionId,
                        expandedInsets: EdgeInsets.zero,
                        onSelected: (v) {
                          if (v != null) setState(() => _sectionId = v);
                        },
                        dropdownMenuEntries: [
                          for (final s in loaded.sectionsIndex.sections)
                            DropdownMenuEntry(value: s.id, label: s.title),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const _SectionHeader(
                        title: 'Idle timeout',
                        subtitle:
                            'How long the tablet waits before returning to the home view.',
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Slider(
                              min: 30,
                              max: 300,
                              divisions: 27,
                              label: '$_idleSeconds s',
                              value: _idleSeconds.toDouble(),
                              onChanged: (v) =>
                                  setState(() => _idleSeconds = v.round()),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 64,
                            child: Text(
                              '$_idleSeconds s',
                              textAlign: TextAlign.right,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const _SectionHeader(
                        title: 'Admin PIN',
                        subtitle: 'Leave blank to keep the current PIN.',
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pinController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        decoration: InputDecoration(
                          hintText: 'New 4-digit PIN',
                          filled: true,
                          fillColor: scheme.surfaceContainerHigh,
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: _save,
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Save',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Divider(color: scheme.outlineVariant),
                      const SizedBox(height: 16),
                      const _SectionHeader(
                        title: 'Maintenance',
                        subtitle:
                            'Destructive — wipes external content and reseeds from the APK bundle.',
                        destructive: true,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                          'Reset content from bundled defaults',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.error,
                          side: BorderSide(color: scheme.error),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _confirmReset,
                      ),
                    ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.destructive = false,
  });

  final String title;
  final String subtitle;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: destructive ? scheme.error : scheme.onSurface,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
