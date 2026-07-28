import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ai_parsing_settings_repository.dart';
import '../data/secure_ai_parsing_settings_repository.dart';
import '../domain/ai_parsing_settings.dart';

final aiParsingSettingsRepositoryProvider =
    Provider<AiParsingSettingsRepository>((ref) {
      return SecureAiParsingSettingsRepository();
    });

final aiParsingSettingsProvider =
    AsyncNotifierProvider<AiParsingSettingsController, AiParsingSettings>(
      AiParsingSettingsController.new,
    );

class AiParsingSettingsController extends AsyncNotifier<AiParsingSettings> {
  AiParsingSettingsRepository get _repository =>
      ref.read(aiParsingSettingsRepositoryProvider);

  @override
  Future<AiParsingSettings> build() {
    return _repository.load();
  }

  Future<void> save(AiParsingSettings settings) async {
    await _repository.save(settings);
    state = AsyncData(settings);
  }

  Future<void> clear() async {
    await _repository.clear();
    state = const AsyncData(AiParsingSettings.disabled());
  }
}
