import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/services/backups/backup_encryption_service.dart';

void main() {
  group('BackupEncryptionService', () {
    final service = BackupEncryptionService();

    test('round-trips backup content', () async {
      const plaintext = '{"notes":[{"title":"Private note"}]}';
      final encrypted = await service.encrypt(plaintext, 'a-long-test-password');

      expect(encrypted, isNot(contains('Private note')));
      expect(await service.decrypt(encrypted, 'a-long-test-password'), plaintext);
    });

    test('uses a fresh salt and nonce for each encryption', () async {
      const plaintext = '{"notes":[]}';
      final first = jsonDecode(await service.encrypt(plaintext, 'password'));
      final second = jsonDecode(await service.encrypt(plaintext, 'password'));

      expect(first['salt'], isNot(second['salt']));
      expect(first['nonce'], isNot(second['nonce']));
      expect(first['ciphertext'], isNot(second['ciphertext']));
    });

    test('rejects a wrong password', () async {
      final encrypted = await service.encrypt('private', 'correct-password');

      await expectLater(
        service.decrypt(encrypted, 'incorrect-password'),
        throwsA(isA<BackupDecryptionException>()),
      );
    });

    test('rejects modified ciphertext', () async {
      final envelope = jsonDecode(await service.encrypt('private', 'password'));
      final bytes = base64Decode(envelope['ciphertext'] as String);
      bytes[0] ^= 1;
      envelope['ciphertext'] = base64Encode(bytes);

      await expectLater(
        service.decrypt(jsonEncode(envelope), 'password'),
        throwsA(isA<BackupDecryptionException>()),
      );
    });

    test('rejects unsupported envelope versions', () async {
      final envelope = jsonDecode(await service.encrypt('private', 'password'));
      envelope['version'] = 99;

      expect(
        () => service.decrypt(jsonEncode(envelope), 'password'),
        throwsFormatException,
      );
    });

    test('rejects an empty password', () {
      expect(() => service.encrypt('private', ''), throwsArgumentError);
    });
  });
}
