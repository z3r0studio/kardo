import 'contact_record.dart';
import 'linkedin_suggestion.dart';
import '../../features/scans/domain/parsed_business_card.dart';

enum SyncState { pending, synced, failed }

extension SyncStateX on SyncState {
  String get storageValue => name;

  static SyncState fromStorage(String? value) {
    return SyncState.values.firstWhere(
      (state) => state.name == value,
      orElse: () => SyncState.pending,
    );
  }
}

class BusinessCardScan {
  const BusinessCardScan({
    required this.id,
    required this.contact,
    required this.createdAt,
    required this.updatedAt,
    required this.ocrConfidence,
    required this.parseMode,
    required this.phoneSyncState,
    required this.googleSyncState,
    required this.linkedinSuggestions,
    this.phoneContactId,
    this.googleContactResourceName,
    this.googleContactEtag,
    this.imagePath,
    this.rawOcrText,
  });

  final String id;
  final ContactRecord contact;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double ocrConfidence;
  final BusinessCardParseMode parseMode;
  final SyncState phoneSyncState;
  final SyncState googleSyncState;
  final List<LinkedInSuggestion> linkedinSuggestions;
  final String? phoneContactId;
  final String? googleContactResourceName;
  final String? googleContactEtag;
  final String? imagePath;
  final String? rawOcrText;

  BusinessCardScan copyWith({
    String? id,
    ContactRecord? contact,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? ocrConfidence,
    BusinessCardParseMode? parseMode,
    SyncState? phoneSyncState,
    SyncState? googleSyncState,
    List<LinkedInSuggestion>? linkedinSuggestions,
    String? phoneContactId,
    bool clearPhoneContactId = false,
    String? googleContactResourceName,
    bool clearGoogleContactResourceName = false,
    String? googleContactEtag,
    bool clearGoogleContactEtag = false,
    String? imagePath,
    bool clearImagePath = false,
    String? rawOcrText,
    bool clearRawOcrText = false,
  }) {
    return BusinessCardScan(
      id: id ?? this.id,
      contact: contact ?? this.contact,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      ocrConfidence: ocrConfidence ?? this.ocrConfidence,
      parseMode: parseMode ?? this.parseMode,
      phoneSyncState: phoneSyncState ?? this.phoneSyncState,
      googleSyncState: googleSyncState ?? this.googleSyncState,
      linkedinSuggestions: linkedinSuggestions ?? this.linkedinSuggestions,
      phoneContactId: clearPhoneContactId
          ? null
          : phoneContactId ?? this.phoneContactId,
      googleContactResourceName: clearGoogleContactResourceName
          ? null
          : googleContactResourceName ?? this.googleContactResourceName,
      googleContactEtag: clearGoogleContactEtag
          ? null
          : googleContactEtag ?? this.googleContactEtag,
      imagePath: clearImagePath ? null : imagePath ?? this.imagePath,
      rawOcrText: clearRawOcrText ? null : rawOcrText ?? this.rawOcrText,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'contact': contact.toJson(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'ocrConfidence': ocrConfidence,
      'parseMode': parseMode.name,
      'phoneSyncState': phoneSyncState.storageValue,
      'googleSyncState': googleSyncState.storageValue,
      'linkedinSuggestions': linkedinSuggestions
          .map((item) => item.toJson())
          .toList(),
      'phoneContactId': phoneContactId,
      'googleContactResourceName': googleContactResourceName,
      'googleContactEtag': googleContactEtag,
      'imagePath': imagePath,
      'rawOcrText': rawOcrText,
    };
  }

  factory BusinessCardScan.fromJson(Map<String, dynamic> json) {
    final suggestions = (json['linkedinSuggestions'] as List<dynamic>? ?? [])
        .map(
          (item) => LinkedInSuggestion.fromJson(item as Map<String, dynamic>),
        )
        .toList();

    return BusinessCardScan(
      id: json['id'] as String,
      contact: ContactRecord.fromJson(json['contact'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      ocrConfidence: (json['ocrConfidence'] as num?)?.toDouble() ?? 0,
      parseMode: BusinessCardParseMode.values.firstWhere(
        (mode) => mode.name == (json['parseMode'] as String?),
        orElse: () => BusinessCardParseMode.local,
      ),
      phoneSyncState: SyncStateX.fromStorage(json['phoneSyncState'] as String?),
      googleSyncState: SyncStateX.fromStorage(
        json['googleSyncState'] as String?,
      ),
      linkedinSuggestions: suggestions,
      phoneContactId: json['phoneContactId'] as String?,
      googleContactResourceName: json['googleContactResourceName'] as String?,
      googleContactEtag: json['googleContactEtag'] as String?,
      imagePath: json['imagePath'] as String?,
      rawOcrText: json['rawOcrText'] as String?,
    );
  }
}
