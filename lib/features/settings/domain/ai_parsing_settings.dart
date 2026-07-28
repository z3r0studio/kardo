enum AiParsingProvider { openai, gemini, claude }

extension AiParsingProviderX on AiParsingProvider {
  String get label {
    switch (this) {
      case AiParsingProvider.openai:
        return 'OpenAI';
      case AiParsingProvider.gemini:
        return 'Gemini';
      case AiParsingProvider.claude:
        return 'Claude';
    }
  }

  String get defaultModel {
    switch (this) {
      case AiParsingProvider.openai:
        return 'gpt-4o-mini';
      case AiParsingProvider.gemini:
        return 'gemini-2.5-flash';
      case AiParsingProvider.claude:
        return 'claude-3-haiku-20240307';
    }
  }

  String get subtitle {
    switch (this) {
      case AiParsingProvider.openai:
        return 'Best with a standard OpenAI API key.';
      case AiParsingProvider.gemini:
        return 'Best with a standard Gemini API key.';
      case AiParsingProvider.claude:
        return 'Best with a standard Anthropic API key.';
    }
  }
}

class AiParsingSettings {
  const AiParsingSettings({
    required this.enabled,
    required this.provider,
    required this.apiKey,
    required this.model,
  });

  const AiParsingSettings.disabled()
    : enabled = false,
      provider = AiParsingProvider.openai,
      apiKey = '',
      model = '';

  final bool enabled;
  final AiParsingProvider provider;
  final String apiKey;
  final String model;

  bool get hasApiKey => apiKey.trim().isNotEmpty;
  bool get isReady => enabled && hasApiKey;
  String get resolvedModel =>
      model.trim().isEmpty ? provider.defaultModel : model.trim();

  String get maskedApiKey {
    final trimmed = apiKey.trim();
    if (trimmed.length <= 8) {
      return trimmed.isEmpty ? 'Not added yet' : 'Saved';
    }

    return '${trimmed.substring(0, 4)}...${trimmed.substring(trimmed.length - 4)}';
  }

  AiParsingSettings copyWith({
    bool? enabled,
    AiParsingProvider? provider,
    String? apiKey,
    String? model,
  }) {
    return AiParsingSettings(
      enabled: enabled ?? this.enabled,
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'provider': provider.name,
      'apiKey': apiKey,
      'model': model,
    };
  }

  factory AiParsingSettings.fromJson(Map<String, dynamic> json) {
    final providerName = json['provider'] as String?;
    final provider = AiParsingProvider.values.firstWhere(
      (value) => value.name == providerName,
      orElse: () => AiParsingProvider.openai,
    );

    return AiParsingSettings(
      enabled: json['enabled'] as bool? ?? false,
      provider: provider,
      apiKey: json['apiKey'] as String? ?? '',
      model: json['model'] as String? ?? '',
    );
  }
}
