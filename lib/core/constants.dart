abstract final class K {
  /// Subdirectory under the app's external-files dir where content lives.
  static const contentSubdir = 'content';

  /// Default idle timeout. Admin can override.
  static const defaultIdleDuration = Duration(seconds: 120);

  /// Default admin PIN. Museum staff should change on first deploy.
  static const defaultAdminPin = '4321';

  /// How long the section home's interactive overlay (title, intro, sub-topic
  /// cards) stays visible after the last touch before auto-fading. The logo
  /// and bottom rail stay visible regardless.
  static const overlayVisibleDuration = Duration(seconds: 12);

  /// Animation duration for shared-axis / fade-through transitions.
  static const transitionDuration = Duration(milliseconds: 300);

  /// Long-press duration to reveal admin entry. Long enough that tourists
  /// won't trigger it accidentally while interacting with the logo.
  static const adminLongPressDuration = Duration(seconds: 5);

  /// Home-section IDs that show the bottom rail of other sections.
  /// Every gallery tablet now stays focused on its own content.
  static const railVisibleForHomeSections = <String>{};

  /// All section IDs (must match folder names under content/).
  static const sectionIds = <String>[
    'david_livingstone',
    'entomology',
    'ethnography',
    'plant_diversity',
    'snakes_gallery',
  ];
}
