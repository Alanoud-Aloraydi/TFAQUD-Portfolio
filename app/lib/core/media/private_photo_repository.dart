import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/core/network/medication_endpoints.dart';
import 'package:app/core/network/circle_endpoints.dart';
import 'package:app/core/network/account_endpoints.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_disk.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/private_files.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class PrivatePhotoRepository with RepositoryGuard implements PhotoRepository {
  PrivatePhotoRepository(this._client, this._files, this._disk, this._tokens)
    : _sessionRevision = _tokens.revision;

  final DioClient _client;
  final PrivateFiles _files;
  final PhotoDisk _disk;
  final TokenStorage _tokens;
  int _sessionRevision;
  final Map<PhotoRef, Future<Result<Uint8List?, Failure>>> _photos = {};
  final ValueNotifier<int> _changes = ValueNotifier<int>(0);

  @override
  Listenable get changes => _changes;

  @override
  Future<Result<Uint8List?, Failure>> load(PhotoRef photo) {
    if (_sessionRevision != _tokens.revision) {
      _photos.clear();
      _sessionRevision = _tokens.revision;
    }
    return _photos.putIfAbsent(photo, () => _fetch(photo));
  }

  Future<Result<Uint8List?, Failure>> _fetch(PhotoRef photo) async {
    final int session = _tokens.revision;
    final String path = _photoPath(photo);
    final KeptPhoto? kept = await _disk.read(path);
    final Result<Uint8List?, Failure> result = await guard(() async {
      final PrivateFile file = await _files.read(path, known: kept?.version);
      final Uint8List? bytes = file.bytes;
      if (bytes == null) return kept?.bytes;
      final String? version = file.version;
      // The person may have signed out while it was read
      if (version != null && session == _tokens.revision) {
        await _disk.write(path, (bytes: bytes, version: version));
      }
      return bytes;
    });
    if (result.isSuccess()) return result;
    final Failure? failure = result.tryGetError();
    if (failure is NotFoundFailure) {
      await _disk.remove(path);
      return const Success(null);
    }
    _photos.remove(photo);
    final bool offline = failure is NetworkFailure || failure is TimeoutFailure;
    return offline && kept != null ? Success(kept.bytes) : result;
  }

  @override
  Future<Result<void, Failure>> save(PhotoRef photo, Uint8List bytes) =>
      _change(
        () => _client.dio.put<void>(
          _photoPath(photo),
          data: bytes,
          options: Options(contentType: 'image/jpeg'),
        ),
      );

  @override
  Future<Result<void, Failure>> remove(PhotoRef photo) =>
      _change(() => _client.delete(_avatarPath(photo)));

  @override
  Future<Result<void, Failure>> chooseAvatar(PhotoRef photo, String code) =>
      _change(
        () => _client.put(_avatarPath(photo), data: {'avatar_code': code}),
      );

  Future<Result<void, Failure>> _change(Future<void> Function() call) async {
    final Result<void, Failure> result = await guard(call);
    // The same photo can be kept under other names so clear them all
    if (result.isSuccess()) clear();
    return result;
  }

  @override
  void invalidateCache() => _photos.clear();

  @override
  Future<void> forget() {
    _photos.clear();
    return _disk.clear();
  }

  void clear() {
    _photos.clear();
    _changes.value++;
  }

  static String _photoPath(PhotoRef photo) => switch (photo) {
    AccountPhoto() => AccountEndpoints.accountPhoto,
    PatientPhoto(:final circleId) => CircleEndpoints.patientPhoto(circleId),
    MemberPhoto(:final circleId, :final accountId) =>
      CircleEndpoints.memberPhoto(circleId, accountId),
    MedicationPhoto(:final circleId, :final planId) =>
      MedicationEndpoints.medicationPhoto(circleId, planId),
  };

  static String _avatarPath(PhotoRef photo) => switch (photo) {
    AccountPhoto() => AccountEndpoints.accountAvatar,
    PatientPhoto(:final circleId) => CircleEndpoints.patientAvatar(circleId),
    MemberPhoto() || MedicationPhoto() => _photoPath(photo),
  };
}
