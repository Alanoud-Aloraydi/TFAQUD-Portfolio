import 'package:app/core/localization/arabic_names.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

String durationText(BuildContext context, int minutes) {
  if (minutes < 60) return arabicCount(context, ArabicCount.minutes, minutes);
  final String hours = arabicCount(context, ArabicCount.hours, minutes ~/ 60);
  if (minutes % 60 == 0) return hours;
  return context.tr(
    'counts.and',
    args: <String>[
      hours,
      arabicCount(context, ArabicCount.minutes, minutes % 60),
    ],
  );
}

String lateByText(BuildContext context, Duration late) {
  final int minutes = late.inMinutes < 1 ? 1 : late.inMinutes;
  if (minutes < 3 * 60) return durationText(context, minutes);
  if (minutes < 2 * 24 * 60) {
    return arabicCount(context, ArabicCount.hours, (minutes / 60).round());
  }
  return arabicCount(context, ArabicCount.days, (minutes / (24 * 60)).round());
}

String daysAgo(BuildContext context, int days) {
  if (days <= 0) return context.tr('counts.today');
  if (days == 1) return context.tr('counts.yesterday');
  return context.tr(
    'counts.ago',
    args: <String>[arabicCount(context, ArabicCount.days, days)],
  );
}

String durationWords(BuildContext context, int minutes) {
  if (minutes < 60) {
    return arabicCount(context, ArabicCount.minutes, minutes);
  }
  final String hours = arabicCount(context, ArabicCount.hours, minutes ~/ 60);
  if (minutes % 60 == 0) return hours;
  return context.tr(
    'today_dashboard.and_minutes',
    args: <String>[
      hours,
      arabicCount(context, ArabicCount.minutes, minutes % 60),
    ],
  );
}

String afterDuration(BuildContext context, int minutes) => context.tr(
  'today_dashboard.after',
  args: <String>[durationWords(context, minutes)],
);

String afterMinutesText(int minutes) {
  String count(ArabicCount unit, int n) =>
      'counts.${unit.name}.${arabicPluralForm(n)}'.tr(args: <String>['$n']);
  final String hours = count(ArabicCount.hours, minutes ~/ 60);
  final String words = minutes < 60
      ? count(ArabicCount.minutes, minutes)
      : minutes % 60 == 0
      ? hours
      : 'today_dashboard.and_minutes'.tr(
          args: <String>[hours, count(ArabicCount.minutes, minutes % 60)],
        );
  return 'today_dashboard.after'.tr(args: <String>[words]);
}
