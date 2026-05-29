import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../data/video_importer.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import '../common/museum_logo.dart';
import 'section_poster_backdrop.dart';

const double _containerMaxWidth = 720;

/// After choosing a gallery, staff can import a backdrop video or skip to home.
class GalleryVideoSetupScreen extends ConsumerStatefulWidget {
  const GalleryVideoSetupScreen({super.key, required this.sectionId});

  final String sectionId;

  @override
  ConsumerState<GalleryVideoSetupScreen> createState() =>
      _GalleryVideoSetupScreenState();
}

class _GalleryVideoSetupScreenState
    extends ConsumerState<GalleryVideoSetupScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _finish() async {
    final config = await ref.read(tabletConfigProvider.future);
    await config.setHomeSectionId(widget.sectionId);
    ref.invalidate(tabletConfigProvider);
    if (!mounted) return;
    context.go(Routes.section(widget.sectionId));
  }

  Future<void> _pickVideo() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final repo = ref.read(contentRepositoryProvider);
      final importer = VideoImporter(repo: repo);
      final result =
          await importer.pickAndImport(sectionId: widget.sectionId);
      if (!mounted) return;
      if (result.isCancelled) {
        setState(() {
          _busy = false;
          _message = 'No file selected.';
        });
        return;
      }
      if (result.imported.isNotEmpty) {
        await _finish();
        return;
      }
      setState(() {
        _busy = false;
        _message = result.skipped.isNotEmpty
            ? result.skipped.first.reason
            : 'Could not import video.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = VideoImporter.describeImportError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(sectionByIdProvider(widget.sectionId));
    final title = section?.title ?? widget.sectionId;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Tokens.parchment,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: Tokens.screenPadding,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _containerMaxWidth),
                  child: Card(
                    elevation: 0,
                    color: scheme.surfaceContainerHighest,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: SectionPosterBackdrop(
                            key: ValueKey(widget.sectionId),
                            sectionId: widget.sectionId,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Backdrop video',
                                style: Theme.of(context)
                                    .textTheme
                                    .displayMedium
                                    ?.copyWith(color: Tokens.orange),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Choose a looping video for $title. You can '
                                'also skip and add one later in Admin.',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 32),
                              if (_message != null) ...[
                                Text(
                                  _message!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: scheme.error,
                                      ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              FilledButton.icon(
                                onPressed: _busy ? null : _pickVideo,
                                icon: _busy
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.video_file_outlined),
                                label: Text(
                                  _busy ? 'Importing…' : 'Choose video file',
                                ),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton(
                                onPressed: _busy ? null : _finish,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                ),
                                child: const Text('Skip for now'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(20),
                child: MuseumLogo(height: 72),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton.filledTonal(
                key: const Key('onboarding_back'),
                icon: const Icon(Icons.arrow_back_rounded),
                iconSize: 28,
                tooltip: 'Choose another gallery',
                onPressed: _busy ? null : () => context.go(Routes.firstRun),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
