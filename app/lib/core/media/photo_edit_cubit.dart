import 'dart:typed_data';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:multiple_result/multiple_result.dart';

class PhotoEditState extends Equatable {
  const PhotoEditState({
    this.picked,
    this.avatarCode,
    this.removed = false,
    this.changed = false,
    this.saving = false,
  });

  final Uint8List? picked;
  final String? avatarCode;
  final bool removed;
  final bool changed;
  final bool saving;

  @override
  List<Object?> get props => <Object?>[
    picked,
    avatarCode,
    removed,
    changed,
    saving,
  ];
}

/// Holds a new photo until it is saved
class PhotoEditCubit extends Cubit<PhotoEditState> {
  PhotoEditCubit(this._photos, {this._savedCode})
    : super(PhotoEditState(avatarCode: _savedCode));

  final PhotoRepository _photos;
  final String? _savedCode;

  // No bytes means the photo is removed
  void use(Uint8List? bytes) => bytes == null ? remove() : pick(bytes);

  void pick(Uint8List bytes) =>
      emit(PhotoEditState(picked: bytes, changed: true));

  void chooseAvatar(String code) =>
      emit(PhotoEditState(avatarCode: code, changed: true));

  void remove() => emit(const PhotoEditState(removed: true, changed: true));

  Future<bool> hasAny(PhotoRef photo) async =>
      state.picked != null ||
      state.avatarCode != null ||
      (!state.removed && (await _photos.load(photo)).tryGetSuccess() != null);

  // False when the photo was not saved
  Future<bool> save(PhotoRef photo) async {
    if (state.saving) return false;
    final PhotoEditState edit = state;
    emit(_copy(edit, saving: true));
    final Result<void, Failure>? result = await _send(photo, edit);
    if (isClosed) return result?.isSuccess() ?? true;
    emit(_copy(edit, saving: false));
    return result?.isSuccess() ?? true;
  }

  // Null when nothing is new
  Future<Result<void, Failure>>? _send(PhotoRef photo, PhotoEditState edit) {
    final Uint8List? picked = edit.picked;
    final String? code = edit.avatarCode;
    if (picked != null) return _photos.save(photo, picked);
    if (code != null && code != _savedCode) {
      return _photos.chooseAvatar(photo, code);
    }
    return edit.removed ? _photos.remove(photo) : null;
  }

  static PhotoEditState _copy(PhotoEditState edit, {required bool saving}) =>
      PhotoEditState(
        picked: edit.picked,
        avatarCode: edit.avatarCode,
        removed: edit.removed,
        changed: edit.changed,
        saving: saving,
      );
}
