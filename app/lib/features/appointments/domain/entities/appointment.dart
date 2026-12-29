import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment_reminder_lead.dart';
import 'package:app/features/appointments/domain/entities/appointment_series.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/appointments/domain/entities/appointment_kind_group.dart';
export 'package:app/features/appointments/domain/entities/appointment_series.dart';

class CareAppointment extends Equatable {
  const CareAppointment({
    required this.id,
    this.specialty,
    required this.kind,
    required this.otherKind,
    required this.scheduledOn,
    required this.time,
    required this.place,
    required this.remoteMethod,
    required this.companions,
    this.reminderLeadMinutes = defaultAppointmentLead,
    required this.status,
    required this.updatedAt,
    this.seriesId,
    this.createdByName,
    this.updatedByName,
    this.createdBy,
    this.updatedBy,
    this.markedMissed = false,
    this.visitFilled = false,
  });

  final String id;

  final String? specialty;
  final AppointmentKind kind;
  final String? otherKind;
  final DateTime scheduledOn;
  final String time;
  final String? place;
  final String? remoteMethod;
  final List<AppointmentCompanion> companions;

  final String? seriesId;

  Iterable<String> get companionIds =>
      companions.map((AppointmentCompanion companion) => companion.id);

  final int reminderLeadMinutes;

  Duration get reminderLead => Duration(minutes: reminderLeadMinutes);
  final AppointmentStatus status;
  final DateTime updatedAt;

  final bool markedMissed;

  final bool visitFilled;

  final String? createdByName;
  final String? updatedByName;

  final AppointmentCompanion? createdBy;
  final AppointmentCompanion? updatedBy;

  DateTime get scheduledAt => wallClockAt(scheduledOn, time);

  @override
  List<Object?> get props => careAppointmentProps(this);
}

enum AppointmentStatus { scheduled, completed, cancelled }

class AppointmentDraft extends Equatable {
  const AppointmentDraft({
    this.specialty,
    required this.kind,
    required this.otherKind,
    required this.scheduledOn,
    required this.time,
    required this.place,
    required this.remoteMethod,
    required this.companionAccountIds,
    this.reminderLeadMinutes = defaultAppointmentLead,
    this.alsoOn = const <DateTime>[],
  });

  final String? specialty;
  final AppointmentKind kind;
  final String? otherKind;
  final DateTime scheduledOn;
  final String time;
  final String? place;
  final String? remoteMethod;
  final List<String> companionAccountIds;

  final int reminderLeadMinutes;

  final List<DateTime> alsoOn;

  @override
  List<Object?> get props => [
    specialty,
    kind,
    otherKind,
    scheduledOn,
    time,
    place,
    remoteMethod,
    companionAccountIds,
    reminderLeadMinutes,
    alsoOn,
  ];
}

List<Object?> careAppointmentProps(CareAppointment state) => <Object?>[
  state.id,
  state.specialty,
  state.kind,
  state.otherKind,
  state.scheduledOn,
  state.time,
  state.place,
  state.remoteMethod,
  state.companions,
  state.reminderLeadMinutes,
  state.status,
  state.updatedAt,
  state.createdByName,
  state.updatedByName,
  state.createdBy,
  state.updatedBy,
  state.markedMissed,
  state.visitFilled,
];

class AppointmentCompanion extends Equatable {
  const AppointmentCompanion({
    required this.id,
    required this.name,
    this.avatarCode,
  });

  final String id;
  final String name;
  final String? avatarCode;

  @override
  List<Object?> get props => [id, name, avatarCode];
}
