import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/presentation/cubit/appointment_form_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppointmentFormData', () {
    final DateTime today = DateTime(2026, 10, 15);
    final DateTime morning = DateTime.utc(2026, 10, 15, 8);
    late AppointmentFormData form;

    setUp(() {
      form = AppointmentFormData(today);
      addTearDown(form.dispose);
    });

    test('a visit needs a place and a remote one does not', () {
      expect(form.isReady(morning), isFalse);
      expect(form.errorKey, 'appointments.place_required');

      form.answer(() => form.kind = AppointmentKind.remote);
      expect(form.isReady(morning), isTrue);
      expect(form.draft.place, isNull);
      expect(form.draft.remoteMethod, 'video');
    });

    test('another kind needs its name', () {
      form
        ..kind = AppointmentKind.other
        ..place.text = 'مستشفى';

      expect(form.isReady(morning), isFalse);
      expect(form.errorKey, 'appointments.kind_required');
    });

    test('a time that passed is refused', () {
      form.place.text = 'مستشفى';

      expect(form.isReady(DateTime.utc(2026, 10, 15, 11)), isFalse);
      expect(form.errorKey, 'appointments.time_in_past');
    });

    test('the first day is the visit and the rest repeat it', () {
      form
        ..place.text = ' مستشفى '
        ..days = <DateTime>[today, DateTime(2026, 10, 22)];

      expect(form.draft.scheduledOn, today);
      expect(form.draft.alsoOn, <DateTime>[DateTime(2026, 10, 22)]);
      expect(form.draft.place, 'مستشفى');
    });

    test('a visit is filled once so typing is never lost', () {
      final CareAppointment visit = CareAppointment(
        id: 'visit-1',
        kind: AppointmentKind.newVisit,
        otherKind: null,
        scheduledOn: DateTime(2026, 10, 20),
        time: '14:05',
        place: 'عيادة',
        remoteMethod: null,
        companions: const [],
        status: AppointmentStatus.scheduled,
        updatedAt: DateTime.utc(2026, 10),
      );
      form.fill(visit);
      form.place.text = 'عيادة ثانية';
      form.fill(visit);

      expect(form.time, const TimeOfDay(hour: 14, minute: 5));
      expect(form.draft.time, '14:05');
      expect(form.draft.place, 'عيادة ثانية');
    });
  });
}
