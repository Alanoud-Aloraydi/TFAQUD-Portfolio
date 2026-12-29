import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

bool isMorning(DateTime now, {String? fajr, String? dhuhr}) {
  final int minute = now.hour * 60 + now.minute;
  final int morning = _minuteOf(fajr) ?? _minuteOf(_fallbackFajr)!;
  final int evening = _minuteOf(dhuhr) ?? _minuteOf(_fallbackDhuhr)!;
  return minute >= morning && minute < evening;
}

const String _fallbackFajr = '04:30';
const String _fallbackDhuhr = '12:00';

int? _minuteOf(String? time) {
  final List<String>? parts = time?.split(':');
  if (parts == null || parts.length < 2) return null;
  final int? hour = int.tryParse(parts[0]);
  final int? minute = int.tryParse(parts[1]);
  return hour == null || minute == null ? null : hour * 60 + minute;
}

String greeting(
  BuildContext context,
  DateTime now,
  String? name, {
  String? fajr,
  String? dhuhr,
}) {
  final String key = isMorning(now, fajr: fajr, dhuhr: dhuhr)
      ? 'today_dashboard.good_morning'
      : 'today_dashboard.good_evening';
  final String? shown = name?.trim();
  return shown == null || shown.isEmpty
      ? context.tr(key)
      : context.tr('${key}_name', args: <String>[shown]);
}
