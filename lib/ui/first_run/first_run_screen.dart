import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../models/sections_index.dart';
import '../../router/routes.dart';
import '../../state/providers.dart';

class FirstRunScreen extends ConsumerWidget {
  const FirstRunScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contentAsync = ref.watch(contentProvider);
    return Scaffold(
      backgroundColor: Tokens.parchment,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Tokens.screenPadding),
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
        // At most 3 columns, dropping to 2 or 1 as width shrinks. Keeps cards
        // legible on portrait tablets without sprawling on landscape.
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
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        onTap: () async {
          final config = await ref.read(tabletConfigProvider.future);
          await config.setHomeSectionId(entry.id);
          ref.invalidate(tabletConfigProvider);
          if (!context.mounted) return;
          context.go(Routes.section(entry.id));
        },
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Text(
              entry.title,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Tokens.orange,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
