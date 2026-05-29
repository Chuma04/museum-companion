import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/models/sub_topic.dart';

void main() {
  group('SubTopic.fromJson', () {
    test('parses hub topic without slides.json', () {
      final topic = SubTopic.fromJson(
        id: 'sub_provinces_hub',
        topicJson: {
          'id': 'sub_provinces_hub',
          'title': 'Unique Plants by Province',
          'intro': 'Overview text.',
          'kind': 'hub',
          'children': ['sub_07_southern', 'sub_08_western'],
        },
      );
      expect(topic.isHub, isTrue);
      expect(topic.children, ['sub_07_southern', 'sub_08_western']);
      expect(topic.slides, isEmpty);
    });

    test('parses leaf topic with parentId', () {
      final topic = SubTopic.fromJson(
        id: 'sub_07_southern',
        topicJson: {
          'id': 'sub_07_southern',
          'title': 'Southern',
          'parentId': 'sub_provinces_hub',
        },
        slidesJson: {
          'slides': [
            {'image': 'images/01.jpg', 'title': 'Baobab', 'body': 'Description.'},
          ],
        },
      );
      expect(topic.parentId, 'sub_provinces_hub');
      expect(topic.slides.length, 1);
    });
  });
}
