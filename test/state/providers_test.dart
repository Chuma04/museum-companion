import 'package:flutter/material.dart' show Color;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/content_repository.dart';
import 'package:livingstone_museum/models/section.dart';
import 'package:livingstone_museum/models/sections_index.dart';
import 'package:livingstone_museum/models/sub_topic.dart';
import 'package:livingstone_museum/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements ContentRepository {
  _FakeRepo(this._loaded);
  final LoadedContent _loaded;
  @override
  Future<LoadedContent> load() async => _loaded;
  @override
  Future<SubTopic> loadSubTopic({
    required String sectionId,
    required String subTopicId,
  }) async =>
      throw UnimplementedError();
  @override
  String resolveAssetPath(String sectionId, String relativeAssetPath) =>
      '/fake/$sectionId/$relativeAssetPath';
  @override
  String resolveSubTopicAssetPath(
    String sectionId,
    String subTopicId,
    String relativeAssetPath,
  ) =>
      '/fake/$sectionId/$subTopicId/$relativeAssetPath';

  @override
  String resolveSubTopicThumbnailPath(String sectionId, String topicId) =>
      '/fake/$sectionId/$topicId/images/01.jpg';
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('contentProvider returns loaded content', () async {
    const fakeSection = Section(
      id: 'entomology',
      title: 'Entomology',
      intro: '',
      video: 'video.mp4',
      poster: 'poster.jpg',
      accent: Color(0xFFC8581F),
      subTopicIds: [],
    );
    const fakeContent = LoadedContent(
      sectionsIndex: SectionsIndex(
        sections: [
          SectionsIndexEntry(
            id: 'entomology',
            title: 'Entomology',
            shortTitle: 'Insects',
          ),
        ],
      ),
      sectionsById: {'entomology': fakeSection},
    );
    final container = ProviderContainer(
      overrides: [
        contentRepositoryProvider.overrideWithValue(_FakeRepo(fakeContent)),
      ],
    );
    addTearDown(container.dispose);

    final loaded = await container.read(contentProvider.future);
    expect(loaded.sectionsById['entomology']?.title, 'Entomology');
  });

  test('tabletConfigProvider exposes a loaded config', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final config = await container.read(tabletConfigProvider.future);
    expect(config.homeSectionId, isNull);
  });
}
