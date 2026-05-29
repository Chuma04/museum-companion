import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class TabletConfig {
  TabletConfig._(this._prefs);

  final SharedPreferences _prefs;

  static const _keyHomeSection = 'home_section_id';
  static const _keyIdleSeconds = 'idle_seconds';
  static const _keyAdminPin = 'admin_pin';

  static Future<TabletConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return TabletConfig._(prefs);
  }

  String? get homeSectionId => _prefs.getString(_keyHomeSection);

  Duration get idleDuration {
    final seconds =
        _prefs.getInt(_keyIdleSeconds) ?? K.defaultIdleDuration.inSeconds;
    return Duration(seconds: seconds);
  }

  String get adminPin => _prefs.getString(_keyAdminPin) ?? K.defaultAdminPin;

  Future<void> setHomeSectionId(String id) =>
      _prefs.setString(_keyHomeSection, id);

  Future<void> setIdleDurationSeconds(int seconds) =>
      _prefs.setInt(_keyIdleSeconds, seconds);

  Future<void> setAdminPin(String pin) => _prefs.setString(_keyAdminPin, pin);
}
