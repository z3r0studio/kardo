import '../domain/ai_parsing_settings.dart';

abstract class AiParsingSettingsRepository {
  Future<AiParsingSettings> load();

  Future<void> save(AiParsingSettings settings);

  Future<void> clear();
}
