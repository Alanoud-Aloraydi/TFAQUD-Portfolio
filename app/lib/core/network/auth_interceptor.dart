import 'dart:async';

import 'package:app/core/network/api_error_body.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor(this._tokens);

  final TokenStorage _tokens;
  final StreamController<void> _sessionEnded =
      StreamController<void>.broadcast();
  Dio? _plainDio;

  Stream<void> get sessionEnded => _sessionEnded.stream;

  Dio get _plain => _plainDio ??= Dio(buildApiOptions());

  void _notifySessionEnded() {
    if (!_sessionEnded.isClosed) _sessionEnded.add(null);
  }

  @visibleForTesting
  set plainDio(Dio dio) => _plainDio = dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.extra[authRevisionKey] = _tokens.revision;
    try {
      if (!ApiEndpoints.withoutAccessToken.contains(options.path)) {
        final token = await _tokens.readAccessToken();
        if (!_sameSession(options)) {
          handler.reject(_cancelled(options));
          return;
        }
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      }
      handler.next(options);
    } on TokenStorageException catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      await _recover(err, handler);
    } on TokenStorageException catch (error) {
      handler.reject(
        DioException(requestOptions: err.requestOptions, error: error),
      );
    }
  }

  Future<String?> _renewedAccessToken(RequestOptions failed) async {
    final String? current = await _tokens.readAccessToken();
    if (!_sameSession(failed)) throw _cancelled(failed);
    // An earlier request in the queue may already have renewed the token
    if (current != null &&
        current.isNotEmpty &&
        failed.headers['Authorization'] != 'Bearer $current') {
      return current;
    }

    final String? refresh = await _tokens.readRefreshToken();
    if (!_sameSession(failed)) throw _cancelled(failed);
    if (refresh == null || refresh.isEmpty) return null;

    try {
      final Response<dynamic> response = await _plain.post<dynamic>(
        AuthEndpoints.refreshToken,
        data: <String, String>{'refresh_token': refresh},
      );
      final Object? body = response.data;
      final Object? token = body is Map ? body['access_token'] : null;
      final Object? following = body is Map ? body['refresh_token'] : null;
      if (token is! String || token.isEmpty) {
        throw DioException(
          requestOptions: failed,
          response: response,
          error: const FormatException('Missing refreshed access token.'),
        );
      }
      await _tokens.renewTokens(
        token,
        refreshToken: following is String ? following : null,
        expectedRevision: failed.extra[authRevisionKey] as int,
      );
      if (!_sameSession(failed)) throw _cancelled(failed);
      return token;
    } on DioException catch (error) {
      // The API rejected the refresh token so the session is over
      if (error.response?.statusCode == 401) return null;
      rethrow;
    }
  }

  Future<void> _retry(
    RequestOptions request,
    String token,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_sameSession(request)) {
      handler.reject(_cancelled(request));
      return;
    }
    final RequestOptions retry = request.copyWith(
      headers: <String, dynamic>{
        ...request.headers,
        'Authorization': 'Bearer $token',
      },
      extra: <String, dynamic>{...request.extra, authRetriedKey: true},
    );
    try {
      final response = await _plain.fetch<dynamic>(retry);
      if (!_sameSession(request)) {
        handler.reject(_cancelled(request));
        return;
      }
      handler.resolve(response);
    } on DioException catch (error) {
      if (!_sameSession(request)) {
        handler.reject(_cancelled(request));
        return;
      }
      if (error.response?.statusCode == 401 &&
          authSessionEndingCodes.contains(apiErrorCode(error.response?.data))) {
        await _endSession(request);
      }
      handler.reject(error);
    }
  }

  Future<void> _recover(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final RequestOptions request = err.requestOptions;
    final bool candidate =
        err.response?.statusCode == 401 &&
        !ApiEndpoints.withoutAccessToken.contains(request.path) &&
        request.extra[authRetriedKey] != true;
    if (!candidate) {
      handler.next(err);
      return;
    }
    if (!_sameSession(request)) {
      handler.next(_cancelled(request));
      return;
    }

    final String? code = apiErrorCode(err.response?.data);
    if (code == ApiErrorCodes.accessTokenExpired) {
      final String? token;
      try {
        token = await _renewedAccessToken(request);
      } on DioException catch (error) {
        handler.next(error);
        return;
      }
      if (!_sameSession(request)) {
        handler.next(_cancelled(request));
        return;
      }
      if (token == null) {
        await _endSession(request);
        handler.next(err);
        return;
      }
      await _retry(request, token, handler);
      return;
    }

    if (authSessionEndingCodes.contains(code)) {
      await _endSession(request);
    }
    handler.next(err);
  }

  bool _sameSession(RequestOptions request) =>
      request.extra[authRevisionKey] == _tokens.revision;

  DioException _cancelled(RequestOptions request) =>
      DioException(requestOptions: request, type: DioExceptionType.cancel);

  Future<void> _endSession(RequestOptions request) async {
    if (!_sameSession(request)) return;
    final revision = _tokens.revision;
    await _tokens.clear(expectedRevision: revision);
    if (_tokens.revision == revision + 1) _notifySessionEnded();
  }
}

abstract final class AuthEndpoints {
  static const String refreshToken = '/auth/refresh';
  static const String signOut = '/auth/sign-out';
  static const String session = '/auth/session';
  static const String requestCode = '/auth/request-code';
  static const String verifyCode = '/auth/verify-code';
  static const String identity = '/auth/identity';
  static const String confirmEmail = '/auth/confirm-email';
}

const String authRetriedKey = 'auth_retried';
const String authRevisionKey = 'auth_session_revision';

const Set<String> authSessionEndingCodes = <String>{
  ApiErrorCodes.missingToken,
  ApiErrorCodes.invalidToken,
  ApiErrorCodes.sessionRevoked,
  ApiErrorCodes.invalidRefreshToken,
};
