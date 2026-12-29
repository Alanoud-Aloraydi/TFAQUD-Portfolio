import 'package:app/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiEndpoints {
  ApiEndpoints._();

  static const String prefix = '/api/v1';

  static String get baseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    final host = (override.isNotEmpty ? override : dotenv.env['API_BASE_URL'])
        ?.trim();
    if (host == null || host.isEmpty) {
      throw StateError('API_BASE_URL is not set in .env');
    }
    final String trimmed = host.endsWith('/')
        ? host.substring(0, host.length - 1)
        : host;
    return '$trimmed$prefix';
  }

  static const String health = '/health';
  static const String home = '/home';

  static const Set<String> withoutAccessToken = <String>{
    health,
    AuthEndpoints.refreshToken,
    AuthEndpoints.requestCode,
    AuthEndpoints.verifyCode,
    AuthEndpoints.identity,
  };
}

String? apiErrorCode(Object? body) {
  if (body is Map) {
    final Object? error = body['error'];
    if (error is Map) {
      final Object? code = error['code'];
      if (code is String) return code;
    }
  }
  return null;
}

String? apiErrorCodeOf(Object error) =>
    error is DioException ? apiErrorCode(error.response?.data) : null;

int? apiRetryAfterOf(Object error) {
  if (error is! DioException) return null;
  final Object? body = error.response?.data;
  if (body is Map) {
    final Object? inner = body['error'];
    if (inner is Map) {
      final Object? seconds = inner['retry_after_seconds'];
      if (seconds is int && seconds > 0) return seconds;
    }
  }
  return null;
}

BaseOptions buildApiOptions() {
  return BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: const <String, dynamic>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  );
}
