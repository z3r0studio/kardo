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
import '../../../core/utils/date_time_formatter.dart';
import '../application/scans_controller.dart';
import '../services/camera_permission_service.dart';
import '../services/card_image_picker_service.dart';
import '../services/photo_library_permission_service.dart';

class ScansScreen extends ConsumerWidget {
  const ScansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scansAsync = ref.watch(scansControllerProvider);

    return SafeArea(
      bottom: false,
      child: scansAsync.when(
        loading: () => const _ScansSkeleton(),
        error: (error, stackTrace) => KardoErrorState(
          title: 'We could not open your cards',
          message: 'Try again to load your saved cards.',
          onRetry: () => ref.invalidate(scansControllerProvider),
        ),
        data: (scans) => _ScansContent(scans: scans),
      ),
    );
  }
}

class _ScansContent extends ConsumerStatefulWidget {
  const _ScansContent({required this.scans});

  final List<BusinessCardScan> scans;

  @override
  ConsumerState<_ScansContent> createState() => _ScansContentState();
}

class _ScansContentState extends ConsumerState<_ScansContent> {
  late final TextEditingController _searchController;
  final Set<String> _selectedScanIds = <String>{};
  bool _selectionMode = false;
  String _searchQuery = '';

  bool get _isSelectionMode => _selectionMode;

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
    final theme = Theme.of(context);
    final bottomInset = kardoFabContentInset(context);
    final filteredScans = scans.where(_matchesSearch).toList();
    final allVisibleSelected =
        filteredScans.isNotEmpty &&
        filteredScans.every((scan) => _selectedScanIds.contains(scan.id));

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset),
      children: [
        Text(
          _isSelectionMode
              ? (_selectedScanIds.isEmpty
                    ? 'Select cards'
                    : '${_selectedScanIds.length} selected')
              : 'Scans',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          _isSelectionMode
              ? 'Tap cards to keep them, or delete the selected ones.'
              : 'Scan a card with your camera or pick one from your photos.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: context.kardoColors.mutedText),
        ),
        const SizedBox(height: 12),
        if (_isSelectionMode)
          _SelectionActions(
            selectedCount: _selectedScanIds.length,
            allVisibleSelected: allVisibleSelected,
            canSelectVisible: filteredScans.isNotEmpty,
            onDeleteSelected: () => _deleteSelected(context),
            onSelectVisible: () => _selectVisible(filteredScans),
            onClearSelection: _clearSelection,
          )
        else
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _startCapture(context),
                  icon: const Icon(KardoIcons.camera),
                  label: const Text('Use camera'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _importFromGallery(context),
                  icon: const Icon(KardoIcons.photo),
                  label: const Text('Import image'),
                ),
              ),
            ],
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Container(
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
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search cards',
                          hintStyle: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: context.kardoColors.mutedText),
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
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () {
                if (_isSelectionMode) {
                  _clearSelection();
                  return;
                }
                setState(() => _selectionMode = true);
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isSelectionMode
                      ? theme.colorScheme.primary.withValues(alpha: 0.08)
                      : theme.cardColor,
                  border: Border.all(
                    color: _isSelectionMode
                        ? theme.colorScheme.primary
                        : theme.dividerColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(
                  _isSelectionMode
                      ? KardoIcons.close
                      : HeroiconsOutline.adjustmentsHorizontal,
                  size: 22,
                  color: _isSelectionMode
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (scans.isEmpty)
          const KardoEmptyState(
            icon: KardoIcons.card,
            title: 'No cards yet',
            message: 'Use the camera or choose a photo to add your first card.',
          )
        else if (filteredScans.isEmpty)
          const KardoEmptyState(
            icon: KardoIcons.search,
            title: 'No matching cards',
            message: 'Try a different name, company, phone number, or email.',
          )
        else
          for (final scan in filteredScans)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildScanListItem(context, scan),
            ),
      ],
    );
  }

  bool _matchesSearch(BusinessCardScan scan) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return true;
    }

    final haystack = <String>[
      scan.contact.fullName,
      scan.contact.company,
      scan.contact.jobTitle,
      scan.contact.primaryEmail,
      scan.contact.primaryPhone,
      scan.contact.website,
    ].join(' ').toLowerCase();

    return haystack.contains(query);
  }

  Widget _buildScanListItem(BuildContext context, BusinessCardScan scan) {
    final dismissibleCard = Dismissible(
      key: ValueKey('scan-${scan.id}'),
      direction: _isSelectionMode
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: const _DeleteSwipeBackground(),
      confirmDismiss: (_) => _deleteSingleScan(context, scan, swiped: true),
      child: _ScanListCard(
        scan: scan,
        selected: _selectedScanIds.contains(scan.id),
        selectionMode: _isSelectionMode,
        onTap: () {
          if (_isSelectionMode) {
            _toggleSelection(scan.id);
            return;
          }
          context.push('/scan/${scan.id}');
        },
        onLongPress: () => _toggleSelection(scan.id, forceSelect: true),
      ),
    );

    return dismissibleCard;
  }

  void _toggleSelection(String id, {bool forceSelect = false}) {
    setState(() {
      _selectionMode = true;
      if (forceSelect) {
        _selectedScanIds.add(id);
        return;
      }

      if (_selectedScanIds.contains(id)) {
        _selectedScanIds.remove(id);
        if (_selectedScanIds.isEmpty) {
          _selectionMode = false;
        }
      } else {
        _selectedScanIds.add(id);
      }
    });
  }

  void _selectVisible(List<BusinessCardScan> scans) {
    setState(() {
      _selectionMode = true;
      for (final scan in scans) {
        _selectedScanIds.add(scan.id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedScanIds.clear();
      _selectionMode = false;
    });
  }

  Future<bool> _deleteSingleScan(
    BuildContext context,
    BusinessCardScan scan, {
    bool swiped = false,
  }) async {
    try {
      await ref.read(scansControllerProvider.notifier).deleteScan(scan.id);
      if (!context.mounted) {
        return false;
      }

      setState(() => _selectedScanIds.remove(scan.id));
      if (_selectedScanIds.isEmpty) {
        _selectionMode = false;
      }
      showKardoSnackBar(
        context,
        message: swiped ? 'Card deleted.' : 'Card removed.',
        tone: KardoSnackbarTone.success,
      );
      return true;
    } catch (_) {
      if (!context.mounted) {
        return false;
      }

      showKardoSnackBar(
        context,
        message: 'That card could not be removed right now.',
        tone: KardoSnackbarTone.error,
      );
      return false;
    }
  }

  Future<void> _deleteSelected(BuildContext context) async {
    if (_selectedScanIds.isEmpty) {
      return;
    }

    final count = _selectedScanIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            count == 1 ? 'Delete this card?' : 'Delete $count cards?',
          ),
          content: Text(
            count == 1
                ? 'This card will be removed from your saved scans.'
                : 'These cards will be removed from your saved scans.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await ref
          .read(scansControllerProvider.notifier)
          .deleteScans(_selectedScanIds);
      if (!context.mounted) {
        return;
      }

      setState(_selectedScanIds.clear);
      _selectionMode = false;
      showKardoSnackBar(
        context,
        message: count == 1 ? 'Card removed.' : '$count cards removed.',
        tone: KardoSnackbarTone.success,
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Those cards could not be removed right now.',
        tone: KardoSnackbarTone.error,
      );
    }
  }

  Future<void> _startCapture(BuildContext context) async {
    final permissionResult = await ref
        .read(cameraPermissionServiceProvider)
        .ensureCameraAccess();
    if (!context.mounted) {
      return;
    }

    switch (permissionResult) {
      case CameraPermissionResult.granted:
        break;
      case CameraPermissionResult.denied:
        showKardoSnackBar(
          context,
          title: 'Camera Access Needed',
          message: 'Allow Camera access so you can scan a business card.',
          tone: KardoSnackbarTone.warning,
        );
        return;
      case CameraPermissionResult.restricted:
        await _showCameraSettingsDialog(context, restricted: true);
        return;
      case CameraPermissionResult.settingsRequired:
        await _showCameraSettingsDialog(context);
        return;
    }

    try {
      final scan = await ref
          .read(scansControllerProvider.notifier)
          .captureCard();
      if (!context.mounted) {
        return;
      }

      _showResultSnackbar(context, scan);
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeCardImagePickError(error, CardImageSource.camera),
        tone: KardoSnackbarTone.error,
      );
    }
  }

  Future<void> _showCameraSettingsDialog(
    BuildContext context, {
    bool restricted = false,
  }) async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            restricted
                ? 'Camera access is restricted'
                : 'Turn on camera access',
          ),
          content: Text(
            restricted
                ? 'Camera access is currently restricted on this device. Check Screen Time or device restrictions in Settings.'
                : 'Camera access is off for Kardo. Open Settings to turn it back on and keep scanning cards.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );

    if (openSettings != true || !context.mounted) {
      return;
    }

    final didOpenSettings = await ref
        .read(cameraPermissionServiceProvider)
        .openSettings();
    if (!context.mounted || didOpenSettings) {
      return;
    }

    showKardoSnackBar(
      context,
      title: 'Could Not Open Settings',
      message: 'Open Settings manually and turn on Camera access for Kardo.',
      tone: KardoSnackbarTone.error,
    );
  }

  Future<void> _importFromGallery(BuildContext context) async {
    final permissionResult = await ref
        .read(photoLibraryPermissionServiceProvider)
        .ensurePhotoLibraryAccess();
    if (!context.mounted) {
      return;
    }

    switch (permissionResult) {
      case PhotoLibraryPermissionResult.granted:
        break;
      case PhotoLibraryPermissionResult.denied:
        showKardoSnackBar(
          context,
          title: 'Photos Access Needed',
          message:
              'Allow Photos access so you can import a business card image.',
          tone: KardoSnackbarTone.warning,
        );
        return;
      case PhotoLibraryPermissionResult.restricted:
        await _showPhotoSettingsDialog(context, restricted: true);
        return;
      case PhotoLibraryPermissionResult.settingsRequired:
        await _showPhotoSettingsDialog(context);
        return;
    }

    try {
      final scan = await ref
          .read(scansControllerProvider.notifier)
          .importFromGallery();
      if (!context.mounted) {
        return;
      }

      _showResultSnackbar(context, scan);
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeCardImagePickError(error, CardImageSource.gallery),
        tone: KardoSnackbarTone.error,
      );
    }
  }

  Future<void> _showPhotoSettingsDialog(
    BuildContext context, {
    bool restricted = false,
  }) async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            restricted
                ? 'Photos access is restricted'
                : 'Turn on Photos access',
          ),
          content: Text(
            restricted
                ? 'Photos access is currently restricted on this device. Check Screen Time or device restrictions in Settings.'
                : 'Photos access is off for Kardo. Open Settings to turn it back on and import card images again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );

    if (openSettings != true || !context.mounted) {
      return;
    }

    final didOpenSettings = await ref
        .read(photoLibraryPermissionServiceProvider)
        .openSettings();
    if (!context.mounted || didOpenSettings) {
      return;
    }

    showKardoSnackBar(
      context,
      title: 'Could Not Open Settings',
      message: 'Open Settings manually and turn on Photos access for Kardo.',
      tone: KardoSnackbarTone.error,
    );
  }

  void _showResultSnackbar(BuildContext context, BusinessCardScan? scan) {
    if (scan == null) {
      showKardoSnackBar(
        context,
        message: 'No photo was selected.',
        tone: KardoSnackbarTone.info,
      );
      return;
    }

    context.push('/scan/${scan.id}');
    showKardoSnackBar(
      context,
      message: 'Card added. You can check the details now.',
      tone: KardoSnackbarTone.success,
    );
  }
}

class _SelectionActions extends StatelessWidget {
  const _SelectionActions({
    required this.selectedCount,
    required this.allVisibleSelected,
    required this.canSelectVisible,
    required this.onDeleteSelected,
    required this.onSelectVisible,
    required this.onClearSelection,
  });

  final int selectedCount;
  final bool allVisibleSelected;
  final bool canSelectVisible;
  final VoidCallback onDeleteSelected;
  final VoidCallback onSelectVisible;
  final VoidCallback onClearSelection;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: selectedCount == 0 ? null : onDeleteSelected,
          icon: const Icon(HeroiconsOutline.trash, color: Colors.white),
          label: Text(
            selectedCount == 1 ? 'Delete card' : 'Delete $selectedCount',
          ),
        ),
        OutlinedButton(
          onPressed: canSelectVisible && !allVisibleSelected
              ? onSelectVisible
              : null,
          child: Text(allVisibleSelected ? 'Shown selected' : 'Select shown'),
        ),
        TextButton(onPressed: onClearSelection, child: const Text('Cancel')),
      ],
    );
  }
}

class _DeleteSwipeBackground extends StatelessWidget {
  const _DeleteSwipeBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFF5A5F),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: const Align(
        alignment: Alignment.centerRight,
        child: Icon(HeroiconsOutline.trash, color: Colors.white, size: 22),
      ),
    );
  }
}

class _ScanListCard extends StatelessWidget {
  const _ScanListCard({
    required this.scan,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  final BusinessCardScan scan;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;
    final title = scan.contact.fullName.trim().isEmpty
        ? 'New card'
        : scan.contact.fullName.trim();
    final subtitle = _buildSubtitle(scan);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected
              ? theme.colorScheme.primary
              : theme.dividerColor.withValues(alpha: 0.25),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatRelativeScanTime(scan.createdAt),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              if (selectionMode) ...[
                const SizedBox(width: 12),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected
                      ? theme.colorScheme.primary
                      : colors.mutedText.withValues(alpha: 0.65),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _buildSubtitle(BusinessCardScan scan) {
    final company = scan.contact.company.trim();
    final email = scan.contact.primaryEmail.trim();

    if (company.isEmpty && email.isEmpty) {
      return 'Open this card to fill in the details.';
    }
    if (company.isEmpty) {
      return email;
    }
    if (email.isEmpty) {
      return company;
    }
    return '$company • $email';
  }
}

class _ScansSkeleton extends StatelessWidget {
  const _ScansSkeleton();

  @override
  Widget build(BuildContext context) {
    final bottomInset = kardoFabContentInset(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset),
      children: [
        const KardoSkeletonBox(height: 34, width: 110, radius: 14),
        const SizedBox(height: 6),
        const KardoSkeletonBox(height: 16, width: double.infinity),
        const SizedBox(height: 6),
        const KardoSkeletonBox(height: 16, width: 260),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(child: KardoSkeletonBox(height: 48)),
            SizedBox(width: 8),
            Expanded(child: KardoSkeletonBox(height: 48)),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < 4; i++) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  KardoSkeletonBox(height: 20, width: 170),
                  SizedBox(height: 8),
                  KardoSkeletonBox(height: 16, width: 220),
                  SizedBox(height: 6),
                  KardoSkeletonBox(height: 14, width: 110),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
