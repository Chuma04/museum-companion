import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lm_repo_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  ContentRepository makeRepo({required Map<String, String> bundle}) {
    return ContentRepository(
      resolveRoot: () async => Directory(p.join(tempDir.path, 'content')),
      readBundle: (key) async =>
          bundle[key] ?? (throw FileSystemException('missing asset: $key')),
      listBundle: () async => bundle.keys.toList(),
    );
  }

  group('ContentRepository.load', () {
    test('seeds from bundle when external folder is empty', () async {
      final bundle = {
        'assets/content/sections.json': jsonEncode({
          'version': 1,
          'sections': [
            {
              'id': 'entomology',
              'title': 'Entomology',
              'shortTitle': 'Insects',
            },
          ],
        }),
        'assets/content/entomology/section.json': jsonEncode({
          'id': 'entomology',
          'title': 'Entomology',
          'intro': 'Insects of southern Africa.',
          'video': 'video.mp4',
          'poster': 'poster.jpg',
          'accent': '#C8581F',
          'subTopics': <String>[],
        }),
      };
      final repo = makeRepo(bundle: bundle);
      final result = await repo.load();
      expect(result.sectionsIndex.sections.length, 1);
      expect(result.sectionsById['entomology']?.title, 'Entomology');

      // Verify seeded to disk
      final seededIndex =
          File(p.join(tempDir.path, 'content', 'sections.json'));
      expect(seededIndex.existsSync(), isTrue);
    });

    test('uses external folder when populated, ignores bundle', () async {
      final root = Directory(p.join(tempDir.path, 'content'))
        ..createSync(recursive: true);
      File(p.join(root.path, 'sections.json')).writeAsStringSync(
        jsonEncode({
          'version': 1,
          'sections': [
            {
              'id': 'snakes_gallery',
              'title': 'Snakes Gallery',
              'shortTitle': 'Snakes',
            },
          ],
        }),
      );
      Directory(p.join(root.path, 'snakes_gallery')).createSync();
      File(p.join(root.path, 'snakes_gallery', 'section.json'))
          .writeAsStringSync(
        jsonEncode({
          'id': 'snakes_gallery',
          'title': 'Snakes Gallery',
          'intro': 'Live reptile-house intro.',
          'video': 'video.mp4',
          'poster': 'poster.jpg',
          'accent': '#7A4A24',
          'subTopics': <String>[],
        }),
      );

      final repo = makeRepo(bundle: const {});
      final result = await repo.load();
      expect(result.sectionsById['snakes_gallery']?.title, 'Snakes Gallery');
    });

    test('returns absolute file paths for video and images', () async {
      final root = Directory(p.join(tempDir.path, 'content'))
        ..createSync(recursive: true);
      File(p.join(root.path, 'sections.json')).writeAsStringSync(
        jsonEncode({
          'version': 1,
          'sections': [
            {
              'id': 'plant_diversity',
              'title': 'Plant Diversity',
              'shortTitle': 'Botany',
            },
          ],
        }),
      );
      Directory(p.join(root.path, 'plant_diversity')).createSync();
      File(p.join(root.path, 'plant_diversity', 'section.json'))
          .writeAsStringSync(
        jsonEncode({
          'id': 'plant_diversity',
          'title': 'Plant Diversity',
          'intro': '',
          'video': 'video.mp4',
          'poster': 'poster.jpg',
          'accent': '#5A7A2F',
          'subTopics': <String>[],
        }),
      );

      final repo = makeRepo(bundle: const {});
      await repo.load();
      final videoPath = repo.resolveAssetPath('plant_diversity', 'video.mp4');
      expect(
        videoPath,
        equals(p.join(root.path, 'plant_diversity', 'video.mp4')),
      );
    });
  });
}
