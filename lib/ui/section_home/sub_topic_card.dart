import 'dart:io';
import 'package:flutter/material.dart';

class SubTopicCard extends StatelessWidget {
  const SubTopicCard({
    super.key,
    required this.title,
    required this.thumbnailFilePath,
    required this.accent,
    required this.onTap,
    this.width = 260,
    this.height,
    this.imageAspectRatio = 16 / 10,
    this.maxTitleLines = 3,
    this.titleSectionHeight = 76,
  });

  final String title;
  final String thumbnailFilePath;
  final Color accent;
  final VoidCallback onTap;
  final double width;
  final double? height;
  final double imageAspectRatio;
  final int maxTitleLines;
  final double titleSectionHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final thumbFile = File(thumbnailFilePath);
    final hasThumb = thumbFile.existsSync();

    final titleBlock = Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 3,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  fontSize: 14,
                ),
            maxLines: maxTitleLines,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    Widget imageWidget;
    if (height != null) {
      imageWidget = Expanded(
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: hasThumb
              ? Image.file(thumbFile, fit: BoxFit.cover, width: double.infinity)
              : ColoredBox(
                  color: accent.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.eco_outlined,
                    size: 48,
                    color: accent.withValues(alpha: 0.5),
                  ),
                ),
        ),
      );
    } else {
      imageWidget = AspectRatio(
        aspectRatio: imageAspectRatio,
        child: hasThumb
            ? Image.file(thumbFile, fit: BoxFit.cover)
            : ColoredBox(
                color: accent.withValues(alpha: 0.12),
                child: Icon(
                  Icons.eco_outlined,
                  size: 48,
                  color: accent.withValues(alpha: 0.5),
                ),
              ),
      );
    }

    final content = Column(
      mainAxisSize: height != null ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        imageWidget,
        if (height != null)
          SizedBox(height: titleSectionHeight, child: titleBlock)
        else
          titleBlock,
      ],
    );

    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: scheme.surfaceContainerHighest,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}
