import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:equatable/equatable.dart';

class AppointmentGroup {
  const AppointmentGroup(this.shown, this.others);

  final CareAppointment shown;
  final List<CareAppointment> others;

  static List<AppointmentGroup> of(
    List<CareAppointment> visits,
    List<CareAppointment> all,
    DateTime now,
  ) {
    final Map<String, CareAppointment> shown = <String, CareAppointment>{};
    for (final CareAppointment visit in visits) {
      final String? series = visit.seriesId;
      if (series == null) continue;
      final CareAppointment? best = shown[series];
      if (best == null || _before(visit, best, now)) shown[series] = visit;
    }
    return <AppointmentGroup>[
      for (final CareAppointment visit in visits)
        if (visit.seriesId == null)
          AppointmentGroup(visit, const <CareAppointment>[])
        else if (shown[visit.seriesId]?.id == visit.id)
          AppointmentGroup(
            visit,
            <CareAppointment>[
              for (final CareAppointment other in all)
                if (other.seriesId == visit.seriesId && other.id != visit.id)
                  other,
            ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt)),
          ),
    ];
  }

  static bool _before(CareAppointment a, CareAppointment b, DateTime now) {
    final bool aAhead = isUpcomingAppointment(a, now);
    final bool bAhead = isUpcomingAppointment(b, now);
    if (aAhead != bAhead) return aAhead;
    return aAhead
        ? a.scheduledAt.isBefore(b.scheduledAt)
        : a.scheduledAt.isAfter(b.scheduledAt);
  }
}

bool isUpcomingAppointment(CareAppointment visit, DateTime now) =>
    visit.status == AppointmentStatus.scheduled &&
    !visit.scheduledAt.isBefore(now);

List<CareAppointment> upcomingAppointments(
  List<CareAppointment> all,
  DateTime now,
) => <CareAppointment>[
  for (final CareAppointment visit in all)
    if (isUpcomingAppointment(visit, now)) visit,
]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

int upcomingBookings(List<CareAppointment> all, DateTime now) =>
    AppointmentGroup.of(upcomingAppointments(all, now), all, now).length;

class AppointmentCompanions extends Equatable {
  const AppointmentCompanions(this.people, {this.patientHasPhone = true});

  final List<AppointmentCompanion> people;

  final bool patientHasPhone;

  @override
  List<Object?> get props => [people, patientHasPhone];
}
