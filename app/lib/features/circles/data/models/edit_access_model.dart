import 'package:app/features/circles/domain/entities/edit_access.dart';

abstract final class EditAccessModel {
  static EditAccess fromJson(Object? json, {required bool fallback}) {
    final Map<String, dynamic> values = json is Map<String, dynamic>
        ? json
        : const <String, dynamic>{};
    bool read(CareArea area) => values[area.name] as bool? ?? fallback;
    return EditAccess(
      medications: read(CareArea.medications),
      measurements: read(CareArea.measurements),
      appointments: read(CareArea.appointments),
    );
  }
}
