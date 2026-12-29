import 'package:app/core/utils/api_date.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_self_circle.dart';

class NewPatientCircleModel {
  const NewPatientCircleModel(this._circle, [this._timeZone]);

  final NewPatientCircle _circle;
  final String? _timeZone;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'patient_first_name': _circle.patientFirstName,
    'patient_last_name': _circle.patientLastName,
    'birth_date': apiDate(_circle.birthDate),
    'city': _circle.city,
    'time_zone': ?_timeZone,
  };
}

class NewSelfCircleModel {
  const NewSelfCircleModel(this._circle, [this._timeZone]);

  final NewSelfCircle _circle;
  final String? _timeZone;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': _circle.name,
    'birth_date': apiDate(_circle.birthDate),
    'city': _circle.city,
    'time_zone': ?_timeZone,
  };
}
