import 'package:app/core/storage/key_value_store.dart';
import 'package:app/core/utils/watched.dart';

// Whether the server sends the reminders itself
class ServerReminders {
  ServerReminders(this._store);

  final KeyValueStore _store;

  static const String _key = 'server_reminders';

  // Off until read or the server says otherwise
  final WatchedValue<bool> on = WatchedValue<bool>(false);

  bool _answered = false;

  Future<void> read() async {
    final bool? stored = await _store.getBool(_key);
    if (!_answered) on.value = stored ?? false;
  }

  Future<void> set(bool value) async {
    _answered = true;
    on.value = value;
    await _store.setBool(_key, value);
  }
}
