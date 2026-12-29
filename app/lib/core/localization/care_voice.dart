import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

abstract final class CareVoice {
  static final Map<String, String> _patients = <String, String>{};

  static String? viewerName;

  static void update(Map<String, String?> patientNameByCircle) {
    _patients
      ..clear()
      ..addEntries(<MapEntry<String, String>>[
        for (final MapEntry<String, String?> item
            in patientNameByCircle.entries)
          if (item.value case final String name when name.trim().isNotEmpty)
            MapEntry<String, String>(item.key, name.trim()),
      ]);
  }

  static void clear() {
    _patients.clear();
    viewerName = null;
  }

  static String? patientOf(String? circleId) =>
      circleId == null ? null : _patients[circleId];

  static String tr(
    BuildContext context,
    String? circleId,
    String key, {
    List<String> args = const <String>[],
  }) {
    final String? patient = patientOf(circleId);
    final String other = '${key}_other';
    if (patient != null && other.trExists()) {
      return context.tr(other, args: <String>[patient, ...args]);
    }
    return context.tr(key, args: args);
  }
}
