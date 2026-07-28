class LinkedInSuggestion {
  const LinkedInSuggestion({
    required this.displayName,
    required this.headline,
    required this.searchQuery,
    required this.matchScore,
  });

  final String displayName;
  final String headline;
  final String searchQuery;
  final int matchScore;

  Map<String, dynamic> toJson() {
    return {
      'displayName': displayName,
      'headline': headline,
      'searchQuery': searchQuery,
      'matchScore': matchScore,
    };
  }

  factory LinkedInSuggestion.fromJson(Map<String, dynamic> json) {
    return LinkedInSuggestion(
      displayName: json['displayName'] as String? ?? '',
      headline: json['headline'] as String? ?? '',
      searchQuery: json['searchQuery'] as String? ?? '',
      matchScore: json['matchScore'] as int? ?? 0,
    );
  }
}
