import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/data/video_importer.dart';
import 'package:path/path.dart' as p;

void main() {
  group('VideoImporter.importFiles with targetSectionId', () {
    late Directory tempDir;
    late ContentRepository repo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('lm_video_import_');
      final contentRoot = Directory(p.join(tempDir.path, 'content'));
      contentRoot.createSync(recursive: true);
      File(p.join(contentRoot.path, 'sections.json')).writeAsStringSync(
        jsonEncode({
          'version': 1,
          'sections': [
            {'id': 'entomology', 'title': 'Entomology', 'shortTitle': 'Insects'},
          ],
        }),
      );
      repo = ContentRepository(
        resolveRoot: () async => contentRoot,
        readBundle: (_) async => '{}',
        listBundle: () async => [],
      );
      await repo.load();
    });

    tearDown(() async {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    test('copies any filename into the selected section video.mp4', () async {
      final source = File(p.join(tempDir.path, 'my_clip.mp4'));
      await source.writeAsBytes([0, 1, 2, 3]);

      final importer = VideoImporter(repo: repo);
      final result = await importer.importFiles(
        [PlatformFile(path: source.path, name: 'my_clip.mp4', size: 4)],
        targetSectionId: 'entomology',
      );

      expect(result.imported, ['entomology']);
      expect(result.skipped, isEmpty);
      final dest = File(p.join(tempDir.path, 'content', 'entomology', 'video.mp4'));
      expect(dest.existsSync(), isTrue);
      expect(await dest.readAsBytes(), [0, 1, 2, 3]);
    });

    test('clearSectionVideo removes video.mp4', () async {
      final sectionDir = Directory(p.join(tempDir.path, 'content', 'entomology'));
      sectionDir.createSync(recursive: true);
      final video = File(p.join(sectionDir.path, 'video.mp4'));
      await video.writeAsBytes([9, 9, 9, 9]);

      final importer = VideoImporter(repo: repo);
      final result = await importer.clearSectionVideo('entomology');

      expect(result.removed, isTrue);
      expect(video.existsSync(), isFalse);
    });

    test('clearSectionVideo is a no-op when file is missing', () async {
      final importer = VideoImporter(repo: repo);
      final result = await importer.clearSectionVideo('entomology');
      expect(result.removed, isFalse);
    });

    test('replaces an existing video.mp4', () async {
      final sectionDir = Directory(p.join(tempDir.path, 'content', 'entomology'));
      sectionDir.createSync(recursive: true);
      final oldVideo = File(p.join(sectionDir.path, 'video.mp4'));
      await oldVideo.writeAsBytes([9, 9, 9]);

      final source = File(p.join(tempDir.path, 'new.mp4'));
      await source.writeAsBytes([1, 2]);

      final importer = VideoImporter(repo: repo);
      final result = await importer.importFiles(
        [PlatformFile(path: source.path, name: 'new.mp4', size: 2)],
        targetSectionId: 'entomology',
      );

      expect(result.imported, ['entomology']);
      expect(await oldVideo.readAsBytes(), [1, 2]);
    });
  });

  group('VideoImporter.describeImportError', () {
    test('maps errno 28 to a short storage message', () {
      final msg = VideoImporter.describeImportError(
        const FileSystemException(
          'Cannot copy file',
          '',
          OSError('No space left on device', 28),
        ),
      );
      expect(msg, contains('Not enough storage'));
      expect(msg, contains('Clear the current video'));
    });
  });

  group('VideoImporter.matchSectionId', () {
    test('exact section IDs match', () {
      expect(
        VideoImporter.matchSectionId('david_livingstone.mp4'),
        'david_livingstone',
      );
      expect(VideoImporter.matchSectionId('entomology.mp4'), 'entomology');
      expect(VideoImporter.matchSectionId('ethnography.mp4'), 'ethnography');
      expect(
        VideoImporter.matchSectionId('plant_diversity.mp4'),
        'plant_diversity',
      );
      expect(
        VideoImporter.matchSectionId('snakes_gallery.mp4'),
        'snakes_gallery',
      );
    });

    test('aliases are honoured', () {
      expect(VideoImporter.matchSectionId('livingstone.mov'), 'david_livingstone');
      expect(VideoImporter.matchSectionId('insects.mp4'), 'entomology');
      expect(VideoImporter.matchSectionId('plants.mp4'), 'plant_diversity');
      expect(VideoImporter.matchSectionId('snakes.mp4'), 'snakes_gallery');
    });

    test('matching is case-insensitive', () {
      expect(
        VideoImporter.matchSectionId('David_Livingstone.MP4'),
        'david_livingstone',
      );
    });

    test('longest key wins so david_livingstone outranks bare livingstone',
        () {
      expect(
        VideoImporter.matchSectionId('david_livingstone-final.mp4'),
        'david_livingstone',
      );
    });

    test('unknown filename returns null', () {
      expect(VideoImporter.matchSectionId('random.mp4'), isNull);
      expect(VideoImporter.matchSectionId('IMG_0001.mp4'), isNull);
    });
  });
}