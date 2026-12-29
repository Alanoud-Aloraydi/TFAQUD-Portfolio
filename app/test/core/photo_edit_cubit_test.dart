import 'dart:typed_data';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/media/photo_edit_cubit.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

void main() {
  group('PhotoEditCubit', () {
    const PhotoRef photo = AccountPhoto();
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2]);
    late _Photos photos;

    setUp(() => photos = _Photos());

    PhotoEditCubit edit({String? savedCode}) {
      final PhotoEditCubit cubit = PhotoEditCubit(photos, savedCode: savedCode);
      addTearDown(cubit.close);
      return cubit;
    }

    test('nothing is sent when nothing is new', () async {
      expect(await edit(savedCode: 'w1_1').save(photo), isTrue);
      expect(photos.calls, isEmpty);
    });

    test('the last choice is the one that is sent', () async {
      final PhotoEditCubit cubit = edit()
        ..pick(bytes)
        ..chooseAvatar('m1_1');
      await cubit.save(photo);
      cubit.pick(bytes);
      await cubit.save(photo);
      cubit.remove();
      await cubit.save(photo);

      expect(photos.calls, <String>['avatar m1_1', 'photo', 'remove']);
    });

    test('a photo that was not saved stays to be tried again', () async {
      photos.answer = const Error(NetworkFailure());
      final PhotoEditCubit cubit = edit()..pick(bytes);

      expect(await cubit.save(photo), isFalse);
      expect(cubit.state.picked, bytes);
      expect(cubit.state.saving, isFalse);
    });

    test('a second tap does not send the photo twice', () async {
      final PhotoEditCubit cubit = edit()..pick(bytes);

      final Future<bool> first = cubit.save(photo);
      expect(await cubit.save(photo), isFalse);
      expect(await first, isTrue);
      expect(photos.calls, <String>['photo']);
    });

    test('a saved photo counts until it is removed', () async {
      photos.saved = bytes;
      final PhotoEditCubit cubit = edit();

      expect(await cubit.hasAny(photo), isTrue);
      cubit.remove();
      expect(await cubit.hasAny(photo), isFalse);
    });
  });
}

class _Photos extends Fake implements PhotoRepository {
  final List<String> calls = <String>[];
  Uint8List? saved;
  Result<void, Failure> answer = const Success(null);

  @override
  Future<Result<Uint8List?, Failure>> load(PhotoRef photo) async =>
      Success(saved);

  @override
  Future<Result<void, Failure>> save(PhotoRef photo, Uint8List bytes) async {
    calls.add('photo');
    return answer;
  }

  @override
  Future<Result<void, Failure>> remove(PhotoRef photo) async {
    calls.add('remove');
    return answer;
  }

  @override
  Future<Result<void, Failure>> chooseAvatar(
    PhotoRef photo,
    String code,
  ) async {
    calls.add('avatar $code');
    return answer;
  }
}
