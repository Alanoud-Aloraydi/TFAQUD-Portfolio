import 'dart:math';

import 'package:app/core/network/account_endpoints.dart';
import 'package:app/core/network/auth_interceptor.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/features/auth/data/models/account_status_response.dart';
import 'package:app/features/auth/data/models/verify_code_response.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthRemoteDataSource implements BaseAuthRemoteDataSource {
  AuthRemoteDataSource(this._client, FlutterSecureStorage storage)
    : _deviceId = DeviceId(storage);

  final DioClient _client;
  final DeviceId _deviceId;

  @override
  Future<CodeRequest> requestCode(
    String login, {
    String? verificationId,
  }) async {
    final response = await _client.post(
      AuthEndpoints.requestCode,
      data: <String, dynamic>{
        'login': login,
        'verification_id': ?verificationId,
      },
      options: Options(
        headers: <String, String>{'X-Device-Id': await _deviceId.read()},
      ),
    );
    final Object? body = response.data;
    final Object? id = body is Map ? body['verification_id'] : null;
    if (id is! String || id.isEmpty) {
      throw const FormatException('request-code answered without an id.');
    }
    final Object? wait = body is Map ? body['resend_after_seconds'] : null;
    return CodeRequest(
      verificationId: id,
      resendAfterSeconds: wait is int && wait > 0 ? wait : 0,
    );
  }

  @override
  Future<VerifyCodeResponse> verifyCode({
    required String verificationId,
    required String code,
  }) async {
    final response = await _client.post(
      AuthEndpoints.verifyCode,
      data: <String, String>{'verification_id': verificationId, 'code': code},
    );
    return VerifyCodeResponse.fromJson(response.data);
  }

  @override
  Future<VerifyCodeResponse> signInWith(IdentityProof proof) async {
    final response = await _client.post(
      AuthEndpoints.identity,
      data: <String, String>{
        'provider': proof.provider.name,
        'id_token': proof.idToken,
        'authorization_code': ?proof.authorizationCode,
      },
    );
    return VerifyCodeResponse.fromJson(response.data);
  }

  @override
  Future<AccountStatusResponse> confirmEmail({
    required String verificationId,
    required String code,
  }) async {
    final response = await _client.post(
      AuthEndpoints.confirmEmail,
      data: <String, String>{'verification_id': verificationId, 'code': code},
    );
    return _account(response.data);
  }

  @override
  Future<AccountStatusResponse> agreeToPolicy(String version) async {
    final response = await _client.post(
      AccountEndpoints.policy,
      data: <String, String>{'version': version},
    );
    return _account(response.data);
  }

  @override
  Future<void> signOut() async {
    await _client.post(AuthEndpoints.signOut);
  }

  @override
  Future<AccountStatusResponse> checkSession() async {
    final response = await _client.get(AuthEndpoints.session);
    return _account(response.data);
  }

  static AccountStatusResponse _account(Object? body) =>
      AccountStatusResponse.fromJson(body is Map ? body['account'] : null);
}

abstract class BaseAuthRemoteDataSource {
  Future<CodeRequest> requestCode(String login, {String? verificationId});

  Future<VerifyCodeResponse> verifyCode({
    required String verificationId,
    required String code,
  });

  Future<VerifyCodeResponse> signInWith(IdentityProof proof);

  Future<AccountStatusResponse> confirmEmail({
    required String verificationId,
    required String code,
  });

  Future<AccountStatusResponse> agreeToPolicy(String version);

  Future<void> signOut();

  Future<AccountStatusResponse> checkSession();
}

class DeviceId {
  DeviceId(this._storage);

  final FlutterSecureStorage _storage;

  static const String _key = 'device_id';

  String? _id;

  Future<String> read() async {
    final String? known = _id;
    if (known != null) return known;
    try {
      final String? stored = await _storage.read(key: _key);
      if (stored != null && stored.isNotEmpty) return _id = stored;
    } on Exception {
      return _id = _make();
    }
    final String made = _make();
    try {
      await _storage.write(key: _key, value: made);
    } on Exception {
      // Without the storage the id lives until the app closes
    }
    return _id = made;
  }

  static String _make() {
    final Random random = Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
