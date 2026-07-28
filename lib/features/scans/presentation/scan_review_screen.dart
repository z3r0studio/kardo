import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/models/business_card_scan.dart';
import '../../../core/models/contact_record.dart';
import '../../../core/models/linkedin_suggestion.dart';
import '../../../core/presentation/kardo_feedback.dart';
import '../../../core/presentation/kardo_icons.dart';
import '../../../core/presentation/kardo_user_messages.dart';
import '../../../core/utils/date_time_formatter.dart';
import '../../dashboard/presentation/dashboard_tab_location.dart';
import '../../linkedin/services/linkedin_launcher_service.dart';
import '../application/scans_controller.dart';
import '../domain/parsed_business_card.dart';
import '../domain/duplicate_conflict_exception.dart';
import '../../settings/application/ai_parsing_settings_controller.dart';

class ScanReviewScreen extends ConsumerStatefulWidget {
  const ScanReviewScreen({required this.scanId, super.key});

  final String scanId;

  @override
  ConsumerState<ScanReviewScreen> createState() => _ScanReviewScreenState();
}

class _ScanReviewScreenState extends ConsumerState<ScanReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _companyController;
  late final TextEditingController _jobTitleController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _websiteController;
  late final TextEditingController _addressController;
  String? _syncedScanId;
  String? _autoReadAttemptedScanId;
  bool _isAnalyzing = false;
  bool _isSaving = false;
  bool _isSavingToPhone = false;
  /* Google sync temporarily disabled.
  bool _isSavingToGoogle = false;
  */

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _companyController = TextEditingController();
    _jobTitleController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _websiteController = TextEditingController();
    _addressController = TextEditingController();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _companyController.dispose();
    _jobTitleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scansAsync = ref.watch(scansControllerProvider);
    final aiSettingsAsync = ref.watch(aiParsingSettingsProvider);
    final duplicateMatches = ref.watch(duplicateMatchesProvider(widget.scanId));
    final strongDuplicateMatches = ref.watch(
      strongDuplicateMatchesProvider(widget.scanId),
    );
    if (scansAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Card details')),
        body: _ScanReviewSkeleton(),
      );
    }

    if (scansAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Card details')),
        body: KardoErrorState(
          title: 'This card did not open',
          message: 'We could not load this saved card.',
          onRetry: () => ref.invalidate(scansControllerProvider),
        ),
      );
    }

    final scan = ref.watch(scanByIdProvider(widget.scanId));

    if (scan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Card details')),
        body: KardoErrorState(
          title: 'That scan is no longer here',
          message: 'It may have been deleted or never finished saving.',
          onRetry: () => context.go(DashboardTabLocation.scansLocation),
          retryLabel: 'Back to scans',
        ),
      );
    }

    if (_syncedScanId != scan.id) {
      _syncControllers(scan);
    }

    _scheduleAutoReadIfNeeded(scan);

    final syncBlockedByDuplicate = strongDuplicateMatches.isNotEmpty;
    final aiReady = aiSettingsAsync.valueOrNull?.isReady ?? false;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 40,
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
              return;
            }
            context.go(DashboardTabLocation.scansLocation);
          },
          iconSize: 22,
          padding: EdgeInsets.zero,
          splashRadius: 18,
          visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        title: Text(
          scan.contact.fullName.isEmpty
              ? 'Card details'
              : scan.contact.fullName,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
        children: [
          if (scan.imagePath != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 1.4,
                child: Image.file(
                  File(scan.imagePath!),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const _MissingPhotoPreview();
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (duplicateMatches.isNotEmpty) ...[
            Card(
              color: context.kardoColors.warningSurface,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Looks similar to another card',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'These may be the same person. Take a quick look before saving.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    for (final match in duplicateMatches)
                      _DuplicateMatchTile(
                        sourceScanId: scan.id,
                        duplicateScan: match.scan,
                        score: match.score,
                        reasons: match.reasons,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Card read',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(
                          'Read ${(scan.ocrConfidence * 100).round()}%',
                        ),
                      ),
                      Chip(label: Text(_phoneStatusLabel(scan.phoneSyncState))),
                      /* Google sync temporarily disabled.
                      Chip(
                        label: Text(_googleStatusLabel(scan.googleSyncState)),
                      ),
                      */
                      Chip(
                        label: Text(
                          _parseModeLabel(scan.parseMode, aiReady: aiReady),
                        ),
                      ),
                    ],
                  ),
                  if (_readSourceMessage(scan.parseMode, aiReady: aiReady)
                      case final message?) ...[
                    const SizedBox(height: 8),
                    Text(
                      message,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.kardoColors.mutedText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Created ${formatRelativeScanTime(scan.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.kardoColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isAnalyzing ? null : _runOcr,
                      icon: _isAnalyzing
                          ? const KardoInlineSpinner(
                              size: 18,
                              strokeWidth: 2.8,
                              color: Colors.white,
                              trackColor: Color(0x4DFFFFFF),
                            )
                          : const Icon(KardoIcons.read),
                      label: Text(
                        _readButtonLabel(
                          hasExistingRead: scan.rawOcrText?.isNotEmpty == true,
                          aiReady: aiReady,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contact details',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildField(
                      controller: _fullNameController,
                      label: 'Full name',
                    ),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _jobTitleController,
                      label: 'Job title',
                    ),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _companyController,
                      label: 'Company',
                    ),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _emailController,
                      label: 'Email',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _phoneController,
                      label: 'Phone',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _websiteController,
                      label: 'Website',
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 8),
                    _buildField(
                      controller: _addressController,
                      label: 'Address',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: _isSaving ? null : _saveChanges,
                            child: _isSaving
                                ? const KardoInlineSpinner(
                                    size: 18,
                                    strokeWidth: 2.8,
                                    color: Colors.white,
                                    trackColor: Color(0x4DFFFFFF),
                                  )
                                : const Text('Save details'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                _isSavingToPhone || syncBlockedByDuplicate
                                ? null
                                : _saveToPhone,
                            child: _isSavingToPhone
                                ? const KardoInlineSpinner(
                                    size: 18,
                                    strokeWidth: 2.8,
                                  )
                                : Text(
                                    scan.phoneSyncState == SyncState.synced
                                        ? 'Update phone'
                                        : 'Save to phone',
                                  ),
                          ),
                        ),
                      ],
                    ),
                    /* Google sync temporarily disabled.
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isSavingToGoogle ? null : _saveToGoogle,
                        icon: _isSavingToGoogle
                            ? const KardoInlineSpinner(
                                size: 18,
                                strokeWidth: 2.8,
                              )
                            : const _GoogleLogoIcon(size: 18),
                        label: Text(
                          scan.googleSyncState == SyncState.synced
                              ? 'Update Google contact'
                              : 'Save to Google',
                        ),
                      ),
                    ),
                    */
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LinkedIn',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (scan.contact.linkedInUrl.trim().isNotEmpty)
                    _LinkedInProfileTile(profileUrl: scan.contact.linkedInUrl)
                  else if (scan.linkedinSuggestions.isEmpty)
                    const KardoEmptyState(
                      icon: KardoIcons.searchCircle,
                      title: 'No LinkedIn link yet',
                      message:
                          'Read the card or fill in the details to get a LinkedIn link or search option.',
                      compact: true,
                    )
                  else
                    for (final suggestion in scan.linkedinSuggestions)
                      _LinkedInSuggestionTile(suggestion: suggestion),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Text found on the card',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (scan.rawOcrText?.trim().isNotEmpty == true)
                    SelectableText(scan.rawOcrText!)
                  else
                    const KardoEmptyState(
                      icon: KardoIcons.text,
                      title: 'No card text yet',
                      message:
                          'Read the card and the text found in the photo will show up here.',
                      compact: true,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  void _syncControllers(BusinessCardScan scan) {
    _syncedScanId = scan.id;
    _fullNameController.text = scan.contact.fullName;
    _companyController.text = scan.contact.company;
    _jobTitleController.text = scan.contact.jobTitle;
    _emailController.text = scan.contact.primaryEmail;
    _phoneController.text = scan.contact.primaryPhone;
    _websiteController.text = scan.contact.website;
    _addressController.text = scan.contact.address;
  }

  void _scheduleAutoReadIfNeeded(BusinessCardScan scan) {
    if (_autoReadAttemptedScanId == scan.id ||
        _isAnalyzing ||
        scan.imagePath == null ||
        scan.rawOcrText?.trim().isNotEmpty == true) {
      return;
    }

    _autoReadAttemptedScanId = scan.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _runOcr(autoTriggered: true);
    });
  }

  Future<void> _runOcr({bool autoTriggered = false}) async {
    setState(() {
      _isAnalyzing = true;
    });

    try {
      final updated = await ref
          .read(scansControllerProvider.notifier)
          .analyzeScan(widget.scanId);
      if (!mounted) {
        return;
      }

      if (updated == null) {
        showKardoSnackBar(
          context,
          message: 'Add a card image before running OCR.',
          tone: KardoSnackbarTone.info,
        );
      } else {
        _syncControllers(updated);
        if (!autoTriggered) {
          showKardoSnackBar(
            context,
            message: 'Card read. Check the details below.',
            tone: KardoSnackbarTone.success,
          );
        }
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: autoTriggered
            ? 'Kardo could not read this card yet. You can try the Read button again.'
            : describeOcrError(error),
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final contact = ContactRecord(
        fullName: _fullNameController.text.trim(),
        company: _companyController.text.trim(),
        jobTitle: _jobTitleController.text.trim(),
        primaryEmail: _emailController.text.trim(),
        primaryPhone: _phoneController.text.trim(),
        website: _websiteController.text.trim(),
        address: _addressController.text.trim(),
      );

      await ref
          .read(scansControllerProvider.notifier)
          .updateContact(widget.scanId, contact);
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Details saved.',
        tone: KardoSnackbarTone.success,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Those edits could not be saved right now.',
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _saveToPhone() async {
    setState(() {
      _isSavingToPhone = true;
    });

    try {
      final contact = ContactRecord(
        fullName: _fullNameController.text.trim(),
        company: _companyController.text.trim(),
        jobTitle: _jobTitleController.text.trim(),
        primaryEmail: _emailController.text.trim(),
        primaryPhone: _phoneController.text.trim(),
        website: _websiteController.text.trim(),
        address: _addressController.text.trim(),
      );

      await ref
          .read(scansControllerProvider.notifier)
          .updateContact(widget.scanId, contact);
      await ref
          .read(scansControllerProvider.notifier)
          .saveToPhoneContacts(widget.scanId);
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Saved to your phone.',
        tone: KardoSnackbarTone.success,
      );
    } on DuplicateConflictException catch (error) {
      if (!mounted) {
        return;
      }

      final topMatch = error.matches.first.scan;
      showKardoSnackBar(
        context,
        message:
            'This looks like the same person as ${topMatch.contact.fullName.isEmpty ? 'another card' : topMatch.contact.fullName}. Merge them before saving.',
        tone: KardoSnackbarTone.warning,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describePhoneContactSaveError(error),
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingToPhone = false;
        });
      }
    }
  }

  /* Google sync temporarily disabled.
  Future<void> _saveToGoogle() async {
    final googleSyncAvailable = ref.read(googleSyncAvailableProvider);
    if (!googleSyncAvailable) {
      showKardoSnackBar(
        context,
        message: 'Finish your Google setup in Settings before saving there.',
        tone: KardoSnackbarTone.info,
      );
      return;
    }

    setState(() {
      _isSavingToGoogle = true;
    });

    try {
      await ref
          .read(scansControllerProvider.notifier)
          .updateContact(widget.scanId, _draftContact());
      await ref
          .read(scansControllerProvider.notifier)
          .saveToGoogleContacts(widget.scanId);
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Saved to Google.',
        tone: KardoSnackbarTone.success,
      );
    } on DuplicateConflictException catch (error) {
      if (!mounted) {
        return;
      }

      final topMatch = error.matches.first.scan;
      showKardoSnackBar(
        context,
        message:
            'This looks like the same person as ${topMatch.contact.fullName.isEmpty ? 'another card' : topMatch.contact.fullName}. Merge them before saving.',
        tone: KardoSnackbarTone.warning,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeGoogleSyncError(error),
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingToGoogle = false;
        });
      }
    }
  }
  */

  /* Google sync temporarily disabled.
  ContactRecord _draftContact() {
    return ContactRecord(
      fullName: _fullNameController.text.trim(),
      company: _companyController.text.trim(),
      jobTitle: _jobTitleController.text.trim(),
      primaryEmail: _emailController.text.trim(),
      primaryPhone: _phoneController.text.trim(),
      website: _websiteController.text.trim(),
      address: _addressController.text.trim(),
    );
  }
  */
}

String _parseModeLabel(BusinessCardParseMode mode, {required bool aiReady}) {
  switch (mode) {
    case BusinessCardParseMode.ai:
      return 'AI used';
    case BusinessCardParseMode.localFallback:
      return 'AI tried, local kept';
    case BusinessCardParseMode.local:
      return aiReady ? 'Local result' : 'Local read';
  }
}

String? _readSourceMessage(
  BusinessCardParseMode mode, {
  required bool aiReady,
}) {
  switch (mode) {
    case BusinessCardParseMode.ai:
      return 'This result used AI together with the local read.';
    case BusinessCardParseMode.localFallback:
      return 'AI was tried, but this card kept the local result instead.';
    case BusinessCardParseMode.local:
      return aiReady
          ? 'AI is on now, but this card is still showing an older local result. Tap Read with AI to refresh it.'
          : 'This card is using the built-in local read.';
  }
}

String _readButtonLabel({
  required bool hasExistingRead,
  required bool aiReady,
}) {
  if (aiReady) {
    return hasExistingRead ? 'Read with AI again' : 'Read with AI';
  }
  return hasExistingRead ? 'Read card again' : 'Read card';
}

String _phoneStatusLabel(SyncState state) {
  switch (state) {
    case SyncState.synced:
      return 'On phone';
    case SyncState.pending:
      return 'Not on phone';
    case SyncState.failed:
      return 'Phone needs retry';
  }
}

/* Google sync temporarily disabled.
String _googleStatusLabel(SyncState state) {
  switch (state) {
    case SyncState.synced:
      return 'In Google';
    case SyncState.pending:
      return 'Not in Google';
    case SyncState.failed:
      return 'Google needs retry';
  }
}
*/

class _ScanReviewSkeleton extends StatelessWidget {
  const _ScanReviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      children: [
        const KardoSkeletonBox(height: 220, width: double.infinity, radius: 20),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                KardoSkeletonBox(height: 20, width: 100),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 30, width: double.infinity),
                SizedBox(height: 10),
                KardoSkeletonBox(height: 48, width: double.infinity),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: const [
                KardoSkeletonBox(height: 20, width: 120),
                SizedBox(height: 10),
                KardoSkeletonBox(height: 52, width: double.infinity),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 52, width: double.infinity),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 52, width: double.infinity),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 52, width: double.infinity),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 52, width: double.infinity),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 52, width: double.infinity),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 88, width: double.infinity),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const KardoSkeletonBox(height: 52, width: double.infinity),
        const SizedBox(height: 10),
        const KardoSkeletonBox(height: 120, width: double.infinity),
        const SizedBox(height: 10),
        const KardoSkeletonBox(height: 120, width: double.infinity),
      ],
    );
  }
}

/* Google sync temporarily disabled.
class _GoogleLogoIcon extends StatelessWidget {
  const _GoogleLogoIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/google_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) {
        return Icon(
          KardoIcons.link,
          size: size,
          color: Theme.of(context).colorScheme.primary,
        );
      },
    );
  }
}
*/

class _DuplicateMatchTile extends StatelessWidget {
  const _DuplicateMatchTile({
    required this.sourceScanId,
    required this.duplicateScan,
    required this.score,
    required this.reasons,
  });

  final String sourceScanId;
  final BusinessCardScan duplicateScan;
  final double score;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final percent = (score * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  duplicateScan.contact.fullName.isEmpty
                      ? 'Another card'
                      : duplicateScan.contact.fullName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Chip(label: Text('$percent%')),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            duplicateScan.contact.company.isEmpty
                ? 'Details not added yet'
                : '${duplicateScan.contact.jobTitle} at ${duplicateScan.contact.company}',
          ),
          const SizedBox(height: 6),
          Text('Matched on ${reasons.join(', ')}'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () =>
                  context.push('/scan/$sourceScanId/merge/${duplicateScan.id}'),
              child: const Text('Compare cards'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedInLogoIcon extends StatelessWidget {
  const _LinkedInLogoIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/linkedin_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) {
        return Icon(
          KardoIcons.external,
          size: size,
          color: const Color(0xFF0A66C2),
        );
      },
    );
  }
}

class _MissingPhotoPreview extends StatelessWidget {
  const _MissingPhotoPreview();

  @override
  Widget build(BuildContext context) {
    final colors = context.kardoColors;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.imageFallback,
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.32),
                  ),
                ),
                child: Icon(
                  KardoIcons.photo,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Photo no longer available',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'The card details are still saved here. Scan it again anytime to add a fresh photo.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.mutedText,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkedInSuggestionTile extends ConsumerWidget {
  const _LinkedInSuggestionTile({required this.suggestion});

  final LinkedInSuggestion suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launcher = ref.read(linkedInLauncherServiceProvider);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.kardoColors.subtleSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  suggestion.displayName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(suggestion.headline),
          const SizedBox(height: 6),
          SelectableText(
            launcher.buildSearchUri(suggestion).toString(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () => _openSuggestion(context, ref),
              icon: const Icon(KardoIcons.external),
              label: const Text('Open LinkedIn search'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSuggestion(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(linkedInLauncherServiceProvider)
          .openSuggestion(suggestion);
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeLinkedInOpenError(error),
        tone: KardoSnackbarTone.error,
      );
    }
  }
}

class _LinkedInProfileTile extends ConsumerWidget {
  const _LinkedInProfileTile({required this.profileUrl});

  final String profileUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launcher = ref.read(linkedInLauncherServiceProvider);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.kardoColors.subtleSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Exact profile from card',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              const _LinkedInLogoIcon(size: 18),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            launcher.buildProfileUri(profileUrl).toString(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () => _openProfile(context, ref),
              icon: const Icon(KardoIcons.external),
              label: const Text('Open LinkedIn profile'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openProfile(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(linkedInLauncherServiceProvider)
          .openProfileUrl(profileUrl);
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeLinkedInOpenError(error),
        tone: KardoSnackbarTone.error,
      );
    }
  }
}
