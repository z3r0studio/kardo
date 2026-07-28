import '../../../core/models/business_card_scan.dart';
import '../../../core/models/contact_record.dart';
import '../../../core/models/linkedin_suggestion.dart';

class ScanMergeService {
  const ScanMergeService();

  BusinessCardScan merge({
    required BusinessCardScan primary,
    required BusinessCardScan duplicate,
  }) {
    final mergedContact = ContactRecord(
      fullName: _pickBetter(
        primary.contact.fullName,
        duplicate.contact.fullName,
      ),
      company: _pickBetter(primary.contact.company, duplicate.contact.company),
      jobTitle: _pickBetter(
        primary.contact.jobTitle,
        duplicate.contact.jobTitle,
      ),
      primaryEmail: _pickBetter(
        primary.contact.primaryEmail,
        duplicate.contact.primaryEmail,
      ),
      primaryPhone: _pickBetter(
        primary.contact.primaryPhone,
        duplicate.contact.primaryPhone,
      ),
      website: _pickBetter(primary.contact.website, duplicate.contact.website),
      address: _pickBetter(primary.contact.address, duplicate.contact.address),
      linkedInUrl: _pickBetter(
        primary.contact.linkedInUrl,
        duplicate.contact.linkedInUrl,
      ),
    );

    return primary.copyWith(
      contact: mergedContact,
      createdAt: primary.createdAt.isBefore(duplicate.createdAt)
          ? primary.createdAt
          : duplicate.createdAt,
      updatedAt: DateTime.now(),
      ocrConfidence: primary.ocrConfidence >= duplicate.ocrConfidence
          ? primary.ocrConfidence
          : duplicate.ocrConfidence,
      phoneSyncState: _preferSync(
        primary.phoneSyncState,
        duplicate.phoneSyncState,
      ),
      googleSyncState: _preferSync(
        primary.googleSyncState,
        duplicate.googleSyncState,
      ),
      linkedinSuggestions: _mergeSuggestions(
        primary.linkedinSuggestions,
        duplicate.linkedinSuggestions,
      ),
      phoneContactId: primary.phoneContactId ?? duplicate.phoneContactId,
      googleContactResourceName:
          primary.googleContactResourceName ??
          duplicate.googleContactResourceName,
      googleContactEtag:
          primary.googleContactEtag ?? duplicate.googleContactEtag,
      imagePath: primary.imagePath ?? duplicate.imagePath,
      rawOcrText: _mergeRawText(primary.rawOcrText, duplicate.rawOcrText),
    );
  }

  SyncState _preferSync(SyncState left, SyncState right) {
    if (left == SyncState.synced || right == SyncState.synced) {
      return SyncState.synced;
    }

    if (left == SyncState.failed || right == SyncState.failed) {
      return SyncState.failed;
    }

    return SyncState.pending;
  }

  List<LinkedInSuggestion> _mergeSuggestions(
    List<LinkedInSuggestion> left,
    List<LinkedInSuggestion> right,
  ) {
    final merged = <String, LinkedInSuggestion>{};

    for (final item in [...left, ...right]) {
      final key = item.searchQuery.trim().toLowerCase();
      if (!merged.containsKey(key)) {
        merged[key] = item;
      }
    }

    return merged.values.toList();
  }

  String? _mergeRawText(String? left, String? right) {
    final cleaned = <String>{};
    if (left != null && left.trim().isNotEmpty) {
      cleaned.add(left.trim());
    }
    if (right != null && right.trim().isNotEmpty) {
      cleaned.add(right.trim());
    }

    if (cleaned.isEmpty) {
      return null;
    }

    return cleaned.join('\n\n---\n\n');
  }

  String _pickBetter(String left, String right) {
    final leftTrimmed = left.trim();
    final rightTrimmed = right.trim();

    if (leftTrimmed.isEmpty) {
      return rightTrimmed;
    }

    if (rightTrimmed.isEmpty) {
      return leftTrimmed;
    }

    if (rightTrimmed.length > leftTrimmed.length) {
      return rightTrimmed;
    }

    return leftTrimmed;
  }
}
