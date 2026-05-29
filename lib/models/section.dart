
import 'package:flutter/material.dart';

class Section {
  const Section({
    required this.id,
    required this.title,
    required this.intro,
    required this.video,
    required this.poster,
    required this.accent,
    required this.subTopicIds,
  });

  final String id;
  final String title;
  final String intro;
  final String video;
  final String poster;
  final Color accent;
  final List<String> subTopicIds;

  factory Section.fromJson(Map<String, dynamic> json) => Section(
        id: json['id'] as String,
        title: json['title'] as String,
        intro: (json['intro'] as String?) ?? '',
        video: json['video'] as String,
        poster: json['poster'] as String,
        accent: _parseHexColor(json['accent'] as String),
        subTopicIds: (json['subTopics'] as List<dynamic>)
            .map((e) => e as String)
            .toList(growable: false),
      );

  static Color _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.parse(cleaned, radix: 16);
    return Color(0xFF000000 | value);
  }
}
