import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Handles local AES-256 encryption, salted PIN hashing, and optional biometrics.
class SecurityService {
  static const _storageKeyName = 'easy_pocket_master_key_v1';
  static const _pinHashKey = 'easy_pocket_pin_hash_v1';
  static const _pinSaltKey = 'easy_pocket_pin_salt_v1';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<String> _getOrCreateMasterKeyBase64() async {
    final existing = await _storage.read(key: _storageKeyName);
    if (existing != null && existing.length >= 44) return existing;
    final bytes = _randomBytes(32);
    final b64 = base64Encode(bytes);
    await _storage.write(key: _storageKeyName, value: b64);
    return b64;
  }

  Future<String> encryptLocalJson(String plainJson) async {
    final keyB64 = await _getOrCreateMasterKeyBase64();
    final key = enc.Key.fromBase64(keyB64);
    final ivBytes = _randomBytes(16);
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plainJson, iv: iv);
    return jsonEncode({
      'v': 1,
      'iv': base64Encode(ivBytes),
      'data': encrypted.base64,
    });
  }

  Future<String> decryptLocalJson(String envelope) async {
    final map = jsonDecode(envelope) as Map<String, dynamic>;
    final keyB64 = await _getOrCreateMasterKeyBase64();
    final key = enc.Key.fromBase64(keyB64);
    final iv = enc.IV(base64Decode(map['iv'] as String));
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    return encrypter.decrypt64(map['data'] as String, iv: iv);
  }

  /// Encrypt portable backup payload with a user-chosen passphrase (AES-256 + HMAC-SHA256).
  static String encryptWithPassphrase(String plainJson, String passphrase) {
    final salt = _randomBytes(16);
    final keyBytes = _deriveKey(passphrase, salt, rounds: 12000);
    final ivBytes = _randomBytes(16);
    final key = enc.Key(keyBytes);
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final cipher = encrypter.encrypt(plainJson, iv: iv).base64;
    final macKey = sha256.convert([...keyBytes, 1]).bytes;
    final mac = Hmac(sha256, macKey)
        .convert(utf8.encode('${base64Encode(salt)}:${base64Encode(ivBytes)}:$cipher'))
        .toString();
    return jsonEncode({
      'format': 'easy_pocket_backup',
      'v': 1,
      'alg': 'AES-256-CBC+HMAC-SHA256',
      'salt': base64Encode(salt),
      'iv': base64Encode(ivBytes),
      'cipher': cipher,
      'mac': mac,
    });
  }

  static String decryptWithPassphrase(String rawEnvelope, String passphrase) {
    final map = jsonDecode(rawEnvelope) as Map<String, dynamic>;
    if (map['format'] != 'easy_pocket_backup') {
      throw const FormatException('El archivo no es un respaldo de Easy Pocket.');
    }
    final salt = base64Decode(map['salt'] as String);
    final ivBytes = base64Decode(map['iv'] as String);
    final cipher = map['cipher'] as String;
    final storedMac = map['mac'] as String;
    final keyBytes = _deriveKey(passphrase, salt, rounds: 12000);
    final macKey = sha256.convert([...keyBytes, 1]).bytes;
    final expectedMac = Hmac(sha256, macKey)
        .convert(utf8.encode('${map['salt']}:${map['iv']}:$cipher'))
        .toString();
    if (expectedMac != storedMac) {
      throw const FormatException('Clave incorrecta o respaldo alterado.');
    }
    final encrypter =
        enc.Encrypter(enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc));
    return encrypter.decrypt64(cipher, iv: enc.IV(ivBytes));
  }

  Future<bool> hasPin() async {
    final h = await _storage.read(key: _pinHashKey);
    return h != null && h.isNotEmpty;
  }

  Future<void> savePin(String pin) async {
    final salt = base64Encode(_randomBytes(16));
    final hash = _hashPin(pin, salt);
    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.write(key: _pinHashKey, value: hash);
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _pinHashKey);
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(key: _pinSaltKey);
    final stored = await _storage.read(key: _pinHashKey);
    if (salt == null || stored == null) return false;
    return _hashPin(pin, salt) == stored;
  }

  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Desbloquea Easy Pocket para ver tus finanzas',
      );
    } catch (_) {
      return false;
    }
  }

  static String _hashPin(String pin, String salt) {
    final bytes = _deriveKey(pin, utf8.encode(salt), rounds: 5000);
    return base64Encode(bytes);
  }

  static Uint8List _deriveKey(
    String secret,
    List<int> salt, {
    required int rounds,
  }) {
    var digest = sha256.convert([...utf8.encode(secret), ...salt]).bytes;
    for (var i = 0; i < rounds; i++) {
      digest = sha256.convert([...digest, ...salt, i & 0xFF]).bytes;
    }
    return Uint8List.fromList(digest);
  }

  static Uint8List _randomBytes(int length) {
    final rnd = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => rnd.nextInt(256)),
    );
  }
}
