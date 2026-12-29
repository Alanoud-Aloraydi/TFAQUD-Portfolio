import 'dart:async';

import 'package:app/core/utils/watched.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/features/reminders/domain/repositories/snooze_store.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

class SnoozeLedger {
  SnoozeLedger(this.now, this._store);

  final DateTime Function() now;
  final SnoozeStore _store;
  final Map<String, SnoozeSlot> entries = <String, SnoozeSlot>{};
  final WatchedValue<Map<String, TaskSnooze>> published =
      WatchedValue<Map<String, TaskSnooze>>(const <String, TaskSnooze>{});
  Future<void>? _reading;
  Timer? _ends;

  Future<void> read() => _reading ??= _load();

  Future<void> _load() async {
    final Map<String, SnoozeSlot> stored = await _store.read();
    for (final MapEntry<String, SnoozeSlot> entry in stored.entries) {
      entries.putIfAbsent(entry.key, () => entry.value);
    }
    _publish();
  }

  Future<void> save() async {
    _publish();
    await _store.write(entries);
  }

  Future<void> drop() async {
    await read();
    entries.clear();
    await save();
  }

  int freeSlot() {
    final Set<int> used = <int>{
      for (final SnoozeSlot entry in entries.values) entry.slot,
    };
    for (int slot = 0; slot < maxCardSnoozes; slot++) {
      if (!used.contains(slot)) return slot;
    }
    final String first = entries.keys.first;
    return entries.remove(first)!.slot;
  }

  void _publish() {
    final DateTime moment = now().toUtc();
    published.value = Map<String, TaskSnooze>.unmodifiable(<String, TaskSnooze>{
      for (final MapEntry<String, SnoozeSlot> entry in entries.entries)
        if (entry.value.snooze.at.isAfter(moment))
          entry.key: entry.value.snooze,
    });
    _ends?.cancel();
    _ends = null;
    if (published.value.isEmpty) return;
    final DateTime next = published.value.values
        .map((TaskSnooze snooze) => snooze.at)
        .reduce((DateTime a, DateTime b) => a.isBefore(b) ? a : b);
    _ends = Timer(
      next.difference(moment) + const Duration(seconds: 1),
      _publish,
    );
  }
}
