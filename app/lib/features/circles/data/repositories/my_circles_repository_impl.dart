import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/localization/care_voice.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/circles/data/datasources/my_circles_local_data_source.dart';
import 'package:app/features/circles/data/datasources/my_circles_remote_data_source.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/repositories/my_circles_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class MyCirclesRepositoryImpl
    with RepositoryGuard
    implements MyCirclesRepository {
  MyCirclesRepositoryImpl(this._remote, this._local);

  final BaseMyCirclesRemoteDataSource _remote;
  final MyCirclesLocalDataSource _local;

  @override
  Future<Result<MyCircles, Failure>> getMyCircles() => guard(() async {
    final MyCircles mine = (await _remote.getMyCircles()).toEntity();
    CareVoice.viewerName = mine.displayName;
    CareVoice.update(<String, String?>{
      for (final CareCircleSummary circle in mine.circles)
        circle.id: circle.isPatient ? null : circle.patientName,
    });
    return mine;
  });

  @override
  void forgetNames() => CareVoice.clear();

  @override
  String? selectedCircle(String accountId) {
    try {
      return _local.selectedCircle(accountId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<void, Failure>> selectCircle(
    String accountId,
    String circleId,
  ) async {
    try {
      await _local.selectCircle(accountId, circleId);
      return const Success(null);
    } catch (_) {
      return const Error(CacheFailure('home.selection_failed'));
    }
  }
}
