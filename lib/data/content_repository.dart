import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../models/section.dart';
import '../models/sections_index.dart';
import '../models/sub_topic.dart';

/// Metadata from `topic.json` used for section-home and hub cards.
class TopicCardMeta {
  const TopicCardMeta({
    required this.title,
    this.cardImage,
    this.children = const [],
  });

  final String title;
  final String? cardImage;
  final List<String> children;
}

class LoadedContent {
  const LoadedContent({
    required this.sectionsIndex,
    required this.sectionsById,
    this.subTopicTitles = const {},
    this.subTopicMeta = const {},
  });

  final SectionsIndex sectionsIndex;
  final Map<String, Section> sectionsById;

  /// `subTopicTitles[sectionId][topicId]` → display title for cards.
  final Map<String, Map<String, String>> subTopicTitles;

  /// Full card metadata per topic (title, optional card image, hub children).
  final Map<String, Map<String, TopicCardMeta>> subTopicMeta;
}

typedef RootResolver = Future<Directory> Function();
typedef BundleReader = Future<String> Function(String assetKey);
typedef BundleLister = Future<List<String>> Function();

class ContentRepository {
  ContentRepository({
    RootResolver? resolveRoot,
    BundleReader? readBundle,
    BundleLister? listBundle,
  })  : _resolveRoot = resolveRoot ?? _defaultResolveRoot,
        _readBundle = readBundle ?? _defaultReadBundle,
        _listBundle = listBundle ?? _defaultListBundle;

  final RootResolver _resolveRoot;
  final BundleReader _readBundle;
  final BundleLister _listBundle;

  Directory? _root;
  Map<String, Map<String, TopicCardMeta>> _subTopicMeta = {};

  static Future<Directory> _defaultResolveRoot() async {
    final ext = await getExternalStorageDirectory();
    if (ext == null) {
      throw const FileSystemException(
        'No external storage directory available',
      );
    }
    return Directory(p.join(ext.path, K.contentSubdir));
  }

  static Future<String> _defaultReadBundle(String key) =>
      rootBundle.loadString(key);

  static Future<List<String>> _defaultListBundle() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest
        .listAssets()
        .where((k) => k.startsWith('assets/content/'))
        .toList(growable: false);
  }

  Future<LoadedContent> load() async {
    final root = await _resolveRoot();
    _root = root;
    final indexFile = File(p.join(root.path, 'sections.json'));
    if (!indexFile.existsSync()) {
      await _seedFromBundle(root);
    }
    final indexJson =
        jsonDecode(indexFile.readAsStringSync()) as Map<String, dynamic>;
    final index = SectionsIndex.fromJson(indexJson);
    final sectionsById = <String, Section>{};
    final subTopicTitles = <String, Map<String, String>>{};
    final subTopicMeta = <String, Map<String, TopicCardMeta>>{};
    for (final entry in index.sections) {
      final sectionFile = File(p.join(root.path, entry.id, 'section.json'));
      if (!sectionFile.existsSync()) continue;
      final sectionJson =
          jsonDecode(sectionFile.readAsStringSync()) as Map<String, dynamic>;
      final section = Section.fromJson(sectionJson);
      sectionsById[entry.id] = section;
      final meta = _indexTopicMeta(Directory(p.join(root.path, entry.id)));
      subTopicMeta[entry.id] = meta;
      subTopicTitles[entry.id] = {
        for (final e in meta.entries) e.key: e.value.title,
      };
    }
    _subTopicMeta = subTopicMeta;
    return LoadedContent(
      sectionsIndex: index,
      sectionsById: sectionsById,
      subTopicTitles: subTopicTitles,
      subTopicMeta: subTopicMeta,
    );
  }

  Future<SubTopic> loadSubTopic({
    required String sectionId,
    required String subTopicId,
  }) async {
    final root = _root!;
    final topicFile =
        File(p.join(root.path, sectionId, subTopicId, 'topic.json'));
    final topicJson =
        jsonDecode(topicFile.readAsStringSync()) as Map<String, dynamic>;
    final slidesFile =
        File(p.join(root.path, sectionId, subTopicId, 'slides.json'));
    Map<String, dynamic>? slidesJson;
    if (slidesFile.existsSync()) {
      slidesJson =
          jsonDecode(slidesFile.readAsStringSync()) as Map<String, dynamic>;
    }
    return SubTopic.fromJson(
      id: subTopicId,
      topicJson: topicJson,
      slidesJson: slidesJson,
    );
  }

  static Map<String, TopicCardMeta> _indexTopicMeta(Directory sectionDir) {
    final meta = <String, TopicCardMeta>{};
    if (!sectionDir.existsSync()) return meta;
    for (final entity in sectionDir.listSync()) {
      if (entity is! Directory) continue;
      final topicId = p.basename(entity.path);
      if (!topicId.startsWith('sub_')) continue;
      final topicFile = File(p.join(entity.path, 'topic.json'));
      if (!topicFile.existsSync()) continue;
      try {
        final topicJson =
            jsonDecode(topicFile.readAsStringSync()) as Map<String, dynamic>;
        final title = (topicJson['title'] as String?)?.trim() ?? topicId;
        final cardImage = topicJson['cardImage'] as String?;
        final childrenRaw = topicJson['children'] as List<dynamic>?;
        final children = childrenRaw == null
            ? const <String>[]
            : childrenRaw.map((e) => e as String).toList(growable: false);
        meta[topicId] = TopicCardMeta(
          title: title,
          cardImage: cardImage,
          children: children,
        );
      } catch (_) {}
    }
    return meta;
  }

  /// Best thumbnail file path for a sub-topic card (exists on disk or falls back).
  String resolveSubTopicThumbnailPath(String sectionId, String topicId) {
    final root = _root!;
    final sectionMeta = _subTopicMeta[sectionId] ?? {};
    return _thumbnailPath(
      root: root,
      sectionId: sectionId,
      topicId: topicId,
      meta: sectionMeta,
      visited: {},
    );
  }

  String _thumbnailPath({
    required Directory root,
    required String sectionId,
    required String topicId,
    required Map<String, TopicCardMeta> meta,
    required Set<String> visited,
  }) {
    if (visited.contains(topicId)) {
      return p.join(root.path, sectionId, 'poster.jpg');
    }
    visited.add(topicId);
    final topicMeta = meta[topicId];
    final relCandidates = <String>[
      if (topicMeta?.cardImage != null && topicMeta!.cardImage!.isNotEmpty)
        topicMeta.cardImage!,
      'images/card.jpg',
      'images/01.jpg',
    ];
    for (final rel in relCandidates) {
      final path = p.join(root.path, sectionId, topicId, rel);
      if (File(path).existsSync()) return path;
    }
    for (final childId in topicMeta?.children ?? const <String>[]) {
      final childPath = _thumbnailPath(
        root: root,
        sectionId: sectionId,
        topicId: childId,
        meta: meta,
        visited: visited,
      );
      if (File(childPath).existsSync() &&
          !childPath.endsWith(p.join(sectionId, 'poster.jpg'))) {
        return childPath;
      }
    }
    return p.join(root.path, sectionId, 'poster.jpg');
  }

  String resolveAssetPath(String sectionId, String relativeAssetPath) {
    final root = _root!;
    return p.join(root.path, sectionId, relativeAssetPath);
  }

  String resolveSubTopicAssetPath(
    String sectionId,
    String subTopicId,
    String relativeAssetPath,
  ) {
    final root = _root!;
    return p.join(root.path, sectionId, subTopicId, relativeAssetPath);
  }

  Future<void> _seedFromBundle(Directory root) async {
    if (!root.existsSync()) root.createSync(recursive: true);
    final assetKeys = await _listBundle();
    for (final key in assetKeys) {
      final relative = key.replaceFirst('assets/content/', '');
      if (relative.isEmpty) continue;
      // Skip video files: they're too large to load into memory via
      // rootBundle.load (OOMs on modest devices). Sideload them with
      // `adb push` or USB to the external content folder instead.
      if (key.endsWith('.mp4') || key.endsWith('.mov')) continue;
      final dest = File(p.join(root.path, relative));
      if (!dest.parent.existsSync()) dest.parent.createSync(recursive: true);
      if (key.endsWith('.json') ||
          key.endsWith('.md') ||
          key.endsWith('.txt')) {
        final contents = await _readBundle(key);
        dest.writeAsStringSync(contents);
      } else {
        final bytes = await rootBundle.load(key);
        dest.writeAsBytesSync(bytes.buffer.asUint8List());
      }
    }
  }
}
