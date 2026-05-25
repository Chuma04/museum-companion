import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/video_importer.dart';

void main() {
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