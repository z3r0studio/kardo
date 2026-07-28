import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:heroicons_flutter/heroicons_flutter.dart';

import '../../../app/theme.dart';
import '../../../core/models/business_card_scan.dart';
import '../../../core/presentation/kardo_feedback.dart';
import '../../../core/presentation/kardo_icons.dart';
import '../../../core/presentation/kardo_layout.dart';
import '../../../core/presentation/kardo_user_messages.dart';
import '../../dashboard/presentation/dashboard_tab_location.dart';
import '../../scans/application/scans_controller.dart';
import '../../scans/domain/duplicate_conflict_exception.dart';
import '../../linkedin/services/linkedin_launcher_service.dart';

class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scansAsync = ref.watch(scansControllerProvider);

    return SafeArea(
      bottom: false,
      child: scansAsync.when(
        loading: () => const _ContactsSkeleton(),
        error: (error, stackTrace) => KardoErrorState(
          title: 'We could not open your contacts',
          message: 'Try again to load the people from your cards.',
          onRetry: () => ref.invalidate(scansControllerProvider),
        ),
        data: (scans) => _ContactsContent(scans: scans),
      ),
    );
  }
}

class _ContactsContent extends ConsumerStatefulWidget {
  const _ContactsContent({required this.scans});

  final List<BusinessCardScan> scans;

  @override
  ConsumerState<_ContactsContent> createState() => _ContactsContentState();
}

class _ContactsContentState extends ConsumerState<_ContactsContent> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scans = widget.scans;
    final reviewedContacts = scans
        .where((scan) => !scan.contact.isEmpty)
        .where(_matchesSearch)
        .toList();
    final bottomInset = kardoFabContentInset(context);
    final theme = Theme.of(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset),
      children: [
        Text(
          'Contacts',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Save checked cards to your phone and open LinkedIn.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: context.kardoColors.mutedText),
        ),
        const SizedBox(height: 12),
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Icon(
                KardoIcons.search,
                size: 20,
                color: context.kardoColors.mutedText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search contacts',
                    hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: context.kardoColors.mutedText,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
              if (_searchQuery.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Icon(KardoIcons.close, size: 14),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (reviewedContacts.isEmpty)
          KardoEmptyState(
            icon: KardoIcons.personAdd,
            title: _searchQuery.trim().isEmpty
                ? 'No contacts ready yet'
                : 'No matching contacts',
            message: _searchQuery.trim().isEmpty
                ? 'Once you check a card, it will show up here ready to save.'
                : 'Try a different name, company, email, or phone number.',
            actionLabel: 'Go to Scans',
            onAction: _searchQuery.trim().isEmpty
                ? () => context.go(DashboardTabLocation.scansLocation)
                : null,
          )
        else
          for (final scan in reviewedContacts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ContactCard(scan: scan),
            ),
      ],
    );
  }

  bool _matchesSearch(BusinessCardScan scan) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return true;
    }

    final haystack = [
      scan.contact.fullName,
      scan.contact.company,
      scan.contact.jobTitle,
      scan.contact.primaryEmail,
      scan.contact.primaryPhone,
      scan.contact.website,
      scan.contact.address,
      scan.contact.linkedInUrl,
    ].join('\n').toLowerCase();

    return haystack.contains(query);
  }
}

class _ContactCard extends ConsumerStatefulWidget {
  const _ContactCard({required this.scan});

  final BusinessCardScan scan;

  @override
  ConsumerState<_ContactCard> createState() => _ContactCardState();
}

class _ContactCardState extends ConsumerState<_ContactCard> {
  bool _isSavingToPhone = false;
  /* Google sync temporarily disabled.
  bool _isSavingToGoogle = false;
  */
  bool _isOpeningLinkedIn = false;

  @override
  Widget build(BuildContext context) {
    final duplicates = ref.watch(duplicateMatchesProvider(widget.scan.id));
    final strongDuplicates = ref.watch(
      strongDuplicateMatchesProvider(widget.scan.id),
    );
    final syncBlockedByDuplicate = strongDuplicates.isNotEmpty;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/scan/${widget.scan.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _ContactAvatar(name: widget.scan.contact.fullName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.scan.contact.fullName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (duplicates.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    _ContactStatusPill(
                      icon: KardoIcons.warning,
                      label:
                          '${duplicates.length} similar card${duplicates.length == 1 ? '' : 's'}',
                      tone: _ContactStatusTone.warning,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              if (widget.scan.contact.primaryPhone.trim().isNotEmpty)
                _ContactInfoLine(
                  icon: KardoIcons.phone,
                  text: widget.scan.contact.primaryPhone,
                ),
              if (widget.scan.contact.primaryEmail.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                _ContactInfoLine(
                  icon: HeroiconsOutline.envelope,
                  text: widget.scan.contact.primaryEmail,
                ),
              ],
              if (_roleCompanyLine().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _roleCompanyLine(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.kardoColors.mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ContactStatusPill(
                    icon: KardoIcons.phone,
                    label: _phoneStatusLabel(widget.scan.phoneSyncState),
                    tone: _statusToneForSync(widget.scan.phoneSyncState),
                  ),
                  /* Google sync temporarily disabled.
                  _ContactStatusPill(
                    icon: KardoIcons.cloud,
                    label: _googleStatusLabel(widget.scan.googleSyncState),
                    tone: _statusToneForSync(widget.scan.googleSyncState),
                  ),
                  */
                  _ContactStatusPill(
                    iconWidget: const _LinkedInLogoIcon(size: 15),
                    label: _linkedInStatusLabel(),
                    tone: _ContactStatusTone.neutral,
                  ),
                ],
              ),
              if (duplicates.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Closest match: ${duplicates.first.scan.contact.fullName.isEmpty ? 'another card' : duplicates.first.scan.contact.fullName} (${(duplicates.first.score * 100).round()}%)',
                ),
                const SizedBox(height: 8),
              ],
              if (duplicates.isNotEmpty) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/scan/${widget.scan.id}/merge/${duplicates.first.scan.id}',
                    ),
                    icon: const Icon(KardoIcons.warning, size: 18),
                    label: const Text('Review match'),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isSavingToPhone || syncBlockedByDuplicate
                      ? null
                      : _saveToPhone,
                  child: _isSavingToPhone
                      ? const KardoInlineSpinner(size: 18, strokeWidth: 2.8)
                      : Text(
                          widget.scan.phoneSyncState == SyncState.synced
                              ? 'Update phone'
                              : 'Save to phone',
                        ),
                ),
              ),
              /* Google sync temporarily disabled.
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSavingToPhone || syncBlockedByDuplicate
                          ? null
                          : _saveToPhone,
                      child: _isSavingToPhone
                          ? const KardoInlineSpinner(
                              size: 18,
                              strokeWidth: 2.8,
                            )
                          : Text(
                              widget.scan.phoneSyncState == SyncState.synced
                                  ? 'Update phone'
                                  : 'Save to phone',
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSavingToGoogle || syncBlockedByDuplicate
                          ? null
                          : _syncToGoogle,
                      icon: _isSavingToGoogle
                          ? const KardoInlineSpinner(
                              size: 18,
                              strokeWidth: 2.8,
                            )
                          : const _GoogleLogoIcon(size: 18),
                      label: Text(
                        widget.scan.googleSyncState == SyncState.synced
                            ? 'Update Google'
                            : 'Save to Google',
                      ),
                    ),
                  ),
                ],
              ),
              */
              if (_hasLinkedInDestination) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isOpeningLinkedIn ? null : _openLinkedIn,
                    icon: _isOpeningLinkedIn
                        ? const KardoInlineSpinner(size: 18, strokeWidth: 2.8)
                        : const _LinkedInLogoIcon(size: 18),
                    label: Text(
                      widget.scan.contact.linkedInUrl.trim().isNotEmpty
                          ? 'Open LinkedIn profile'
                          : 'Open LinkedIn search',
                    ),
                  ),
                ),
              ],
              if (syncBlockedByDuplicate ||
                  widget.scan.phoneSyncState == SyncState.failed) ...[
                const SizedBox(height: 10),
                if (syncBlockedByDuplicate)
                  Text(
                    'Merge this match first so you do not save the same person twice.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.kardoColors.mutedText,
                    ),
                  ),
                if (widget.scan.phoneSyncState == SyncState.failed)
                  Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Saving to your phone did not work last time. Check permission and try again.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.kardoColors.mutedText,
                      ),
                    ),
                  ),
                /* Google sync temporarily disabled.
                if (widget.scan.googleSyncState == SyncState.failed)
                  Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Saving to Google did not work last time. Check your sign-in or connection and try again.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.kardoColors.mutedText,
                      ),
                    ),
                  ),
                */
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveToPhone() async {
    setState(() {
      _isSavingToPhone = true;
    });

    try {
      await ref
          .read(scansControllerProvider.notifier)
          .saveToPhoneContacts(widget.scan.id);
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
  Future<void> _syncToGoogle() async {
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
          .saveToGoogleContacts(widget.scan.id);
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

  Future<void> _openLinkedIn() async {
    setState(() {
      _isOpeningLinkedIn = true;
    });

    try {
      final launcher = ref.read(linkedInLauncherServiceProvider);
      if (widget.scan.contact.linkedInUrl.trim().isNotEmpty) {
        await launcher.openProfileUrl(widget.scan.contact.linkedInUrl);
      } else {
        await launcher.openSuggestion(widget.scan.linkedinSuggestions.first);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeLinkedInOpenError(error),
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningLinkedIn = false;
        });
      }
    }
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

  String _roleCompanyLine() {
    final jobTitle = widget.scan.contact.jobTitle.trim();
    final company = widget.scan.contact.company.trim();

    if (jobTitle.isEmpty && company.isEmpty) {
      return '';
    }
    if (jobTitle.isEmpty) {
      return company;
    }
    if (company.isEmpty) {
      return jobTitle;
    }
    return '$jobTitle at $company';
  }

  bool get _hasLinkedInDestination =>
      widget.scan.contact.linkedInUrl.trim().isNotEmpty ||
      widget.scan.linkedinSuggestions.isNotEmpty;

  String _linkedInStatusLabel() {
    if (widget.scan.contact.linkedInUrl.trim().isNotEmpty) {
      return 'LinkedIn profile';
    }

    final count = widget.scan.linkedinSuggestions.length;
    return '$count LinkedIn search${count == 1 ? '' : 'es'}';
  }

  _ContactStatusTone _statusToneForSync(SyncState state) {
    switch (state) {
      case SyncState.synced:
        return _ContactStatusTone.success;
      case SyncState.pending:
        return _ContactStatusTone.neutral;
      case SyncState.failed:
        return _ContactStatusTone.warning;
    }
  }
}

enum _ContactStatusTone { neutral, success, warning }

class _ContactAvatar extends StatelessWidget {
  const _ContactAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = context.kardoColors;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.7),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials.isEmpty ? 'C' : initials,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _ContactInfoLine extends StatelessWidget {
  const _ContactInfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: context.kardoColors.mutedText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ContactStatusPill extends StatelessWidget {
  const _ContactStatusPill({
    this.icon,
    this.iconWidget,
    required this.label,
    required this.tone,
  }) : assert(icon != null || iconWidget != null);

  final IconData? icon;
  final Widget? iconWidget;
  final String label;
  final _ContactStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;

    final (background, foreground, border) = switch (tone) {
      _ContactStatusTone.success => (
        colors.subtleSurface,
        theme.colorScheme.primary,
        theme.colorScheme.primary.withValues(alpha: 0.2),
      ),
      _ContactStatusTone.warning => (
        colors.warningSurface,
        const Color(0xFFE8A33D),
        const Color(0xFFE8A33D).withValues(alpha: 0.24),
      ),
      _ContactStatusTone.neutral => (
        theme.cardColor,
        colors.mutedText,
        theme.dividerColor.withValues(alpha: 0.82),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconWidget ?? Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 7),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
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

class _ContactsSkeleton extends StatelessWidget {
  const _ContactsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const KardoSkeletonBox(height: 34, width: 130, radius: 14),
        const SizedBox(height: 8),
        const KardoSkeletonBox(height: 16, width: double.infinity),
        const SizedBox(height: 6),
        const KardoSkeletonBox(height: 16, width: 280),
        const SizedBox(height: 20),
        for (var i = 0; i < 3; i++) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  KardoSkeletonBox(height: 20, width: 170),
                  SizedBox(height: 8),
                  KardoSkeletonBox(height: 16, width: 110),
                  SizedBox(height: 6),
                  KardoSkeletonBox(height: 16, width: 160),
                  SizedBox(height: 12),
                  KardoSkeletonBox(height: 30, width: double.infinity),
                  SizedBox(height: 10),
                  KardoSkeletonBox(height: 42, width: double.infinity),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
