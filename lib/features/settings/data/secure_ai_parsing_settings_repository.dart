import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/ai_parsing_settings.dart';
import 'ai_parsing_settings_repository.dart';

class AiParsingSettingsStorageException implements Exception {
  const AiParsingSettingsStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class SecureValueStore {
  Future<String?> read({required String key});

  Future<void> write({required String key, required String value});

  Future<void> delete({required String key});
}

class FlutterSecureValueStore implements SecureValueStore {
  FlutterSecureValueStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) {
    return _storage.read(key: key);
  }

  @override
  Future<void> write({required String key, required String value}) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete({required String key}) {
    return _storage.delete(key: key);
  }
}

class SecureAiParsingSettingsRepository implements AiParsingSettingsRepository {
  SecureAiParsingSettingsRepository({SecureValueStore? storage})
    : _storage = storage ?? FlutterSecureValueStore();

  static const _storageKey = 'kardo.ai_parsing_settings.v1';

  final SecureValueStore _storage;

  @override
  Future<AiParsingSettings> load() async {
    try {
      final payload = await _storage.read(key: _storageKey);
      if (payload == null || payload.trim().isEmpty) {
        return const AiParsingSettings.disabled();
      }

      final json = jsonDecode(payload) as Map<String, dynamic>;
      final settings = AiParsingSettings.fromJson(json);
      return settings;
    } catch (_) {
      return const AiParsingSettings.disabled();
    }
  }

  @override
  Future<void> save(AiParsingSettings settings) async {
    final payload = jsonEncode(settings.toJson());

    try {
      await _storage.write(key: _storageKey, value: payload);
    } on PlatformException catch (error) {
      if (_isDuplicateKeychainItemError(error)) {
        try {
          await _storage.delete(key: _storageKey);
          await _storage.write(key: _storageKey, value: payload);
          return;
        } catch (_) {}
      }

      throw const AiParsingSettingsStorageException(
        'Could not save that key right now. Try again in a moment.',
      );
    } catch (_) {
      throw const AiParsingSettingsStorageException(
        'Could not save that key right now. Try again in a moment.',
      );
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _storageKey);
    } catch (_) {
      throw const AiParsingSettingsStorageException(
        'Could not remove that key right now. Try again in a moment.',
      );
    }
  }

  bool _isDuplicateKeychainItemError(PlatformException error) {
    final code = error.code.toLowerCase();
    final details = (error.details ?? '').toString().toLowerCase();
    final message = (error.message ?? '').toLowerCase();

    return code.contains('-25299') ||
        details.contains('-25299') ||
        message.contains('-25299') ||
        message.contains('already exists in the keychain');
  }
}
