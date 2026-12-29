import 'dart:typed_data';

import 'package:app/core/network/api_error_body.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:dio/dio.dart';

// No bytes when the phone already has this version
typedef PrivateFile = ({Uint8List? bytes, String? version});

/// Reads a private file from the API or the short link the API answers with
class PrivateFiles {
  PrivateFiles(this._client, {Dio? storage}) : _storage = storage ?? _plain();

  final DioClient _client;
  // The storage never sees the sign-in token
  final Dio _storage;

  static final RegExp _version = RegExp('[0-9a-f]{32}');

  static Dio _plain() {
    final BaseOptions api = buildApiOptions();
    return Dio(
      BaseOptions(
        connectTimeout: api.connectTimeout,
        receiveTimeout: api.receiveTimeout,
      ),
    );
  }

  Future<PrivateFile> read(String path, {String? known}) async {
    final Response<List<int>> response = await _client.dio.get<List<int>>(
      path,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: false,
        headers: <String, String>{
          if (known != null) 'If-None-Match': '"$known"',
        },
        validateStatus: (int? status) =>
            status != null && status >= 200 && status < 400,
      ),
    );
    if (response.statusCode == 304) return (bytes: null, version: known);
    final String? version = _version.stringMatch(
      response.headers.value('etag') ?? '',
    );
    final String? link = response.headers.value('location');
    final Response<List<int>> file = link == null
        ? response
        : await _storage.get<List<int>>(
            link,
            options: Options(responseType: ResponseType.bytes),
          );
    return (
      bytes: Uint8List.fromList(file.data ?? const <int>[]),
      version: version,
    );
  }
}
