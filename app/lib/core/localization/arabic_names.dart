import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';

String withArticle(String name) {
  final String value = name.trim();
  if (value.isEmpty || value.startsWith('ال')) return value;
  final int first = value.codeUnitAt(0);
  final bool arabic = first >= 0x0621 && first <= 0x064A;
  return arabic ? 'ال$value' : value;
}

String clockText(String time) {
  final List<String> parts = time.split(':');
  return _twelveHour(int.parse(parts[0]), int.parse(parts[1]));
}

String timeOfDayText(TimeOfDay time) => _twelveHour(time.hour, time.minute);

String wallTimeText(DateTime at) => _twelveHour(at.hour, at.minute);

String _twelveHour(int hour, int minute) =>
    '${hour % 12 == 0 ? 12 : hour % 12}:'
    '${minute.toString().padLeft(2, '0')} '
    '${(hour < 12 ? 'common.am' : 'common.pm').tr()}';

enum ArabicCount { minutes, hours, days }

String arabicPluralForm(int count) {
  if (count == 0) return 'zero';
  if (count == 1) return 'one';
  if (count == 2) return 'two';
  final int lastTwo = count % 100;
  if (lastTwo >= 3 && lastTwo <= 10) return 'few';
  if (lastTwo >= 11) return 'many';
  return 'other';
}

String arabicCount(BuildContext context, ArabicCount unit, int count) =>
    context.tr(
      'counts.${unit.name}.${arabicPluralForm(count)}',
      args: <String>['$count'],
    );
