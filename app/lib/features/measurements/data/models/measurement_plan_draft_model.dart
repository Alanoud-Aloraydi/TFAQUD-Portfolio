import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/data/models/measurement_version_model.dart';
import 'package:app/core/utils/api_date.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan_draft.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';

extension MeasurementPlanDraftJson on MeasurementPlanDraft {
  Map<String, dynamic> toJson({int? expectedVersion}) => {
    'kind': kind.kindName,
    'times': [for (final MeasurementTime item in times) item.toJson()],
    'weekdays': weekdays,
    'starts_on': apiDate(startsOn),
    'effective_from_on': ?(expectedVersion == null ? null : apiDate(startsOn)),
    'missed_after_minutes': missedAfterMinutes,
    'expected_version_number': ?expectedVersion,
  };
}
