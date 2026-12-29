import 'dart:convert';

import 'package:app/core/storage/local_keys_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorage {
  int get revision;
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });

  // No refresh token keeps the one there
  Future<void> renewTokens(
    String accessToken, {
    String? refreshToken,
    int? expectedRevision,
  });

  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<void> clear({int? expectedRevision});
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage(FlutterSecureStorage storage, LocalKeysService keys)
    : _vault = TokenVault(storage, keys);

  final TokenVault _vault;
  Future<void> _writes = Future.value();
  int _revision = 0;

  @override
  int get revision => _revision;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    _revision++;
    return _write(() => _vault.persist(accessToken, refreshToken));
  }

  @override
  Future<void> renewTokens(
    String accessToken, {
    String? refreshToken,
    int? expectedRevision,
  }) => _write(() async {
    if (expectedRevision != null && expectedRevision != revision) return;
    final String? refresh = refreshToken ?? (await _vault.readPair()).refresh;
    await _vault.persist(accessToken, refresh);
  });

  @override
  Future<String?> readAccessToken() async => (await _read()).access;

  @override
  Future<String?> readRefreshToken() async => (await _read()).refresh;

  @override
  Future<void> clear({int? expectedRevision}) {
    if (expectedRevision != null && expectedRevision != revision) {
      return Future.value();
    }
    _revision++;
    return _write(() async {
      // A signed-out record prevents fallback to partially deleted legacy keys
      await _vault.persist(null, null);
      await _vault.deleteLegacy();
    });
  }

  Future<({String? access, String? refresh})> _read() async {
    try {
      await _writes;
      return await _vault.readPair();
    } on Exception {
      throw const TokenStorageException();
    }
  }

  Future<void> _write(Future<void> Function() action) {
    final next = _writes.then((_) async {
      try {
        await action();
      } on Exception {
        throw const TokenStorageException();
      }
    });
    // A failed operation reaches its caller without blocking later writes
    _writes = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }
}

class TokenVault {
  const TokenVault(this._storage, this._keys);

  final FlutterSecureStorage _storage;
  final LocalKeysService _keys;

  Future<void> persist(String? access, String? refresh) => _storage.write(
    key: _keys.sessionTokens,
    value: jsonEncode({'access_token': access, 'refresh_token': refresh}),
  );

  Future<void> deleteLegacy() => Future.wait([
    _storage.delete(key: _keys.accessToken),
    _storage.delete(key: _keys.refreshToken),
  ]);

  Future<({String? access, String? refresh})> readPair() async {
    final stored = await _storage.read(key: _keys.sessionTokens);
    if (stored != null) {
      if (jsonDecode(stored) case {
        'access_token': String? access,
        'refresh_token': String? refresh,
      }) {
        return (access: access, refresh: refresh);
      }
      throw const FormatException('Invalid stored session.');
    }
    final access = await _storage.read(key: _keys.accessToken);
    final refresh = await _storage.read(key: _keys.refreshToken);
    if (access == null || refresh == null) return (access: null, refresh: null);
    return (access: access, refresh: refresh);
  }
}

class TokenStorageException implements Exception {
  const TokenStorageException();
}
