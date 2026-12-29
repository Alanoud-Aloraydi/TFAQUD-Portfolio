import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:flutter/material.dart';
import 'package:app/features/appointments/domain/entities/appointment_reminder_lead.dart';

/// What the visit form holds and the rules it is checked by
class AppointmentFormData extends ChangeNotifier {
  AppointmentFormData(DateTime today) : days = <DateTime>[today];

  AppointmentKind kind = AppointmentKind.followUp;
  List<DateTime> days;
  TimeOfDay time = const TimeOfDay(hour: 10, minute: 0);
  String remoteMethod = 'video';
  final Set<String> companionIds = <String>{};
  int lead = defaultAppointmentLead;
  final TextEditingController place = TextEditingController();
  final TextEditingController clinic = TextEditingController();
  final TextEditingController otherKind = TextEditingController();
  String? errorKey;
  bool _filled = false;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  // An answer to a field takes its error away
  void answer(VoidCallback change) => update(() {
    change();
    errorKey = null;
  });

  void refuse(String key) => update(() => errorKey = key);

  void fill(CareAppointment value) {
    if (_filled) return;
    _filled = true;
    clinic.text = value.specialty ?? '';
    kind = value.kind;
    otherKind.text = value.otherKind ?? '';
    days = <DateTime>[value.scheduledOn];
    final parts = value.time.split(':');
    time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    place.text = value.place ?? '';
    remoteMethod = value.remoteMethod ?? 'video';
    lead = value.reminderLeadMinutes;
    companionIds
      ..clear()
      ..addAll(value.companions.map((item) => item.id));
  }

  bool isReady(DateTime now) {
    final String? issue =
        _missing ??
        (wallClockAt(days.first, _clock).isBefore(now)
            ? 'appointments.time_in_past'
            : null);
    update(() => errorKey = issue);
    return issue == null;
  }

  String get _clock =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  String? get _missing {
    if (kind == AppointmentKind.other && otherKind.text.trim().isEmpty) {
      return 'appointments.kind_required';
    }
    if (kind != AppointmentKind.remote && place.text.trim().isEmpty) {
      return 'appointments.place_required';
    }
    if (days.isEmpty) return 'appointments.days_required';
    return null;
  }

  AppointmentDraft get draft => AppointmentDraft(
    specialty: clinic.text.trim().isEmpty ? null : clinic.text.trim(),
    kind: kind,
    otherKind: kind == AppointmentKind.other ? otherKind.text.trim() : null,
    scheduledOn: days.first,
    time: _clock,
    place: kind == AppointmentKind.remote ? null : place.text.trim(),
    remoteMethod: kind == AppointmentKind.remote ? remoteMethod : null,
    companionAccountIds: companionIds.toList(),
    reminderLeadMinutes: lead,
    alsoOn: days.skip(1).toList(),
  );

  @override
  void dispose() {
    place.dispose();
    clinic.dispose();
    otherKind.dispose();
    super.dispose();
  }
}
