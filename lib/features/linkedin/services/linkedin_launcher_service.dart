import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/models/linkedin_suggestion.dart';

class LinkedInLaunchException implements Exception {
  const LinkedInLaunchException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class LinkedInLauncherService {
  Uri buildSearchUri(LinkedInSuggestion suggestion);
  Uri buildProfileUri(String profileUrl);
  Future<void> openSuggestion(LinkedInSuggestion suggestion);
  Future<void> openProfileUrl(String profileUrl);
}

final linkedInLauncherServiceProvider = Provider<LinkedInLauncherService>((
  ref,
) {
  return const UrlLauncherLinkedInLauncherService();
});

class UrlLauncherLinkedInLauncherService implements LinkedInLauncherService {
  const UrlLauncherLinkedInLauncherService();

  @override
  Uri buildSearchUri(LinkedInSuggestion suggestion) {
    return Uri.https('www.linkedin.com', '/search/results/all/', {
      'keywords': suggestion.searchQuery.trim(),
    });
  }

  @override
  Uri buildProfileUri(String profileUrl) {
    final trimmed = profileUrl.trim();
    final normalized = trimmed.startsWith(RegExp(r'https?:\/\/', caseSensitive: false))
        ? trimmed
        : 'https://$trimmed';
    return Uri.parse(normalized);
  }

  @override
  Future<void> openSuggestion(LinkedInSuggestion suggestion) async {
    final uri = buildSearchUri(suggestion);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      throw const LinkedInLaunchException(
        'Nothing on this device could open LinkedIn right now.',
      );
    }
  }

  @override
  Future<void> openProfileUrl(String profileUrl) async {
    final uri = buildProfileUri(profileUrl);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      throw const LinkedInLaunchException(
        'Nothing on this device could open LinkedIn right now.',
      );
    }
  }
}
