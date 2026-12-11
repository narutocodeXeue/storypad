import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Versioned, password-based encryption envelope for cloud backup payloads.
///
/// The password and derived key are never included in [encrypt] output.
class BackupEncryptionService {
  BackupEncryptionService({
    AesGcm? algorithm,
    Pbkdf2? keyDerivation,
  }) : _algorithm = algorithm ?? AesGcm.with256bits(),
       _keyDerivation =
           keyDerivation ??
           Pbkdf2(
             macAlgorithm: Hmac.sha256(),
             iterations: 600000,
             bits: 256,
           );

  static const String format = 'storypad-encrypted-backup';
  static const int formatVersion = 1;
  static const int _saltLength = 16;
  static const int _nonceLength = 12;
  static const int _macLength = 16;

  final AesGcm _algorithm;
  final Pbkdf2 _keyDerivation;

  /// Encrypts UTF-8 backup JSON into a self-describing JSON envelope.
  Future<String> encrypt(String plaintext, String password) async {
    _validatePassword(password);

    final salt = Cryptography.instance.newRandomBytes(_saltLength);
    final nonce = _algorithm.newNonce();
    final key = await _keyDerivation.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );

    final box = await _algorithm.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
    );

    return jsonEncode({
      'format': format,
      'version': formatVersion,
      'kdf': 'pbkdf2-hmac-sha256',
      'iterations': 600000,
      'salt': base64Encode(salt),
      'cipher': 'aes-256-gcm',
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  /// Decrypts a supported envelope. Authentication is verified before UTF-8
  /// decoding, JSON parsing, or any database import can happen.
  Future<String> decrypt(String envelope, String password) async {
    _validatePassword(password);

    final Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(envelope);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid encrypted backup envelope.');
      }
      data = decoded;
    } on FormatException {
      rethrow;
    }

    if (data['format'] != format || data['version'] != formatVersion) {
      throw const FormatException('Unsupported encrypted backup format.');
    }
    if (data['kdf'] != 'pbkdf2-hmac-sha256' ||
        data['iterations'] != 600000 ||
        data['cipher'] != 'aes-256-gcm') {
      throw const FormatException('Unsupported encryption parameters.');
    }

    try {
      final salt = base64Decode(data['salt'] as String);
      final nonce = base64Decode(data['nonce'] as String);
      final ciphertext = base64Decode(data['ciphertext'] as String);
      final mac = base64Decode(data['mac'] as String);
      if (salt.length != _saltLength ||
          nonce.length != _nonceLength ||
          mac.length != _macLength) {
        throw const FormatException('Invalid encrypted backup envelope.');
      }

      final key = await _keyDerivation.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );
      final clearBytes = await _algorithm.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
      );
      return utf8.decode(clearBytes);
    } on SecretBoxAuthenticationError {
      throw const BackupDecryptionException();
    } on FormatException {
      rethrow;
    } catch (_) {
      // Avoid exposing whether a password, ciphertext, or authentication tag
      // was the source of a decryption failure.
      throw const BackupDecryptionException();
    }
  }

  void _validatePassword(String password) {
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'Password cannot be empty.');
    }
  }
}

/// Deliberately generic: a wrong password and modified ciphertext look alike.
class BackupDecryptionException implements Exception {
  const BackupDecryptionException();

  @override
  String toString() => 'Unable to decrypt backup. Check the password and file.';
}
