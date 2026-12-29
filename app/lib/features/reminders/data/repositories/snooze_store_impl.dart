import 'dart:convert';

import 'package:app/core/storage/key_value_store.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/features/reminders/domain/repositories/snooze_store.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

class SnoozeStoreImpl implements SnoozeStore {
  const SnoozeStoreImpl(this._store);

  static const String _key = 'dose_card_snoozes';

  final KeyValueStore _store;

  @override
  Future<Map<String, SnoozeSlot>> read() async {
    final String? raw = await _store.getString(_key);
    if (raw == null) return const <String, SnoozeSlot>{};
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? _decoded(decoded)
          : const <String, SnoozeSlot>{};
    } on FormatException {
      return const <String, SnoozeSlot>{};
    }
  }

  @override
  Future<void> write(Map<String, SnoozeSlot> entries) => entries.isEmpty
      ? _store.remove(_key)
      : _store.setString(_key, _encoded(entries));

  Map<String, SnoozeSlot> _decoded(Map<String, dynamic> decoded) {
    final Map<String, SnoozeSlot> entries = <String, SnoozeSlot>{};
    for (final MapEntry<String, dynamic> entry in decoded.entries) {
      final Object? value = entry.value;
      if (value is! Map<String, dynamic>) continue;
      final Object? at = value['at'];
      final Object? slot = value['slot'];
      final Object? circleId = value['circle'];
      final Object? subject = value['subject'];
      final DateTime? moment = at is String ? DateTime.tryParse(at) : null;
      final SnoozedTask? task = SnoozedTask.values
          .where((SnoozedTask item) => item.name == value['task'])
          .firstOrNull;
      if (moment == null ||
          slot is! int ||
          circleId is! String ||
          subject is! String ||
          task == null) {
        continue;
      }
      if (slot < 0 || slot >= maxCardSnoozes) continue;
      entries.putIfAbsent(
        entry.key,
        () => (
          snooze: TaskSnooze(
            circleId: circleId,
            task: task,
            subject: subject,
            at: moment.toUtc(),
          ),
          slot: slot,
        ),
      );
    }
    return entries;
  }

  String _encoded(Map<String, SnoozeSlot> entries) =>
      jsonEncode(<String, Object>{
        for (final MapEntry<String, SnoozeSlot> entry in entries.entries)
          entry.key: <String, Object>{
            'at': entry.value.snooze.at.toUtc().toIso8601String(),
            'slot': entry.value.slot,
            'circle': entry.value.snooze.circleId,
            'task': entry.value.snooze.task.name,
            'subject': entry.value.snooze.subject,
          },
      });
}
