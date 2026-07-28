import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/models/business_card_scan.dart';
import '../../../core/presentation/kardo_feedback.dart';
import '../application/scans_controller.dart';

class ScanMergeScreen extends ConsumerStatefulWidget {
  const ScanMergeScreen({
    required this.primaryId,
    required this.duplicateId,
    super.key,
  });

  final String primaryId;
  final String duplicateId;

  @override
  ConsumerState<ScanMergeScreen> createState() => _ScanMergeScreenState();
}

class _ScanMergeScreenState extends ConsumerState<ScanMergeScreen> {
  bool _isMerging = false;

  @override
  Widget build(BuildContext context) {
    final scansAsync = ref.watch(scansControllerProvider);
    final primary = ref.watch(scanByIdProvider(widget.primaryId));
    final duplicate = ref.watch(scanByIdProvider(widget.duplicateId));
    final merged = ref.watch(
      mergePreviewProvider((
        primaryId: widget.primaryId,
        duplicateId: widget.duplicateId,
      )),
    );

    if (scansAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Merge cards')),
        body: const _ScanMergeSkeleton(),
      );
    }

    if (scansAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Merge cards')),
        body: KardoErrorState(
          title: 'This match did not open',
          message: 'We could not load these two cards right now.',
          onRetry: () => ref.invalidate(scansControllerProvider),
        ),
      );
    }

    if (primary == null || duplicate == null || merged == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Merge cards')),
        body: const KardoErrorState(
          title: 'A card went missing',
          message: 'One of these cards is no longer available.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Merge cards')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
        children: [
          Text(
            'These cards look like the same person. Keep the better one and fold the missing details into it.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: context.kardoColors.mutedText,
            ),
          ),
          const SizedBox(height: 10),
          _ScanSummaryCard(
            title: 'Keep this one',
            scan: primary,
            accentColor: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 8),
          _ScanSummaryCard(
            title: 'Merge this one in',
            scan: duplicate,
            accentColor: Theme.of(context).colorScheme.tertiary,
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'After merge',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _MergedField(
                    label: 'Full name',
                    value: merged.contact.fullName,
                  ),
                  _MergedField(
                    label: 'Job title',
                    value: merged.contact.jobTitle,
                  ),
                  _MergedField(label: 'Company', value: merged.contact.company),
                  _MergedField(
                    label: 'Email',
                    value: merged.contact.primaryEmail,
                  ),
                  _MergedField(
                    label: 'Phone',
                    value: merged.contact.primaryPhone,
                  ),
                  _MergedField(label: 'Website', value: merged.contact.website),
                  _MergedField(label: 'Address', value: merged.contact.address),
                  _MergedField(
                    label: 'LinkedIn results',
                    value: '${merged.linkedinSuggestions.length}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isMerging ? null : _confirmMerge,
              child: _isMerging
                  ? const KardoInlineSpinner(
                      size: 18,
                      strokeWidth: 2.8,
                      color: Colors.white,
                      trackColor: Color(0x4DFFFFFF),
                    )
                  : const Text('Merge cards'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmMerge() async {
    setState(() {
      _isMerging = true;
    });

    try {
      final merged = await ref
          .read(scansControllerProvider.notifier)
          .mergeScans(
            primaryId: widget.primaryId,
            duplicateId: widget.duplicateId,
          );
      if (!mounted) {
        return;
      }

      if (merged == null) {
        showKardoSnackBar(
          context,
          message: 'The cards could not be merged. Try again.',
          tone: KardoSnackbarTone.error,
        );
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Cards merged.',
        tone: KardoSnackbarTone.success,
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Those cards could not be merged right now.',
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMerging = false;
        });
      }
    }
  }
}

class _ScanMergeSkeleton extends StatelessWidget {
  const _ScanMergeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      children: [
        const KardoSkeletonBox(height: 16, width: double.infinity),
        const SizedBox(height: 6),
        const KardoSkeletonBox(height: 16, width: 260),
        const SizedBox(height: 10),
        const KardoSkeletonBox(height: 180, width: double.infinity),
        const SizedBox(height: 8),
        const KardoSkeletonBox(height: 180, width: double.infinity),
        const SizedBox(height: 10),
        const KardoSkeletonBox(height: 220, width: double.infinity),
        const SizedBox(height: 10),
        const KardoSkeletonBox(height: 52, width: double.infinity),
      ],
    );
  }
}

class _ScanSummaryCard extends StatelessWidget {
  const _ScanSummaryCard({
    required this.title,
    required this.scan,
    required this.accentColor,
  });

  final String title;
  final BusinessCardScan scan;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                title,
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _MergedField(label: 'Full name', value: scan.contact.fullName),
            _MergedField(label: 'Job title', value: scan.contact.jobTitle),
            _MergedField(label: 'Company', value: scan.contact.company),
            _MergedField(label: 'Email', value: scan.contact.primaryEmail),
            _MergedField(label: 'Phone', value: scan.contact.primaryPhone),
            _MergedField(label: 'Website', value: scan.contact.website),
            _MergedField(label: 'Address', value: scan.contact.address),
          ],
        ),
      ),
    );
  }
}

class _MergedField extends StatelessWidget {
  const _MergedField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: Text(value.trim().isEmpty ? 'Not added yet' : value)),
        ],
      ),
    );
  }
}
