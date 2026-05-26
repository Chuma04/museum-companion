import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/tablet_config.dart';
import '../../data/video_importer.dart';
import '../../router/routes.dart';
import '../../state/idle_timer_controller.dart';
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
  IdleTimerController? _idleTimer;

  @override
  void initState() {
    super.initState();
    // Hold off the global idle reset while admin is open. The file picker
    // backgrounds the app, and on return the lifecycle handler would
    // otherwise navigate the user straight to the section home. We cache
    // the controller so dispose() can resume without touching `ref` (which
    // is disallowed after the widget tree has been finalized).
    final timer = ref.read(idleTimerControllerProvider);
    timer.pause();
    _idleTimer = timer;
  }

  @override
  void dispose() {
    _idleTimer?.resume();
    super.dispose();
  }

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

  Future<void> _importVideos() async {
    final picked = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'mov'],
    );
    if (picked == null || picked.files.isEmpty) return;
    if (!mounted) return;
    final importer = VideoImporter(repo: ref.read(contentRepositoryProvider));
    final result = await showDialog<ImportResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ImportingDialog(files: picked.files, importer: importer),
    );
    if (!mounted || result == null) return;
    ref.invalidate(contentProvider);
    await showDialog<void>(
      context: context,
      builder: (_) => _ImportResultDialog(result: result),
    );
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
                color: scheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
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
                            'Replace gallery videos or roll content back to '
                            'the bundled defaults.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.video_library_outlined),
                        label: const Text('Import videos'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _importVideos,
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
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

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
                color: scheme.onSurface,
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

class _ImportingDialog extends StatefulWidget {
  const _ImportingDialog({required this.files, required this.importer});

  final List<PlatformFile> files;
  final VideoImporter importer;

  @override
  State<_ImportingDialog> createState() => _ImportingDialogState();
}

class _ImportingDialogState extends State<_ImportingDialog> {
  int _done = 0;
  late final int _total = widget.files.length;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final result = await widget.importer.importFiles(
      widget.files,
      onProgress: (done, _) {
        if (!mounted) return;
        setState(() => _done = done);
      },
    );
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _total == 0 ? null : _done / _total;
    return AlertDialog(
      title: const Text('Importing videos'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 12),
          Text('$_done of $_total imported'),
        ],
      ),
    );
  }
}

class _ImportResultDialog extends StatelessWidget {
  const _ImportResultDialog({required this.result});

  final ImportResult result;

  static String _titleize(String id) => id
      .split('_')
      .map((s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}')
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasImports = result.imported.isNotEmpty;
    final hasSkipped = result.skipped.isNotEmpty;
    return AlertDialog(
      title: Text(hasImports ? 'Videos imported' : 'No videos imported'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasImports) ...[
                Text(
                  'Successfully imported:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                for (final id in result.imported)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('• ${_titleize(id)}'),
                  ),
              ],
              if (hasSkipped) ...[
                if (hasImports) const SizedBox(height: 16),
                Text(
                  'Skipped:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.error,
                      ),
                ),
                const SizedBox(height: 6),
                for (final s in result.skipped)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ${s.name}'),
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 2),
                          child: Text(
                            s.reason,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
