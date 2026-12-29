import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/appointments/domain/entities/visit_failures.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:app/features/appointments/domain/repositories/visit_audio.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

class VisitAudioService implements VisitAudio {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  File? _playbackFile;

  @override
  Future<Result<void, Failure>> start() async {
    try {
      if (!await _recorder.hasPermission()) {
        return const Error(MicrophoneDeniedFailure());
      }
      await _record();
      return const Success(null);
    } catch (_) {
      return const Error(VisitAudioFailure());
    }
  }

  Future<void> _record() async {
    final path =
        '${Directory.systemTemp.path}/'
        'tafaqod-visit-${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
      path: path,
    );
  }

  @override
  Future<Result<Uint8List, Failure>> stop() => _try(() async {
    final path = await _recorder.stop();
    if (path == null) throw const FileSystemException('Nothing was recorded');
    final file = File(path);
    try {
      return await file.readAsBytes();
    } finally {
      if (await file.exists()) await file.delete();
    }
  });

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<Result<Duration?, Failure>> prepare(Uint8List bytes) => _try(() async {
    await _player.stop();
    await _clearPlaybackFile();
    final file = File(
      '${Directory.systemTemp.path}/'
      'tafaqod-play-${DateTime.now().microsecondsSinceEpoch}.m4a',
    );
    await file.writeAsBytes(bytes, flush: true);
    _playbackFile = file;
    return _player.setFilePath(file.path);
  });

  @override
  Future<Result<void, Failure>> play() => _try(_player.play);

  @override
  Future<Result<void, Failure>> stopPlayback() => _try(_player.stop);

  // The recorder and the player report trouble in many ways that mean one thing here
  Future<Result<T, Failure>> _try<T>(Future<T> Function() step) async {
    try {
      return Success(await step());
    } catch (_) {
      return const Error(VisitAudioFailure());
    }
  }

  @override
  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
    await _clearPlaybackFile();
  }

  Future<void> _clearPlaybackFile() async {
    final file = _playbackFile;
    _playbackFile = null;
    if (file != null && await file.exists()) await file.delete();
  }
}
