class OcrTextNormalizer {
  const OcrTextNormalizer();

  String normalize(String rawText) {
    var text = rawText
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u200B', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');

    text = _collapseDecorativeSpacing(text);
    text = _normalizeBrokenEmailAndWebsiteTokens(text);
    text = _normalizeBrokenPhoneTokens(text);
    text = _normalizeSeparators(text);
    text = _trimLineNoise(text);

    return text.trim();
  }

  String _collapseDecorativeSpacing(String text) {
    return text
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  String _normalizeBrokenEmailAndWebsiteTokens(String text) {
    return text
        .replaceAll(RegExp(r'\s*@\s*'), '@')
        .replaceAll(RegExp(r'[ \t]*\.[ \t]*'), '.')
        .replaceAll(RegExp(r'www\s*\.\s*', caseSensitive: false), 'www.')
        .replaceAll(
          RegExp(r'https?\s*:\s*/\s*/\s*', caseSensitive: false),
          'https://',
        )
        .replaceAll(
          RegExp(r'\b([A-Z0-9._%+-]+)\s*\n\s*@', caseSensitive: false),
          r'$1@',
        )
        .replaceAll(
          RegExp(r'@\s*\n\s*([A-Z0-9.-]+\.[A-Z]{2,})', caseSensitive: false),
          r'@$1',
        )
        .replaceAll(
          RegExp(
            r'\b(www\.|https://)([A-Z0-9-]+)\s*\n\s*([A-Z0-9.-]+\.[A-Z]{2,})',
            caseSensitive: false,
          ),
          r'$1$2$3',
        );
  }

  String _normalizeBrokenPhoneTokens(String text) {
    return text.replaceAllMapped(
      RegExp(r'(\+\d{1,3})\s*\n\s*(\d)'),
      (match) => '${match.group(1)} ${match.group(2)}',
    );
  }

  String _normalizeSeparators(String text) {
    return text
        .replaceAll(RegExp(r'\s*[|]\s*'), '\n')
        .replaceAll(RegExp(r'\s*[•·]\s*'), '\n');
  }

  String _trimLineNoise(String text) {
    final lines = text
        .split('\n')
        .map((line) => line.trim().replaceAll(RegExp(r'^[,:;]+|[,:;]+$'), ''))
        .where((line) => line.isNotEmpty)
        .toList();

    return lines.join('\n');
  }
}
