import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const _tokenKey = 'token';
  static const _emailKey = 'email';
  static const _roleKey = 'role';
  static const _nameKey = 'name';
  static const _phoneKey = 'phone';

  final _storage = const FlutterSecureStorage();

  Future<void> save({
    required String token,
    required String email,
    required String role,
    String? name,
    String? phone,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _roleKey, value: role);
    if (name != null) await _storage.write(key: _nameKey, value: name);
    if (phone != null) await _storage.write(key: _phoneKey, value: phone);
  }

  Future<Map<String, String?>> read() async {
    final token = await _storage.read(key: _tokenKey);
    final email = await _storage.read(key: _emailKey);
    final role = await _storage.read(key: _roleKey);
    final name = await _storage.read(key: _nameKey);
    final phone = await _storage.read(key: _phoneKey);
    return {'token': token, 'email': email, 'role': role, 'name': name, 'phone': phone};
  }

  Future<void> clear() async {
    await _storage.deleteAll();
  }
}
