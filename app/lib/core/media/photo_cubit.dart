import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// One photo which is read again when any photo changes
class PhotoCubit extends Cubit<Uint8List?> {
  PhotoCubit(this._photos, this._photo) : super(null) {
    _photos.changes.addListener(_read);
    _read();
  }

  final PhotoRepository _photos;
  final PhotoRef _photo;
  int _revision = 0;

  void _read() => unawaited(load());

  Future<void> load() async {
    final int current = ++_revision;
    final result = await _photos.load(_photo);
    if (isClosed || current != _revision) return;
    emit(result.tryGetSuccess());
  }

  @override
  Future<void> close() {
    _photos.changes.removeListener(_read);
    return super.close();
  }
}
