import 'package:app/core/utils/watched.dart';
import 'package:app/core/storage/key_value_store.dart';

// iOS gives no way to hand an allowed permission back
class RemindersEnabled {
  RemindersEnabled(this._store);

  final KeyValueStore _store;
  static const String _key = 'reminders_enabled';

  // On until read so the first reading turns nothing off
  final WatchedValue<bool> on = WatchedValue<bool>(true);

  Future<void> read() async {
    on.value = await _store.getBool(_key) ?? true;
  }

  Future<void> set(bool value) async {
    if (on.value == value) return;
    on.value = value;
    await _store.setBool(_key, value);
  }
}
