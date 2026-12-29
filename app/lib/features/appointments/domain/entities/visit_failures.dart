import 'package:app/core/errors/failure.dart';

class MicrophoneDeniedFailure extends Failure {
  const MicrophoneDeniedFailure() : super('appointments.microphone_denied');
}

class VisitAudioFailure extends Failure {
  const VisitAudioFailure() : super('appointments.audio_failed');
}
