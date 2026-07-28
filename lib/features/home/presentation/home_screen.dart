import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/models/business_card_scan.dart';
import '../../../core/presentation/kardo_feedback.dart';
import '../../../core/presentation/kardo_icons.dart';
import '../../../core/presentation/kardo_layout.dart';
import '../../../core/utils/date_time_formatter.dart';
import '../../dashboard/presentation/dashboard_tab_location.dart';
import '../../scans/application/scans_controller.dart';

Color _homeCardBorderColor(BuildContext context) {
  final shape = Theme.of(context).cardTheme.shape;
  if (shape is RoundedRectangleBorder) {
    return shape.side.color;
  }
  return Theme.of(context).dividerColor;
}

Color _homeDividerColor(BuildContext context) {
  return _homeCardBorderColor(context);
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scansAsync = ref.watch(scansControllerProvider);

    return SafeArea(
      bottom: false,
      child: scansAsync.when(
        loading: () => const _HomeSkeleton(),
        error: (error, stackTrace) => KardoErrorState(
          title: 'We could not open your cards',
          message: 'Try again to load your saved cards.',
          onRetry: () => ref.invalidate(scansControllerProvider),
        ),
        data: (scans) => _HomeContent(scans: scans),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.scans});

  final List<BusinessCardScan> scans;

  @override
  Widget build(BuildContext context) {
    final captured = scans.length;
    final needsReview = scans.where((scan) => scan.contact.isEmpty).length;
    /* Google sync temporarily disabled.
    final syncedGoogle = scans
        .where((scan) => scan.googleSyncState == SyncState.synced)
        .length;
    */
    final syncedPhone = scans
        .where((scan) => scan.phoneSyncState == SyncState.synced)
        .length;
    final bottomInset = kardoFabContentInset(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 6, 12, bottomInset),
      children: [
        _HomeHeader(captured: captured, needsReview: needsReview),
        const SizedBox(height: 12),
        _NextStepCard(
          captured: captured,
          needsReview: needsReview,
          syncedPhone: syncedPhone,
          /* Google sync temporarily disabled.
          syncedGoogle: syncedGoogle,
          */
        ),
        const SizedBox(height: 18),
        _SectionHeading(
          title: 'How it works',
          subtitle: 'A simple flow from business card to saved contact',
        ),
        const SizedBox(height: 8),
        const _HowItWorksList(),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionHeading(
              title: 'Recent cards',
              subtitle: scans.isEmpty
                  ? null
                  : '${scans.length} saved card${scans.length == 1 ? '' : 's'}',
            ),
            if (scans.isNotEmpty)
              TextButton(
                onPressed: () => context.go(DashboardTabLocation.scansLocation),
                child: const Text('See all'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (scans.isEmpty)
          KardoEmptyState(
            icon: KardoIcons.card,
            title: 'No cards yet',
            message:
                'Scan a business card with your camera or pick one from your photos.',
            actionLabel: 'Go to Scans',
            onAction: () => context.go(DashboardTabLocation.scansLocation),
          )
        else
          for (final scan in scans) _ScanCard(scan: scan),
      ],
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.captured, required this.needsReview});

  final int captured;
  final int needsReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.kardoColors;
    final theme = Theme.of(context);

    final String status;
    if (captured == 0) {
      status = 'Scan a business card to get started.';
    } else if (needsReview > 0) {
      status =
          '$needsReview card${needsReview == 1 ? '' : 's'} ready to check.';
    } else {
      status = 'Your cards are ready to save.';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kardo',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                status,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.mutedText,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.subtleSurface,
            shape: BoxShape.circle,
            border: Border.all(color: _homeCardBorderColor(context)),
          ),
          child: Icon(
            KardoIcons.card,
            color: theme.colorScheme.primary,
            size: 22,
          ),
        ),
      ],
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({
    required this.captured,
    required this.needsReview,
    required this.syncedPhone,
    /* Google sync temporarily disabled.
    required this.syncedGoogle,
    */
  });

  final int captured;
  final int needsReview;
  final int syncedPhone;
  /* Google sync temporarily disabled.
  final int syncedGoogle;
  */

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;
    final allOnPhone = captured > 0 && syncedPhone == captured;
    /* Google sync temporarily disabled.
    final allInGoogle = captured > 0 && syncedGoogle == captured;
    */

    late final String title;
    late final String message;
    late final String actionLabel;
    late final VoidCallback onAction;

    if (captured == 0) {
      title = 'Start with your first card';
      message =
          'Use your camera or a photo from your library to turn a business card into a contact.';
      actionLabel = 'Scan a card';
      onAction = () => context.go(DashboardTabLocation.scansLocation);
    } else if (needsReview > 0) {
      title = 'Check your cards';
      message =
          '$needsReview card${needsReview == 1 ? '' : 's'} ${needsReview == 1 ? 'is' : 'are'} ready for a quick review before saving.';
      actionLabel = 'Review cards';
      onAction = () => context.go(DashboardTabLocation.scansLocation);
    } else if (!allOnPhone) {
      title = 'Save where you want';
      message =
          'Your cards are ready. Save them to your phone whenever you need them.';
      actionLabel = 'Open contacts';
      onAction = () => context.go(DashboardTabLocation.contactsLocation);
    } else {
      title = 'You are all set';
      message = 'Your saved cards have already been added to your phone.';
      actionLabel = 'View cards';
      onAction = () => context.go(DashboardTabLocation.scansLocation);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _homeCardBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  KardoIcons.spark,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.mutedText,
            ),
          ),
          if (captured > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniTag(
                  icon: KardoIcons.card,
                  label: '$captured saved',
                  done: true,
                ),
                _MiniTag(
                  icon: KardoIcons.phone,
                  label: '$syncedPhone on phone',
                  done: syncedPhone > 0,
                ),
                /* Google sync temporarily disabled.
                _MiniTag(
                  icon: KardoIcons.cloud,
                  label: '$syncedGoogle in Google',
                  done: syncedGoogle > 0,
                ),
                */
              ],
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
              if (captured > 0)
                TextButton(
                  onPressed: () =>
                      context.go(DashboardTabLocation.scansLocation),
                  child: const Text('See recent cards'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.mutedText),
          ),
        ],
      ],
    );
  }
}

class _HowItWorksList extends StatelessWidget {
  const _HowItWorksList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final items = [
      _HowItWorksItem(
        icon: KardoIcons.scan,
        title: 'Scan a card',
        detail: 'Use your camera or pick a photo from your library.',
      ),
      _HowItWorksItem(
        icon: KardoIcons.write,
        title: 'Check the details',
        detail: 'Fix anything that needs a quick cleanup.',
      ),
      _HowItWorksItem(
        icon: KardoIcons.phone,
        title: 'Save the person',
        detail: 'Add them to your phone.',
      ),
      _HowItWorksItem(
        iconWidget: const _LinkedInLogoIcon(size: 16),
        title: 'Open LinkedIn',
        detail: 'Search for the person using the details from the card.',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _homeCardBorderColor(context)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            items[i],
            if (i != items.length - 1)
              Divider(height: 1, indent: 56, color: _homeDividerColor(context)),
          ],
        ],
      ),
    );
  }
}

class _HowItWorksItem extends StatelessWidget {
  const _HowItWorksItem({
    this.icon,
    this.iconWidget,
    required this.title,
    required this.detail,
  }) : assert(icon != null || iconWidget != null);

  final IconData? icon;
  final Widget? iconWidget;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.kardoColors;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: colors.subtleSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child:
                  iconWidget ?? Icon(icon, size: 16, color: colors.mutedText),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final bottomInset = kardoFabContentInset(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 6, 12, bottomInset),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  KardoSkeletonBox(height: 30, width: 100, radius: 12),
                  SizedBox(height: 8),
                  KardoSkeletonBox(height: 14, width: 200, radius: 8),
                ],
              ),
            ),
            const KardoSkeletonBox(height: 44, width: 44, radius: 22),
          ],
        ),
        const SizedBox(height: 12),
        const KardoSkeletonBox(height: 170, radius: 20),
        const SizedBox(height: 18),
        const KardoSkeletonBox(height: 20, width: 160, radius: 8),
        const SizedBox(height: 8),
        const KardoSkeletonBox(height: 220, radius: 20),
        const SizedBox(height: 18),
        const KardoSkeletonBox(height: 20, width: 120, radius: 8),
        const SizedBox(height: 8),
        for (var i = 0; i < 3; i++) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                KardoSkeletonBox(height: 22, width: 170),
                SizedBox(height: 8),
                KardoSkeletonBox(height: 16, width: 220),
                SizedBox(height: 12),
                KardoSkeletonBox(height: 32, width: double.infinity),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.scan});

  final BusinessCardScan scan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;
    final score = (scan.ocrConfidence * 100).round();
    final suggestionCount = scan.linkedinSuggestions.length;
    final hasLinkedInProfile = scan.contact.linkedInUrl.trim().isNotEmpty;
    final needsReview = scan.contact.isEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/scan/${scan.id}'),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _homeCardBorderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: needsReview
                            ? colors.warningSurface
                            : colors.subtleSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        needsReview ? KardoIcons.time : KardoIcons.cardSelected,
                        size: 20,
                        color: needsReview
                            ? const Color(0xFFE8A33D)
                            : theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            scan.contact.fullName.isEmpty
                                ? 'New card'
                                : scan.contact.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _subtitle(scan),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.mutedText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniTag(icon: KardoIcons.read, label: 'Read $score%'),
                    _MiniTag(
                      icon: KardoIcons.phone,
                      label: _syncLabel(scan.phoneSyncState),
                      done: scan.phoneSyncState == SyncState.synced,
                    ),
                    /* Google sync temporarily disabled.
                      _MiniTag(
                        icon: KardoIcons.cloud,
                        label: _syncLabel(scan.googleSyncState),
                        done: scan.googleSyncState == SyncState.synced,
                      ),
                      */
                    if (hasLinkedInProfile)
                      _MiniTag(
                        iconWidget: const _LinkedInLogoIcon(size: 13),
                        label: 'LinkedIn profile',
                      )
                    else if (suggestionCount > 0)
                      _MiniTag(
                        iconWidget: const _LinkedInLogoIcon(size: 13),
                        label:
                            '$suggestionCount LinkedIn search'
                            '${suggestionCount == 1 ? '' : 'es'}',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  formatRelativeScanTime(scan.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _syncLabel(SyncState state) {
    switch (state) {
      case SyncState.synced:
        return 'Saved';
      case SyncState.pending:
        return 'Not saved';
      case SyncState.failed:
        return 'Retry';
    }
  }

  String _subtitle(BusinessCardScan scan) {
    final jobTitle = scan.contact.jobTitle.trim();
    final company = scan.contact.company.trim();

    if (jobTitle.isEmpty && company.isEmpty) {
      return 'Open this card to fill in the details.';
    }
    if (jobTitle.isEmpty) {
      return company;
    }
    if (company.isEmpty) {
      return jobTitle;
    }
    return '$jobTitle at $company';
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({
    this.icon,
    this.iconWidget,
    required this.label,
    this.done = false,
  }) : assert(icon != null || iconWidget != null);

  final IconData? icon;
  final Widget? iconWidget;
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;
    final color = done ? theme.colorScheme.primary : colors.mutedText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconWidget ?? Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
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
