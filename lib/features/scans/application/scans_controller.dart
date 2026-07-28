import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/business_card_scan.dart';
import '../../../core/models/contact_record.dart';
import '../../../core/models/linkedin_suggestion.dart';
import '../../settings/application/ai_parsing_settings_controller.dart';
import '../../contacts/services/device_contacts_service.dart';
import '../../contacts/services/flutter_device_contacts_service.dart';
import '../data/local_scan_repository.dart';
import '../domain/duplicate_conflict_exception.dart';
import '../domain/duplicate_match.dart';
import '../domain/parsed_business_card.dart';
import '../domain/scan_repository.dart';
import '../services/card_image_picker_service.dart';
import '../services/business_card_parser_service.dart';
import '../services/camera_permission_service.dart';
import '../services/photo_library_permission_service.dart';
import '../services/duplicate_detection_service.dart';
import '../services/ai_business_card_parser_service.dart';
import '../services/hybrid_business_card_parser_service.dart';
import '../services/native_platform_ocr_service.dart';
import '../services/ocr_service.dart';
import '../services/scan_merge_service.dart';

final scanRepositoryProvider = Provider<ScanRepository>((ref) {
  return LocalScanRepository();
});

final cardImagePickerServiceProvider = Provider<CardImagePickerService>((ref) {
  return CardImagePickerService();
});

final cameraPermissionServiceProvider = Provider<CameraPermissionService>((
  ref,
) {
  return const CameraPermissionService();
});

final photoLibraryPermissionServiceProvider =
    Provider<PhotoLibraryPermissionService>((ref) {
      return const PhotoLibraryPermissionService();
    });

final ocrServiceProvider = Provider<OcrService>((ref) {
  return NativePlatformOcrService();
});

final businessCardParserServiceProvider = Provider<BusinessCardParserService>((
  ref,
) {
  return BusinessCardParserService();
});

final aiBusinessCardParserServiceProvider =
    Provider<AiBusinessCardParserService>((ref) {
      return AiBusinessCardParserService();
    });

final hybridBusinessCardParserServiceProvider =
    Provider<HybridBusinessCardParserService>((ref) {
      return HybridBusinessCardParserService(
        localParser: ref.read(businessCardParserServiceProvider),
        aiParser: ref.read(aiBusinessCardParserServiceProvider),
      );
    });

final duplicateDetectionServiceProvider = Provider<DuplicateDetectionService>((
  ref,
) {
  return const DuplicateDetectionService();
});

final scanMergeServiceProvider = Provider<ScanMergeService>((ref) {
  return const ScanMergeService();
});

final deviceContactsServiceProvider = Provider<DeviceContactsService>((ref) {
  return const FlutterDeviceContactsService();
});

/* Google sync temporarily disabled.
final googleOAuthConfigProvider = Provider<GoogleOAuthConfig>((ref) {
  return GoogleOAuthConfig.fromEnvironment;
});

final googleSyncAvailableProvider = Provider<bool>((ref) {
  return ref.watch(googleOAuthConfigProvider).isConfiguredForCurrentPlatform;
});

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return GoogleSignInAuthService(ref.read(googleOAuthConfigProvider));
});

final googleContactsServiceProvider = Provider<GoogleContactsService>((ref) {
  return PeopleApiGoogleContactsService(
    authService: ref.read(googleAuthServiceProvider),
  );
});
*/

final scansControllerProvider =
    AsyncNotifierProvider<ScansController, List<BusinessCardScan>>(
      ScansController.new,
    );

final scanByIdProvider = Provider.family<BusinessCardScan?, String>((
  ref,
  scanId,
) {
  final scans =
      ref.watch(scansControllerProvider).valueOrNull ??
      const <BusinessCardScan>[];

  for (final scan in scans) {
    if (scan.id == scanId) {
      return scan;
    }
  }

  return null;
});

final duplicateMatchesProvider = Provider.family<List<DuplicateMatch>, String>((
  ref,
  scanId,
) {
  final scans =
      ref.watch(scansControllerProvider).valueOrNull ??
      const <BusinessCardScan>[];
  BusinessCardScan? target;
  for (final scan in scans) {
    if (scan.id == scanId) {
      target = scan;
      break;
    }
  }

  if (target == null) {
    return const [];
  }

  return ref.read(duplicateDetectionServiceProvider).findMatches(target, scans);
});

final strongDuplicateMatchesProvider =
    Provider.family<List<DuplicateMatch>, String>((ref, scanId) {
      return ref
          .watch(duplicateMatchesProvider(scanId))
          .where((match) => match.score >= 0.75)
          .toList();
    });

final mergePreviewProvider =
    Provider.family<
      BusinessCardScan?,
      ({String primaryId, String duplicateId})
    >((ref, ids) {
      final scans =
          ref.watch(scansControllerProvider).valueOrNull ??
          const <BusinessCardScan>[];
      BusinessCardScan? primary;
      BusinessCardScan? duplicate;

      for (final scan in scans) {
        if (scan.id == ids.primaryId) {
          primary = scan;
        } else if (scan.id == ids.duplicateId) {
          duplicate = scan;
        }
      }

      if (primary == null || duplicate == null) {
        return null;
      }

      return ref
          .read(scanMergeServiceProvider)
          .merge(primary: primary, duplicate: duplicate);
    });

class ScansController extends AsyncNotifier<List<BusinessCardScan>> {
  static final _uuid = Uuid();
  static const _legacyDemoScanIds = {'scan_001', 'scan_002'};

  ScanRepository get _repository => ref.read(scanRepositoryProvider);
  CardImagePickerService get _picker =>
      ref.read(cardImagePickerServiceProvider);
  OcrService get _ocrService => ref.read(ocrServiceProvider);
  BusinessCardParserService get _parser =>
      ref.read(businessCardParserServiceProvider);
  HybridBusinessCardParserService get _hybridParser =>
      ref.read(hybridBusinessCardParserServiceProvider);
  ScanMergeService get _mergeService => ref.read(scanMergeServiceProvider);
  DeviceContactsService get _deviceContactsService =>
      ref.read(deviceContactsServiceProvider);
  /* Google sync temporarily disabled.
  GoogleContactsService get _googleContactsService =>
      ref.read(googleContactsServiceProvider);
  */

  @override
  Future<List<BusinessCardScan>> build() async {
    final scans = await _repository.getAll();
    final legacyDemoScans = scans
        .where((scan) => _legacyDemoScanIds.contains(scan.id))
        .toList();

    if (legacyDemoScans.isNotEmpty) {
      for (final scan in legacyDemoScans) {
        await _repository.delete(scan.id);
      }

      return scans
          .where((scan) => !_legacyDemoScanIds.contains(scan.id))
          .toList();
    }

    return scans;
  }

  Future<BusinessCardScan?> captureCard() async {
    return _createDraft(CardImageSource.camera);
  }

  Future<BusinessCardScan?> importFromGallery() async {
    return _createDraft(CardImageSource.gallery);
  }

  Future<void> deleteScan(String id) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    await _repository.delete(id);
    state = AsyncData(current.where((scan) => scan.id != id).toList());
  }

  Future<void> deleteScans(Iterable<String> ids) async {
    final idsToRemove = ids.toSet();
    if (idsToRemove.isEmpty) {
      return;
    }

    final current = state.valueOrNull ?? <BusinessCardScan>[];
    for (final id in idsToRemove) {
      await _repository.delete(id);
    }
    state = AsyncData(
      current.where((scan) => !idsToRemove.contains(scan.id)).toList(),
    );
  }

  Future<BusinessCardScan?> analyzeScan(String id) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final existing = _findById(current, id);
    if (existing == null || existing.imagePath == null) {
      return null;
    }

    final ocrResult = await _ocrService.recognizeText(existing.imagePath!);
    final aiSettings = await ref.read(aiParsingSettingsProvider.future);
    final parsed = await _hybridParser.parse(
      ocrResult.text,
      settings: aiSettings,
    );

    final updated = existing.copyWith(
      contact: parsed.contact,
      updatedAt: DateTime.now(),
      ocrConfidence: parsed.confidence,
      parseMode: parsed.parseMode,
      linkedinSuggestions: parsed.linkedinSuggestions,
      rawOcrText: ocrResult.text,
    );

    await _repository.upsert(updated);
    await _replaceScan(updated);
    return updated;
  }

  Future<void> updateContact(String id, ContactRecord contact) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final existing = _findById(current, id);
    if (existing == null) {
      return;
    }

    final effectiveContact = contact.copyWith(
      linkedInUrl: contact.linkedInUrl.trim().isEmpty
          ? existing.contact.linkedInUrl
          : contact.linkedInUrl.trim(),
    );

    final parsed = _parser.parse(existing.rawOcrText ?? '');
    final updated = existing.copyWith(
      contact: effectiveContact,
      updatedAt: DateTime.now(),
      ocrConfidence: existing.rawOcrText?.trim().isNotEmpty == true
          ? parsed.confidence
          : existing.ocrConfidence,
      linkedinSuggestions: _buildSuggestionsForManualEdits(
        effectiveContact,
        existing,
      ),
    );

    await _repository.upsert(updated);
    await _replaceScan(updated);
  }

  Future<BusinessCardScan?> mergeScans({
    required String primaryId,
    required String duplicateId,
  }) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final primary = _findById(current, primaryId);
    final duplicate = _findById(current, duplicateId);
    if (primary == null || duplicate == null) {
      return null;
    }

    final merged = _mergeService.merge(primary: primary, duplicate: duplicate);
    await _repository.upsert(merged);
    await _repository.delete(duplicateId);

    final updated =
        current
            .where((scan) => scan.id != duplicateId)
            .map((scan) => scan.id == primaryId ? merged : scan)
            .toList()
          ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    state = AsyncData(updated);
    return merged;
  }

  Future<BusinessCardScan?> saveToPhoneContacts(String id) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final existing = _findById(current, id);
    if (existing == null) {
      return null;
    }

    if (existing.contact.isEmpty || existing.contact.fullName.trim().isEmpty) {
      throw StateError(
        'Review the contact fields before saving to phone contacts.',
      );
    }

    final duplicateMatches = ref
        .read(duplicateDetectionServiceProvider)
        .findMatches(existing, current);
    final strongMatches = _strongDuplicateMatches(duplicateMatches);
    if (strongMatches.isNotEmpty) {
      throw DuplicateConflictException(strongMatches);
    }

    try {
      final phoneContactId = await _deviceContactsService.saveContact(
        existing.contact,
        existingContactId: existing.phoneContactId,
      );

      final updated = existing.copyWith(
        phoneContactId: phoneContactId,
        phoneSyncState: SyncState.synced,
        updatedAt: DateTime.now(),
      );

      await _repository.upsert(updated);
      await _replaceScan(updated);
      return updated;
    } catch (error) {
      if (error is DeviceContactPermissionDeniedException) {
        rethrow;
      }

      final failed = existing.copyWith(
        phoneSyncState: SyncState.failed,
        updatedAt: DateTime.now(),
      );
      await _repository.upsert(failed);
      await _replaceScan(failed);
      rethrow;
    }
  }

  /* Google sync temporarily disabled.
  Future<BusinessCardScan?> saveToGoogleContacts(String id) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final existing = _findById(current, id);
    if (existing == null) {
      return null;
    }

    if (existing.contact.isEmpty || existing.contact.fullName.trim().isEmpty) {
      throw StateError(
        'Review the contact fields before syncing to Google contacts.',
      );
    }

    final duplicateMatches = ref
        .read(duplicateDetectionServiceProvider)
        .findMatches(existing, current);
    final strongMatches = _strongDuplicateMatches(duplicateMatches);
    if (strongMatches.isNotEmpty) {
      throw DuplicateConflictException(strongMatches);
    }

    try {
      final result = await _googleContactsService.syncContact(existing);
      final updated = existing.copyWith(
        googleContactResourceName: result.resourceName,
        googleContactEtag: result.etag,
        googleSyncState: SyncState.synced,
        updatedAt: DateTime.now(),
      );

      await _repository.upsert(updated);
      await _replaceScan(updated);
      return updated;
    } on GoogleAuthNotConfiguredException {
      rethrow;
    } on GoogleAuthorizationException {
      rethrow;
    } catch (error) {
      final failed = existing.copyWith(
        googleSyncState: SyncState.failed,
        updatedAt: DateTime.now(),
      );
      await _repository.upsert(failed);
      await _replaceScan(failed);
      rethrow;
    }
  }

  Future<void> disconnectGoogleAuth() async {
    await ref.read(googleAuthServiceProvider).disconnect();
  }
  */

  Future<BusinessCardScan?> _createDraft(CardImageSource source) async {
    final imagePath = await _picker.pickImagePath(source);
    if (imagePath == null) {
      return null;
    }

    final timestamp = DateTime.now();
    final draft = BusinessCardScan(
      id: _uuid.v4(),
      contact: const ContactRecord.empty(),
      createdAt: timestamp,
      updatedAt: timestamp,
      ocrConfidence: 0,
      parseMode: BusinessCardParseMode.local,
      phoneSyncState: SyncState.pending,
      googleSyncState: SyncState.pending,
      linkedinSuggestions: const [],
      imagePath: imagePath,
    );

    await _repository.upsert(draft);

    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final updated = [draft, ...current]
      ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    state = AsyncData(updated);
    return draft;
  }

  BusinessCardScan? _findById(List<BusinessCardScan> scans, String id) {
    for (final scan in scans) {
      if (scan.id == id) {
        return scan;
      }
    }

    return null;
  }

  Future<void> _replaceScan(BusinessCardScan updatedScan) async {
    final current = state.valueOrNull ?? <BusinessCardScan>[];
    final updated =
        current
            .map((scan) => scan.id == updatedScan.id ? updatedScan : scan)
            .toList()
          ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    state = AsyncData(updated);
  }

  List<DuplicateMatch> _strongDuplicateMatches(List<DuplicateMatch> matches) {
    return matches.where((match) => match.score >= 0.75).toList();
  }

  List<LinkedInSuggestion> _buildSuggestionsForManualEdits(
    ContactRecord contact,
    BusinessCardScan existing,
  ) {
    if (contact.fullName.trim().isEmpty) {
      return existing.linkedinSuggestions;
    }

    return _parser
        .parse(
          [
            contact.fullName,
            contact.jobTitle,
            contact.company,
            contact.primaryEmail,
            contact.primaryPhone,
            contact.website,
            contact.address,
          ].where((value) => value.trim().isNotEmpty).join('\n'),
        )
        .linkedinSuggestions;
  }
}
