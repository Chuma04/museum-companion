import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../models/sections_index.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';
import '../common/museum_logo.dart';
import '../onboarding/section_poster_backdrop.dart';

class FirstRunScreen extends ConsumerWidget {
  const FirstRunScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contentAsync = ref.watch(contentProvider);
    return Scaffold(
      backgroundColor: Tokens.parchment,
      body: SafeArea(
        child: Stack(
          children: [
            const Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(20),
                child: MuseumLogo(height: 72),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Tokens.screenPadding,
                88,
                Tokens.screenPadding,
                Tokens.screenPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome',
                    style: Theme.of(context)
                        .textTheme
                        .displayMedium
                        ?.copyWith(color: Tokens.orange),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Which gallery is this tablet in?',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: contentAsync.when(
                      data: (loaded) =>
                          _SectionGrid(entries: loaded.sectionsIndex.sections),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) =>
                          Center(child: Text('Could not load content: $e')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionGrid extends ConsumerWidget {
  const _SectionGrid({required this.entries});
  final List<SectionsIndexEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900 ? 3 : (width >= 600 ? 2 : 1);
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: 1.6,
          ),
          itemCount: entries.length,
          itemBuilder: (context, index) => _SectionCard(entry: entries[index]),
        );
      },
    );
  }
}

class _SectionCard extends ConsumerWidget {
  const _SectionCard({required this.entry});
  final SectionsIndexEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        onTap: () => context.go(Routes.galleryVideoSetup(entry.id)),
        child: SectionPosterBackdrop(
          sectionId: entry.id,
          overlayGradient: true,
          child: SectionPosterCardTitle(title: entry.title),
        ),
      ),
    );
  }
}
