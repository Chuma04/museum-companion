import 'slide.dart';

enum TopicKind {
  story,
  hub;

  static TopicKind fromJson(dynamic value) {
    if (value == 'hub') return TopicKind.hub;
    return TopicKind.story;
  }
}

class SubTopic {
  const SubTopic({
    required this.id,
    required this.title,
    required this.intro,
    required this.slides,
    this.kind = TopicKind.story,
    this.children = const [],
    this.parentId,
  });

  final String id;
  final String title;
  final String intro;
  final List<Slide> slides;
  final TopicKind kind;
  final List<String> children;
  final String? parentId;

  bool get isHub => kind == TopicKind.hub;

  factory SubTopic.fromJson({
    required String id,
    required Map<String, dynamic> topicJson,
    Map<String, dynamic>? slidesJson,
  }) {
    final slides = slidesJson == null
        ? const <Slide>[]
        : (slidesJson['slides'] as List<dynamic>)
            .map((e) => Slide.fromJson(e as Map<String, dynamic>))
            .toList(growable: false);
    final childrenRaw = topicJson['children'] as List<dynamic>?;
    return SubTopic(
      id: id,
      title: topicJson['title'] as String,
      intro: (topicJson['intro'] as String?) ?? '',
      slides: slides,
      kind: TopicKind.fromJson(topicJson['kind']),
      children: childrenRaw == null
          ? const []
          : childrenRaw.map((e) => e as String).toList(growable: false),
      parentId: topicJson['parentId'] as String?,
    );
  }
}
