import 'package:app/features/snoozes/data/models/snooze_share_model.dart';
import 'package:app/features/snoozes/domain/entities/snooze_share.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/network/circle_endpoints.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/snoozes/domain/repositories/snooze_sharing.dart';
import 'package:multiple_result/multiple_result.dart';

class SnoozeSharingImpl with RepositoryGuard implements SnoozeSharing {
  const SnoozeSharingImpl(this._client);

  final DioClient _client;

  @override
  Future<Result<void, Failure>> share(SnoozeShare snooze) => guard(
    () => _client.put(
      CircleEndpoints.taskSnoozes(snooze.circleId),
      data: snooze.toJson(),
    ),
  );
}
