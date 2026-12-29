import 'package:app/core/storage/key_value_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesStore implements KeyValueStore {
  const SharedPreferencesStore();

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<bool?> getBool(String key) async => (await _prefs).getBool(key);

  @override
  Future<void> setBool(String key, bool value) async =>
      (await _prefs).setBool(key, value);

  @override
  Future<String?> getString(String key) async => (await _prefs).getString(key);

  @override
  Future<void> setString(String key, String value) async =>
      (await _prefs).setString(key, value);

  @override
  Future<List<String>?> getStringList(String key) async =>
      (await _prefs).getStringList(key);

  @override
  Future<void> setStringList(String key, List<String> value) async =>
      (await _prefs).setStringList(key, value);

  @override
  Future<void> remove(String key) async => (await _prefs).remove(key);
}
