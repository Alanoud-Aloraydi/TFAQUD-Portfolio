import 'package:app/features/snoozes/domain/entities/snooze_share.dart';
import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

abstract interface class SnoozeSharing {
  Future<Result<void, Failure>> share(SnoozeShare snooze);
}
