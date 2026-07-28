import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/features/settings/data/secure_ai_parsing_settings_repository.dart';
import 'package:kardo_contact_scanner/features/settings/domain/ai_parsing_settings.dart';

class _FakeSecureValueStore implements SecureValueStore {
  String? storedValue;
  int deleteCount = 0;
  final List<Object?> _writeResults;

  _FakeSecureValueStore({List<Object?> writeResults = const []})
    : _writeResults = List<Object?>.from(writeResults);

  @override
  Future<void> delete({required String key}) async {
    deleteCount += 1;
    storedValue = null;
  }

  @override
  Future<String?> read({required String key}) async {
    return storedValue;
  }

  @override
  Future<void> write({required String key, required String value}) async {
    if (_writeResults.isNotEmpty) {
      final result = _writeResults.removeAt(0);
      if (result != null) {
        throw result;
      }
    }

    storedValue = value;
  }
}

void main() {
  group('SecureAiParsingSettingsRepository', () {
    test('returns disabled settings when nothing is stored', () async {
      final repository = SecureAiParsingSettingsRepository(
        storage: _FakeSecureValueStore(),
      );

      final settings = await repository.load();

      expect(settings, const AiParsingSettings.disabled());
    });

    test('retries save after duplicate keychain item failure', () async {
      final storage = _FakeSecureValueStore(
        writeResults: [
          PlatformException(
            code: '-25299',
            message: 'The specified item already exists in the keychain.',
            details: -25299,
          ),
          null,
        ],
      );
      final repository = SecureAiParsingSettingsRepository(storage: storage);

      await repository.save(
        const AiParsingSettings(
          enabled: false,
          provider: AiParsingProvider.gemini,
          apiKey: 'test-key',
          model: 'gemini-2.5-flash',
        ),
      );

      expect(storage.deleteCount, 1);
      expect(storage.storedValue, isNotNull);
      expect(storage.storedValue, contains('test-key'));
    });

    test('throws friendly error when secure save still fails', () async {
      final repository = SecureAiParsingSettingsRepository(
        storage: _FakeSecureValueStore(
          writeResults: [
            PlatformException(code: 'save_failed', message: 'boom'),
          ],
        ),
      );

      expect(
        () => repository.save(
          const AiParsingSettings(
            enabled: false,
            provider: AiParsingProvider.openai,
            apiKey: 'test-key',
            model: 'gpt-4o-mini',
          ),
        ),
        throwsA(
          isA<AiParsingSettingsStorageException>().having(
            (error) => error.message,
            'message',
            'Could not save that key right now. Try again in a moment.',
          ),
        ),
      );
    });
  });
}
