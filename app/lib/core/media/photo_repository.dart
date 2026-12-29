import 'package:app/core/errors/failure.dart';
import 'package:app/core/media/kept_photos.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:flutter/foundation.dart';
import 'package:multiple_result/multiple_result.dart';

/// The photos kept on the phone which a refresh reads again
abstract interface class PhotoCache {
  Listenable get changes;

  void invalidateCache();
}

abstract interface class PhotoRepository implements PhotoCache, KeptPhotos {
  // Null when there is no photo
  Future<Result<Uint8List?, Failure>> load(PhotoRef photo);

  Future<Result<void, Failure>> save(PhotoRef photo, Uint8List bytes);

  // The chosen character goes with the photo
  Future<Result<void, Failure>> remove(PhotoRef photo);

  Future<Result<void, Failure>> chooseAvatar(PhotoRef photo, String code);
}
