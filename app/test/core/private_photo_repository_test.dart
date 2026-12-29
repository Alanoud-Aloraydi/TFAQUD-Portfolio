import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/media/photo_disk.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/private_photo_repository.dart';
import 'package:app/core/network/auth_interceptor.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/private_files.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

const String _first = '11111111111111111111111111111111';
const String _second = '22222222222222222222222222222222';
const String _link = 'https://bucket.test/file?signed';
const PhotoRef _photo = PatientPhoto('c-1');

typedef _Answer = ResponseBody Function(RequestOptions request);

class _Server implements HttpClientAdapter {
  final List<RequestOptions> asked = <RequestOptions>[];
  late _Answer answer;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    asked.add(options);
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens extends Fake implements TokenStorage {
  @override
  int revision = 0;

  @override
  Future<String?> readAccessToken() async => 'access';
}

ResponseBody _reply(
  int status, {
  String body = '',
  String? version,
  String? link,
}) => ResponseBody.fromBytes(
  utf8.encode(body),
  status,
  headers: <String, List<String>>{
    if (version != null) 'etag': <String>['W/"$version"'],
    if (link != null) 'location': <String>[link],
  },
);

void main() {
  late Directory cache;
  late _Server api;
  late _Server storage;
  late _Tokens tokens;
  late PhotoDisk disk;

  setUpAll(
    () => dotenv.loadFromString(envString: 'API_BASE_URL=https://api.test'),
  );

  setUp(() {
    cache = Directory.systemTemp.createTempSync('tfaqud_photos');
    addTearDown(() => cache.deleteSync(recursive: true));
    api = _Server();
    storage = _Server();
    tokens = _Tokens();
    disk = PhotoDisk(cache: () async => cache);
  });

  // As the app opened again
  PrivatePhotoRepository open() {
    final DioClient client = DioClient(AuthInterceptor(tokens));
    client.dio.httpClientAdapter = api;
    return PrivatePhotoRepository(
      client,
      PrivateFiles(client, storage: Dio()..httpClientAdapter = storage),
      disk,
      tokens,
    );
  }

  Future<String?> show(PrivatePhotoRepository photos) async {
    final Result<Uint8List?, Failure> result = await photos.load(_photo);
    final Uint8List? bytes = result.tryGetSuccess();
    return bytes == null ? null : utf8.decode(bytes);
  }

  test('a photo in the storage is read from its link without the sign-in '
      'token', () async {
    api.answer = (_) => _reply(302, version: _first, link: _link);
    storage.answer = (_) => _reply(200, body: 'photo');

    expect(await show(open()), 'photo');
    expect(storage.asked.single.uri.toString(), _link);
    expect(storage.asked.single.headers, isNot(contains('Authorization')));
  });

  test('a photo the phone has is not read again', () async {
    api.answer = (_) => _reply(200, body: 'photo', version: _first);
    await show(open());
    api.answer = (_) => _reply(304);

    expect(await show(open()), 'photo');
    expect(api.asked.last.headers['If-None-Match'], '"$_first"');
  });

  test('a new photo takes the place of the kept one', () async {
    api.answer = (_) => _reply(200, body: 'old', version: _first);
    await show(open());
    api.answer = (_) => _reply(200, body: 'new', version: _second);
    await show(open());

    expect((await disk.read('/circles/c-1/patient/photo'))?.version, _second);
  });

  test('offline shows the kept photo and asks again later', () async {
    api.answer = (_) => _reply(200, body: 'photo', version: _first);
    await show(open());
    final PrivatePhotoRepository photos = open();
    api.answer = (RequestOptions request) =>
        throw DioException.connectionError(requestOptions: request, reason: '');

    expect(await show(photos), 'photo');
    api.answer = (_) => _reply(200, body: 'new', version: _second);
    expect(await show(photos), 'new');
  });

  test('offline with nothing kept says so', () async {
    api.answer = (RequestOptions request) =>
        throw DioException.connectionError(requestOptions: request, reason: '');

    final Result<Uint8List?, Failure> result = await open().load(_photo);

    expect(result.tryGetError(), isA<NetworkFailure>());
  });

  test('a photo that was removed leaves the phone', () async {
    api.answer = (_) => _reply(200, body: 'photo', version: _first);
    await show(open());
    api.answer = (_) => _reply(404);

    expect(await show(open()), isNull);
    expect(await disk.read('/circles/c-1/patient/photo'), isNull);
  });

  test('sign-out leaves no photo on the phone', () async {
    api.answer = (_) => _reply(200, body: 'photo', version: _first);
    final PrivatePhotoRepository photos = open();
    await show(photos);

    await photos.forget();

    expect(cache.listSync(recursive: true), isEmpty);
  });

  test('a photo that arrives after the sign-out is not kept', () async {
    api.answer = (_) {
      tokens.revision++;
      return _reply(200, body: 'photo', version: _first);
    };

    await show(open());

    expect(cache.listSync(recursive: true), isEmpty);
  });

  test('a phone without a cache folder still shows the photo', () async {
    disk = PhotoDisk(cache: () async => throw const FileSystemException());
    api.answer = (_) => _reply(200, body: 'photo', version: _first);

    expect(await show(open()), 'photo');
  });
}
