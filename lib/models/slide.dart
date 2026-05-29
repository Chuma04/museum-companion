class Slide {
  const Slide({
    required this.image,
    required this.title,
    required this.body,
    this.layout,
  });

  final String image;
  final String title;
  final String body;

  /// When `"imageHero"`, show a full-bleed image slide (no title block).
  final String? layout;

  bool get isImageHero => layout == 'imageHero';

  bool get isTextCenter => layout == 'textCenter';

  bool get hasImage => image.isNotEmpty;

  factory Slide.fromJson(Map<String, dynamic> json) => Slide(
        image: json['image'] as String,
        title: json['title'] as String,
        body: (json['body'] as String?) ?? '',
        layout: json['layout'] as String?,
      );
}
