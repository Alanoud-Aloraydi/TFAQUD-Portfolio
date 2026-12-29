enum MeasurementKind { glucose, bp }

enum MeasurementStatus { upcoming, due, missed, read, readLate, skipped }

enum MeasurementOutcome { read, skipped }

enum MeasurementSkipReason {
  forgotten,
  equipmentUnavailable,
  patientRefused,
  unwell,
  other,
}
