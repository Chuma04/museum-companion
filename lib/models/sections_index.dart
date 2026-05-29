class SectionsIndexEntry {
  const SectionsIndexEntry({
    required this.id,
    required this.title,
    required this.shortTitle,
  });

  final String id;
  final String title;
  final String shortTitle;

  factory SectionsIndexEntry.fromJson(Map<String, dynamic> json) =>
      SectionsIndexEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        shortTitle: (json['shortTitle'] as String?) ?? json['title'] as String,
      );
}

class SectionsIndex {
  const SectionsIndex({required this.sections});

  final List<SectionsIndexEntry> sections;

  factory SectionsIndex.fromJson(Map<String, dynamic> json) {
    final version = json['version'] as int?;
    if (version != 1) {
      throw FormatException('Unsupported sections.json version: $version');
    }
    return SectionsIndex(
      sections: (json['sections'] as List<dynamic>)
          .map((e) => SectionsIndexEntry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
