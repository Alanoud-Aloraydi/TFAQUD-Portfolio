import 'package:app/core/utils/account_ids.dart';

bool goesToAppointment({
  required bool isPatient,
  required String? viewerId,
  required Iterable<String> companionIds,
  bool standsIn = false,
}) =>
    isPatient ||
    (standsIn && companionIds.isEmpty) ||
    companionIds.any((String id) => sameAccount(id, viewerId));
