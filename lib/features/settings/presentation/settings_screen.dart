import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heroicons_flutter/heroicons_flutter.dart';

import '../../../app/theme.dart';
import '../../../core/presentation/kardo_feedback.dart';
import '../../../core/presentation/kardo_layout.dart';
import '../application/ai_parsing_settings_controller.dart';
import '../data/secure_ai_parsing_settings_repository.dart';
import '../domain/ai_parsing_settings.dart';
import '../../scans/application/scans_controller.dart';
import '../../scans/services/ai_business_card_parser_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /* Google sync temporarily disabled.
  bool _isDisconnectingGoogle = false;
  */
  late final TextEditingController _aiApiKeyController;
  late final TextEditingController _aiModelController;
  bool _aiEnabled = false;
  bool _showAiApiKey = false;
  bool _isSavingAiSettings = false;
  bool _isTestingAiSettings = false;
  AiParsingProvider _aiProvider = AiParsingProvider.openai;
  String? _aiSettingsSignature;

  @override
  void initState() {
    super.initState();
    _aiApiKeyController = TextEditingController();
    _aiModelController = TextEditingController();
  }

  @override
  void dispose() {
    _aiApiKeyController.dispose();
    _aiModelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    /* Google sync temporarily disabled.
    final googleConfig = ref.watch(googleOAuthConfigProvider);
    final googleSyncAvailable = ref.watch(googleSyncAvailableProvider);
    */
    final aiSettingsAsync = ref.watch(aiParsingSettingsProvider);
    final colors = context.kardoColors;
    final bottomInset = kardoFabContentInset(context);

    final aiSettings = aiSettingsAsync.valueOrNull;
    if (aiSettings != null) {
      _syncAiForm(aiSettings);
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset),
        children: [
          Text(
            'Settings',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Manage optional AI card reading.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: colors.mutedText),
          ),
          const SizedBox(height: 14),
          _SectionDivider(),
          const SizedBox(height: 14),
          Text(
            'AI card reading',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colors.mutedText),
          ),
          const SizedBox(height: 12),
          _buildAiSettingsCard(context, aiSettingsAsync),
          const SizedBox(height: 14),
          /* Google sync temporarily disabled.
          _SectionDivider(),
          const SizedBox(height: 14),
          Row(
            children: [
              const _GoogleLogoIcon(size: 18),
              const SizedBox(width: 8),
              Text(
                'Google saving',
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: colors.mutedText),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(KardoIcons.key),
                  title: const Text('Google setup'),
                  subtitle: Text(
                    googleConfig.hasServerClientId
                        ? 'Added to this build'
                        : 'Not added to this build yet',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(KardoIcons.phone),
                  title: const Text('iPhone Google sign-in'),
                  subtitle: Text(
                    googleConfig.hasIosClientId
                        ? 'Added to this build'
                        : 'Not added to this build yet',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(KardoIcons.link),
                  title: const Text('iPhone return link'),
                  subtitle: Text(
                    googleConfig.hasIosReversedClientId
                        ? googleConfig.iosReversedClientId
                        : 'Not added to this build yet',
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(KardoIcons.card),
                  title: Text('LinkedIn'),
                  subtitle: Text(
                    'Opens the LinkedIn profile from the card when available, otherwise a search.',
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(KardoIcons.privacy),
                  title: Text('Privacy'),
                  subtitle: Text(
                    'OCR stays on your device. AI parsing only sends text when enabled.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionDivider(),
          const SizedBox(height: 14),
          Card(
            color: colors.subtleSurface,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Before Google saving works',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '1. Create Google app details for Android, iPhone, and web.',
                  ),
                  const Text(
                    '2. Turn on Google Contacts access for that Google project.',
                  ),
                  const Text(
                    '3. Add your Google client IDs when building the app.',
                  ),
                  const SizedBox(height: 6),
                  if (googleConfig.hasIosReversedClientId) ...[
                    const Text(
                      '4. On iPhone, use this return link value:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(googleConfig.iosReversedClientId),
                  ] else
                    const Text(
                      '4. On iPhone, add the return link from your Google setup.',
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isDisconnectingGoogle || !googleSyncAvailable
                  ? null
                  : _disconnectGoogle,
              icon: _isDisconnectingGoogle
                  ? const KardoInlineSpinner(
                      size: 18,
                      strokeWidth: 2.8,
                    )
                  : const Icon(KardoIcons.refresh),
              label: const Text('Reconnect Google'),
            ),
          ),
          */
        ],
      ),
    );
  }

  /* Google sync temporarily disabled.
  Future<void> _disconnectGoogle() async {
    setState(() {
      _isDisconnectingGoogle = true;
    });

    try {
      await ref.read(scansControllerProvider.notifier).disconnectGoogleAuth();
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: 'Google was disconnected on this device.',
        tone: KardoSnackbarTone.success,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        message: describeDisconnectGoogleError(error),
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDisconnectingGoogle = false;
        });
      }
    }
  }
  */

  Widget _buildAiSettingsCard(
    BuildContext context,
    AsyncValue<AiParsingSettings> aiSettingsAsync,
  ) {
    final colors = context.kardoColors;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: aiSettingsAsync.when(
          data: (settings) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _aiEnabled,
                  onChanged: _isSavingAiSettings ? null : _toggleAiEnabled,
                  activeTrackColor: theme.colorScheme.primary,
                  activeThumbColor: Colors.white,
                  title: const Text('Improve card reading with AI'),
                  subtitle: Text(
                    'Photos stay on your device. AI only uses the text read from the card.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedText,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _AiProviderPicker(
                  provider: _aiProvider,
                  onTap: () => _showAiProviderSheet(context, settings),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _aiApiKeyController,
                  obscureText: !_showAiApiKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textCapitalization: TextCapitalization.none,
                  smartDashesType: SmartDashesType.disabled,
                  smartQuotesType: SmartQuotesType.disabled,
                  decoration: InputDecoration(
                    labelText: 'AI key',
                    hintText: 'Paste your ${_aiProvider.label} key',
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _showAiApiKey = !_showAiApiKey;
                        });
                      },
                      icon: Icon(
                        _showAiApiKey
                            ? HeroiconsOutline.eyeSlash
                            : HeroiconsOutline.eye,
                        color: colors.mutedText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSavingAiSettings ? null : _saveAiSettings,
                        child: _isSavingAiSettings
                            ? const KardoInlineSpinner(
                                size: 18,
                                strokeWidth: 2.8,
                                color: Colors.white,
                                trackColor: Color(0x4DFFFFFF),
                              )
                            : const Text('Save'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isTestingAiSettings
                            ? null
                            : _testAiSettings,
                        child: _isTestingAiSettings
                            ? const KardoInlineSpinner(
                                size: 18,
                                strokeWidth: 2.8,
                              )
                            : const Text('Test'),
                      ),
                    ),
                  ],
                ),
                if (_hasAnyAiSetup(settings)) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _clearAiSettings,
                      child: const Text('Remove key'),
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const SizedBox(
            height: 160,
            child: Center(child: KardoPanelSpinner()),
          ),
          error: (error, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI settings did not load',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'AI setup is not ready right now.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _syncAiForm(AiParsingSettings settings) {
    final signature = [
      settings.enabled,
      settings.provider.name,
      settings.apiKey,
      settings.model,
    ].join('|');
    if (_aiSettingsSignature == signature) {
      return;
    }

    _aiSettingsSignature = signature;
    _aiEnabled = settings.enabled;
    _aiProvider = settings.provider;
    _aiApiKeyController.text = settings.apiKey;
    _aiModelController.text = settings.model.isEmpty
        ? settings.provider.defaultModel
        : settings.model;
  }

  AiParsingSettings _currentAiSettings() {
    final model = _aiModelController.text.trim().isEmpty
        ? _aiProvider.defaultModel
        : _aiModelController.text.trim();

    return AiParsingSettings(
      enabled: _aiEnabled,
      provider: _aiProvider,
      apiKey: _aiApiKeyController.text.trim(),
      model: model,
    );
  }

  Future<void> _saveAiSettings() async {
    final settings = _currentAiSettings();
    if (settings.enabled && !settings.hasApiKey) {
      showKardoSnackBar(
        context,
        title: 'Add Your Key First',
        message: 'Paste your AI key before turning this on.',
        tone: KardoSnackbarTone.info,
      );
      return;
    }

    setState(() {
      _isSavingAiSettings = true;
    });

    try {
      await ref.read(aiParsingSettingsProvider.notifier).save(settings);
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        title: 'Saved',
        message: settings.isReady
            ? '${settings.provider.label} is ready for card reading.'
            : settings.hasApiKey
            ? '${settings.provider.label} key saved. Turn on AI whenever you want.'
            : 'AI is off.',
        tone: KardoSnackbarTone.success,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        title: 'Could Not Save',
        message: error is AiParsingSettingsStorageException
            ? error.message
            : 'AI setup could not be saved right now.',
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingAiSettings = false;
        });
      }
    }
  }

  Future<void> _toggleAiEnabled(bool value) async {
    if (value && _aiApiKeyController.text.trim().isEmpty) {
      showKardoSnackBar(
        context,
        title: 'Add Your Key First',
        message: 'Paste your AI key before turning this on.',
        tone: KardoSnackbarTone.info,
      );
      return;
    }

    final previousValue = _aiEnabled;
    setState(() {
      _aiEnabled = value;
      _isSavingAiSettings = true;
    });

    final settings = _currentAiSettings();

    try {
      await ref.read(aiParsingSettingsProvider.notifier).save(settings);
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        title: value ? 'AI Is On' : 'AI Is Off',
        message: value
            ? '${settings.provider.label} will be used when you read a card.'
            : 'Kardo will use the built-in card reader only.',
        tone: KardoSnackbarTone.success,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _aiEnabled = previousValue;
      });

      showKardoSnackBar(
        context,
        title: 'Could Not Update AI',
        message: error is AiParsingSettingsStorageException
            ? error.message
            : 'AI could not be updated right now.',
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingAiSettings = false;
        });
      }
    }
  }

  Future<void> _showAiProviderSheet(
    BuildContext context,
    AiParsingSettings settings,
  ) async {
    final selected = await showModalBottomSheet<AiParsingProvider>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colors = sheetContext.kardoColors;
        final bottomInset = MediaQuery.paddingOf(sheetContext).bottom;

        return SafeArea(
          top: false,
          bottom: false,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border(
                top: BorderSide(color: theme.dividerColor),
                left: BorderSide(color: theme.dividerColor),
                right: BorderSide(color: theme.dividerColor),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              math.max(16, bottomInset + 12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Choose AI service',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick the provider you want Kardo to use when reading cards.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
                const SizedBox(height: 14),
                for (final provider in AiParsingProvider.values) ...[
                  _AiProviderOption(
                    provider: provider,
                    selected: provider == _aiProvider,
                    onTap: () => Navigator.of(sheetContext).pop(provider),
                  ),
                  if (provider != AiParsingProvider.values.last)
                    const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || selected == _aiProvider || !mounted) {
      return;
    }

    setState(() {
      _aiProvider = selected;
      if (_aiModelController.text.trim().isEmpty ||
          _aiModelController.text.trim() == settings.provider.defaultModel) {
        _aiModelController.text = selected.defaultModel;
      }
    });
  }

  Future<void> _testAiSettings() async {
    final settings = _currentAiSettings().copyWith(enabled: true);
    if (!settings.hasApiKey) {
      showKardoSnackBar(
        context,
        title: 'Add Your Key First',
        message: 'Paste your AI key before testing.',
        tone: KardoSnackbarTone.info,
      );
      return;
    }

    setState(() {
      _isTestingAiSettings = true;
    });

    try {
      await ref.read(aiBusinessCardParserServiceProvider).verify(settings);
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        title: 'AI Is Ready',
        message: '${settings.provider.label} is working.',
        tone: KardoSnackbarTone.success,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        title: 'Could Not Test',
        message: error is AiBusinessCardParserException
            ? error.userMessage
            : 'Could not test AI right now. Try again.',
        tone: KardoSnackbarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isTestingAiSettings = false;
        });
      }
    }
  }

  Future<void> _clearAiSettings() async {
    final currentSettings = ref.read(aiParsingSettingsProvider).valueOrNull;
    if ((currentSettings == null || !currentSettings.hasApiKey) &&
        _aiApiKeyController.text.trim().isEmpty) {
      setState(() {
        _aiEnabled = false;
      });
      showKardoSnackBar(
        context,
        title: 'Nothing To Remove',
        message: 'There is no AI key saved yet.',
        tone: KardoSnackbarTone.info,
      );
      return;
    }

    try {
      await ref.read(aiParsingSettingsProvider.notifier).clear();
      if (!mounted) {
        return;
      }

      setState(() {
        _aiSettingsSignature = null;
        _aiEnabled = false;
        _aiApiKeyController.clear();
        _aiModelController.text = _aiProvider.defaultModel;
        _showAiApiKey = false;
      });

      showKardoSnackBar(
        context,
        title: 'Removed',
        message: 'AI key removed.',
        tone: KardoSnackbarTone.info,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showKardoSnackBar(
        context,
        title: 'Could Not Remove',
        message: error is AiParsingSettingsStorageException
            ? error.message
            : 'AI key could not be removed right now.',
        tone: KardoSnackbarTone.error,
      );
    }
  }

  bool _hasAnyAiSetup(AiParsingSettings settings) {
    return settings.hasApiKey ||
        _aiApiKeyController.text.trim().isNotEmpty ||
        settings.enabled;
  }
}

class _AiProviderPicker extends StatelessWidget {
  const _AiProviderPicker({required this.provider, required this.onTap});

  final AiParsingProvider provider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI service',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.mutedText),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                _AiProviderBadge(provider: provider),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        provider.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  HeroiconsOutline.chevronUpDown,
                  size: 18,
                  color: colors.mutedText,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AiProviderOption extends StatelessWidget {
  const _AiProviderOption({
    required this.provider,
    required this.selected,
    required this.onTap,
  });

  final AiParsingProvider provider;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? colors.subtleSurface : theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.dividerColor.withValues(alpha: 0.85),
          ),
        ),
        child: Row(
          children: [
            _AiProviderBadge(provider: provider),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    provider.subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    provider.defaultModel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? theme.colorScheme.primary
                    : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.dividerColor,
                ),
              ),
              child: selected
                  ? const Icon(
                      HeroiconsSolid.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _AiProviderBadge extends StatelessWidget {
  const _AiProviderBadge({required this.provider});

  final AiParsingProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      width: 36,
      height: 36,
      child: switch (provider) {
        AiParsingProvider.openai => ColorFiltered(
          colorFilter: ColorFilter.mode(
            isDark ? Colors.white : Colors.black,
            BlendMode.srcIn,
          ),
          child: Image.asset(
            'assets/images/openai_logo.png',
            fit: BoxFit.contain,
          ),
        ),
        AiParsingProvider.gemini => Image.asset(
          'assets/images/gemini_logo.png',
          fit: BoxFit.contain,
        ),
        AiParsingProvider.claude => Image.asset(
          'assets/images/claude_logo.png',
          fit: BoxFit.contain,
        ),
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

class _SectionDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shape = Theme.of(context).cardTheme.shape;
    final color = shape is RoundedRectangleBorder
        ? shape.side.color
        : Theme.of(context).dividerColor;

    return Container(height: 1, color: color);
  }
}
