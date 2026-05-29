import 'dart:io';

import 'package:file_picker/file_picker.dart';

import 'content_repository.dart';

/// Outcome for a single attempted file copy during an import.
class SkippedFile {
  const SkippedFile(this.name, this.reason);
  final String name;

  /// Human-readable explanation — surfaced in the result dialog so museum
  /// staff can see *why* a file didn't get imported.
  final String reason;
}

/// Aggregate result of a single import operation. Empty `imported` + empty
/// `skipped` means the user cancelled the picker.
class ImportResult {
  const ImportResult({required this.imported, required this.skipped});
  const ImportResult.cancelled()
      : imported = const [],
        skipped = const [];

  /// Section IDs that received a fresh `video.mp4`.
  final List<String> imported;
  final List<SkippedFile> skipped;

  bool get isCancelled => imported.isEmpty && skipped.isEmpty;
}

/// Result of removing the section's `video.mp4`.
class ClearVideoResult {
  const ClearVideoResult({required this.removed});
  final bool removed;
}

/// Copies a video file into `<content_root>/<section_id>/video.mp4` for the
/// tablet's assigned gallery. Each tablet shows one gallery; importing replaces
/// any previous video for that section.
class VideoImporter {
  const VideoImporter({required this.repo, FilePicker? picker})
      : _picker = picker;

  final ContentRepository repo;
  final FilePicker? _picker;

  FilePicker get _filePicker => _picker ?? FilePicker.platform;

  /// Deletes `<content_root>/<section_id>/video.mp4` if it exists.
  Future<ClearVideoResult> clearSectionVideo(String sectionId) async {
    final dest = File(repo.resolveAssetPath(sectionId, 'video.mp4'));
    if (!dest.existsSync()) return const ClearVideoResult(removed: false);
    await dest.delete();
    return const ClearVideoResult(removed: true);
  }

  static String describeImportError(Object error) {
    if (error is FileSystemException) {
      if (error.osError?.errorCode == 28) {
        return 'Not enough storage on this tablet. Clear the current video, '
            'then try importing again.';
      }
    }
    return error.toString();
  }

  /// Opens the picker for a single video and copies it to [sectionId].
  Future<ImportResult> pickAndImport({required String sectionId}) async {
    final result = await _filePicker.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'mov'],
    );
    if (result == null || result.files.isEmpty) {
      return const ImportResult.cancelled();
    }
    return importFiles(result.files, targetSectionId: sectionId);
  }

  /// Copies video file(s) into the content folder.
  ///
  /// When [targetSectionId] is set (normal admin flow), only the first file is
  /// used and it is stored as that section's `video.mp4`, replacing any
  /// existing file. The filename does not need to match the gallery name.
  ///
  /// When [targetSectionId] is null, legacy behaviour: each file is routed by
  /// [matchSectionId] on the filename (used by tooling/tests).
  Future<ImportResult> importFiles(
    List<PlatformFile> files, {
    String? targetSectionId,
    void Function(int done, int total)? onProgress,
  }) async {
    if (targetSectionId != null) {
      return _importForSection(
        files,
        targetSectionId,
        onProgress: onProgress,
      );
    }
    return _importByFilename(files, onProgress: onProgress);
  }

  Future<ImportResult> _importForSection(
    List<PlatformFile> files,
    String sectionId, {
    void Function(int done, int total)? onProgress,
  }) async {
    if (files.isEmpty) return const ImportResult.cancelled();

    final skipped = <SkippedFile>[];
    for (final extra in files.skip(1)) {
      skipped.add(
        SkippedFile(
          extra.name,
          'Only one video can be imported for this gallery.',
        ),
      );
    }

    final file = files.first;
    onProgress?.call(0, 1);
    final imported = <String>[];
    final sourcePath = file.path;
    if (sourcePath == null) {
      skipped.insert(
        0,
        SkippedFile(
          file.name,
          'The picker did not expose a file path on this device.',
        ),
      );
      onProgress?.call(1, 1);
      return ImportResult(imported: imported, skipped: skipped);
    }

    try {
      final destPath = repo.resolveAssetPath(sectionId, 'video.mp4');
      final destFile = File(destPath);
      if (!destFile.parent.existsSync()) {
        destFile.parent.createSync(recursive: true);
      }
      await File(sourcePath).copy(destPath);
      imported.add(sectionId);
    } catch (e) {
      skipped.insert(0, SkippedFile(file.name, describeImportError(e)));
    }
    onProgress?.call(1, 1);
    return ImportResult(imported: imported, skipped: skipped);
  }

  Future<ImportResult> _importByFilename(
    List<PlatformFile> files, {
    void Function(int done, int total)? onProgress,
  }) async {
    final imported = <String>[];
    final skipped = <SkippedFile>[];
    var done = 0;
    for (final file in files) {
      onProgress?.call(done, files.length);
      final id = matchSectionId(file.name);
      if (id == null) {
        skipped.add(
          SkippedFile(
            file.name,
            'Filename does not contain a known gallery name.',
          ),
        );
        done++;
        continue;
      }
      final sourcePath = file.path;
      if (sourcePath == null) {
        skipped.add(
          SkippedFile(
            file.name,
            'The picker did not expose a file path on this device.',
          ),
        );
        done++;
        continue;
      }
      try {
        final destPath = repo.resolveAssetPath(id, 'video.mp4');
        final destFile = File(destPath);
        if (!destFile.parent.existsSync()) {
          destFile.parent.createSync(recursive: true);
        }
        await File(sourcePath).copy(destPath);
        imported.add(id);
      } catch (e) {
        skipped.add(SkippedFile(file.name, describeImportError(e)));
      }
      done++;
    }
    onProgress?.call(done, files.length);
    return ImportResult(imported: imported, skipped: skipped);
  }

  /// Maps a filename to a section ID by looking for known gallery slugs as a
  /// case-insensitive substring. Returns null when no match is found.
  ///
  /// Used only when [importFiles] is called without [targetSectionId].
  static String? matchSectionId(String filename) {
    final lower = filename.toLowerCase();
    const aliases = <String, String>{
      'david_livingstone': 'david_livingstone',
      'david-livingstone': 'david_livingstone',
      'livingstone': 'david_livingstone',
      'entomology': 'entomology',
      'insects': 'entomology',
      'ethnography': 'ethnography',
      'plant_diversity': 'plant_diversity',
      'plant-diversity': 'plant_diversity',
      'plants': 'plant_diversity',
      'snakes_gallery': 'snakes_gallery',
      'snakes-gallery': 'snakes_gallery',
      'snakes': 'snakes_gallery',
    };
    final sortedKeys = aliases.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final key in sortedKeys) {
      if (lower.contains(key)) return aliases[key];
    }
    return null;
  }
}
