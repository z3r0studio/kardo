import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:kardo_contact_scanner/app/app.dart';
import 'package:kardo_contact_scanner/features/scans/application/scans_controller.dart';
import 'package:kardo_contact_scanner/features/scans/domain/scan_repository.dart';
import 'package:kardo_contact_scanner/features/settings/application/ai_parsing_settings_controller.dart';
import 'package:kardo_contact_scanner/features/settings/data/ai_parsing_settings_repository.dart';
import 'package:kardo_contact_scanner/features/settings/domain/ai_parsing_settings.dart';

class _TestAiParsingSettingsRepository implements AiParsingSettingsRepository {
  AiParsingSettings _settings = const AiParsingSettings.disabled();

  @override
  Future<void> clear() async {
    _settings = const AiParsingSettings.disabled();
  }

  @override
  Future<AiParsingSettings> load() async {
    return _settings;
  }

  @override
  Future<void> save(AiParsingSettings settings) async {
    _settings = settings;
  }
}

void main() {
  testWidgets('fab menu switches between dashboard screens', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scanRepositoryProvider.overrideWithValue(InMemoryScanRepository()),
          aiParsingSettingsRepositoryProvider.overrideWithValue(
            _TestAiParsingSettingsRepository(),
          ),
        ],
        child: KardoApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('Kardo'), findsOneWidget);
    expect(find.text('Start with your first card'), findsOneWidget);
    expect(find.byKey(const ValueKey('dashboard_menu_fab')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dashboard_menu_fab')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('dashboard_action_1')));
    await tester.pumpAndSettle();

    expect(find.text('Scans'), findsOneWidget);
    expect(find.text('Use camera'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dashboard_menu_fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dashboard_action_2')));
    await tester.pumpAndSettle();

    expect(find.text('Contacts'), findsOneWidget);
    expect(
      find.text('Save checked cards to your phone and open LinkedIn.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('dashboard_menu_fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dashboard_action_3')));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(
      find.text('Manage optional AI card reading.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('dashboard_menu_fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dashboard_action_0')));
    await tester.pumpAndSettle();

    expect(find.text('Kardo'), findsOneWidget);
    expect(find.text('Start with your first card'), findsOneWidget);
  });
}
