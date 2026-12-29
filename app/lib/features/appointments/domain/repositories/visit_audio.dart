import 'dart:typed_data';

import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

abstract class VisitAudio {
  Future<Result<void, Failure>> start();

  Future<Result<Uint8List, Failure>> stop();

  Future<void> cancel();

  Future<Result<Duration?, Failure>> prepare(Uint8List bytes);

  Future<Result<void, Failure>> play();

  Future<Result<void, Failure>> stopPlayback();

  Future<void> dispose();
}
