import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/data/tablet_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TabletConfig', () {
    test('homeSectionId is null when never set', () async {
      final config = await TabletConfig.load();
      expect(config.homeSectionId, isNull);
    });

    test('setHomeSectionId persists and is observable on reload', () async {
      final config = await TabletConfig.load();
      await config.setHomeSectionId('entomology');
      expect(config.homeSectionId, 'entomology');

      final reloaded = await TabletConfig.load();
      expect(reloaded.homeSectionId, 'entomology');
    });

    test('idleDuration defaults to 120s, can be overridden', () async {
      final config = await TabletConfig.load();
      expect(config.idleDuration.inSeconds, 120);
      await config.setIdleDurationSeconds(90);
      expect(config.idleDuration.inSeconds, 90);
    });

    test('adminPin defaults to 4321, can be changed', () async {
      final config = await TabletConfig.load();
      expect(config.adminPin, '4321');
      await config.setAdminPin('9876');
      expect(config.adminPin, '9876');
    });
  });
}
