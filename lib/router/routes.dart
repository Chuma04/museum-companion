abstract final class Routes {
  static const firstRun = '/first-run';
  static const admin = '/admin';

  /// Onboarding: choose backdrop video before first visit to section home.
  static String galleryVideoSetup(String sectionId) => '/setup-video/$sectionId';

  static const galleryVideoSetupPattern = '/setup-video/:sectionId';

  /// Section home — `/section/:sectionId`
  static String section(String sectionId) => '/section/$sectionId';

  /// Sub-topic story — `/section/:sectionId/:topicId`
  static String subTopic(String sectionId, String topicId) =>
      '/section/$sectionId/$topicId';

  static const sectionPattern = '/section/:sectionId';
  static const subTopicPattern = '/section/:sectionId/:topicId';
}
