import 'package:app/core/utils/api_date.dart';
import 'package:app/features/circles/domain/entities/complete_circle_request.dart';

class CompleteCircleRequestModel {
  const CompleteCircleRequestModel(this._request, [this._timeZone]);

  final CompleteCircleRequest _request;
  final String? _timeZone;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': _request.name,
    'birth_date': apiDate(_request.birthDate),
    'city': _request.city,
    'time_zone': ?_timeZone,
  };
}
