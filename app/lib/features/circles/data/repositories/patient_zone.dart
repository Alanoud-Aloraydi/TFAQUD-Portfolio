import 'package:app/core/utils/device_zone.dart';
import 'package:app/core/constants/cities/cities.dart';

// The zone of a known city or the zone of the phone
Future<String> patientZone(String city, DeviceZone phone) async =>
    Cities.zoneOf(city) ?? await phone.current();
