import 'package:app/core/network/account_endpoints.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/utils/api_date.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';

abstract class BaseProfileRemoteDataSource {
  Future<void> saveProfile(ProfileChanges changes, {String? timeZone});
}

class ProfileRemoteDataSource implements BaseProfileRemoteDataSource {
  ProfileRemoteDataSource(this._client);

  final DioClient _client;

  @override
  Future<void> saveProfile(ProfileChanges changes, {String? timeZone}) async {
    await _client.put(
      AccountEndpoints.profile,
      data: <String, String?>{
        'first_name': changes.firstName,
        'last_name': changes.lastName,
        'display_name': changes.displayName,
        if (changes.birthDate case final DateTime date)
          'birth_date': apiDate(date),
        'city': ?changes.city,
        'time_zone': ?timeZone,
        'username': ?changes.username,
        if (changes.phoneNumber case final String phone)
          'phone_number': phone.isEmpty ? null : phone,
      },
    );
  }
}
