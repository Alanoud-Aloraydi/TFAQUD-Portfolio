import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DateCalendar { hijri, gregorian }

abstract final class AppCalendar {
  static const String _key = 'date_calendar';

  static final ValueNotifier<DateCalendar> choice = ValueNotifier<DateCalendar>(
    DateCalendar.hijri,
  );

  static Future<void> restore() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString(_key);
    choice.value = DateCalendar.values.firstWhere(
      (DateCalendar value) => value.name == saved,
      orElse: () => DateCalendar.hijri,
    );
  }

  static Future<void> choose(DateCalendar value) async {
    choice.value = value;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value.name);
  }
}
