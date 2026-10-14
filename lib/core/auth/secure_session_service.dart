import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores non-secret session metadata locally.
/// Firebase Auth itself persists the authenticated session; never store passwords here.
class SecureSessionService {
  SecureSessionService._();

  static final SecureSessionService instance = SecureSessionService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _uidKey = 'chess_battle_uid';
  static const String _usernameKey = 'chess_battle_username';

  Future<void> saveSession({
    required String uid,
    required String username,
  }) async {
    await _storage.write(key: _uidKey, value: uid);
    await _storage.write(
      key: _usernameKey,
      value: username.trim().toLowerCase(),
    );
  }

  Future<String?> readUid() => _storage.read(key: _uidKey);

  Future<String?> readUsername() => _storage.read(key: _usernameKey);

  Future<void> clearSession() async {
    await _storage.delete(key: _uidKey);
    await _storage.delete(key: _usernameKey);
  }
}
