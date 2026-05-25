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

/// Picks one or more video files via the platform file picker (Android SAF
/// behind the scenes) and copies each one to `<content_root>/<section_id>/
/// video.mp4` based on filename matching. Lets museum staff replace videos
/// without needing `adb` — they drop the files in Downloads or onto a USB
/// stick, then tap Import in the admin screen.
class VideoImporter {
  const VideoImporter({required this.repo, FilePicker? picker})
      : _picker = picker;

  final ContentRepository repo;
  final FilePicker? _picker;

  FilePicker get _filePicker => _picker ?? FilePicker.platform;

  /// Opens the platform file picker, copies the selected videos into the
  /// content folder, and returns a summary.
  Future<ImportResult> pickAndImport() async {
    final result = await _filePicker.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'mov'],
    );
    if (result == null) return const ImportResult.cancelled();
    return importFiles(result.files);
  }

  /// Copies the given platform files into the content folder. Exposed so the
  /// admin UI can stream progress updates between files.
  Future<ImportResult> importFiles(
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
        skipped.add(SkippedFile(file.name, e.toString()));
      }
      done++;
    }
    onProgress?.call(done, files.length);
    return ImportResult(imported: imported, skipped: skipped);
  }

  /// Maps a filename to a section ID by looking for known gallery slugs as a
  /// case-insensitive substring. Returns null when no match is found.
  ///
  /// Aliases are honoured (e.g. `livingstone.mp4` → `david_livingstone`); the
  /// longest matching key wins so `david_livingstone.mp4` doesn't mis-route.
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
