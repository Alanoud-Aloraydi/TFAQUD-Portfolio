import 'package:app/features/appointments/domain/entities/appointment.dart';

class AppointmentSeries {
  const AppointmentSeries(this.index, this.count);

  final int index;

  final int count;

  static AppointmentSeries? of(
    CareAppointment value,
    List<CareAppointment> all,
  ) {
    final String? series = value.seriesId;
    if (series == null) return null;
    final List<CareAppointment> booked =
        <CareAppointment>[
          for (final CareAppointment item in all)
            if (item.seriesId == series) item,
        ]..sort(
          (CareAppointment a, CareAppointment b) =>
              a.scheduledOn.compareTo(b.scheduledOn),
        );
    if (booked.length < 2) return null;
    final int at = booked.indexWhere(
      (CareAppointment item) => item.id == value.id,
    );
    return at < 0 ? null : AppointmentSeries(at + 1, booked.length);
  }
}

enum AppointmentKind {
  followUp,
  newVisit,
  remote,
  emergency,
  test,
  imaging,
  eyeExam,
  hearingTest,
  surgery,
  physio,
  dialysis,
  therapySession,
  dressing,
  vaccine,
  checkup,
  dental,
  pharmacy,
  mental,
  speech,
  other,
}
