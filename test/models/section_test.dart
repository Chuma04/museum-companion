import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/slide.dart';

void main() {
  group('SectionsIndex.fromJson', () {
    test('parses a v1 sections.json with 5 sections', () {
      final json = {
        'version': 1,
        'sections': [
          {'id': 'entomology', 'title': 'Entomology', 'shortTitle': 'Insects'},
          {
            'id': 'plant_diversity',
            'title': 'Plant Diversity',
            'shortTitle': 'Botany',
          },
        ],
      };
      final idx = SectionsIndex.fromJson(json);
      expect(idx.sections.length, 2);
      expect(idx.sections.first.id, 'entomology');
      expect(idx.sections.last.shortTitle, 'Botany');
    });

    test('throws FormatException on unsupported version', () {
      final json = {'version': 99, 'sections': <dynamic>[]};
      expect(() => SectionsIndex.fromJson(json), throwsFormatException);
    });
  });

  group('Section.fromJson', () {
    test('parses section.json including subTopics and accent', () {
      final json = {
        'id': 'entomology',
        'title': 'Entomology',
        'intro': 'The insects of southern Africa.',
        'video': 'video.mp4',
        'poster': 'poster.jpg',
        'accent': '#C8581F',
        'subTopics': ['sub_beetles', 'sub_butterflies'],
      };
      final s = Section.fromJson(json);
      expect(s.id, 'entomology');
      expect(s.video, 'video.mp4');
      expect(s.accent, const Color(0xFFC8581F));
      expect(s.subTopicIds, ['sub_beetles', 'sub_butterflies']);
    });
  });

  group('Slide.fromJson', () {
    test('parses a slide entry', () {
      final json = {
        'image': 'images/01.jpg',
        'title': 'Jewel Beetle',
        'body': 'Family Buprestidae...',
      };
      final s = Slide.fromJson(json);
      expect(s.image, 'images/01.jpg');
      expect(s.title, 'Jewel Beetle');
      expect(s.body, 'Family Buprestidae...');
    });

    test('parses a slide with empty body', () {
      final s = Slide.fromJson({
        'image': 'images/02.jpg',
        'title': 'Field Notes',
        'body': '',
      });
      expect(s.body, isEmpty);
    });

    test('parses imageHero layout', () {
      final s = Slide.fromJson({
        'image': 'images/03.jpg',
        'title': '',
        'body': '',
        'layout': 'imageHero',
      });
      expect(s.isImageHero, isTrue);
    });
  });
}
