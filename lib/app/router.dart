import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/dashboard/presentation/dashboard_shell.dart';
import '../features/dashboard/presentation/dashboard_tab_location.dart';
import '../features/scans/presentation/scan_merge_screen.dart';
import '../features/scans/presentation/scan_review_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) {
          return NoTransitionPage<void>(
            key: const ValueKey('dashboard_shell_page'),
            child: DashboardShell(
              initialIndex: DashboardTabLocation.indexFromState(state),
            ),
          );
        },
      ),
      GoRoute(
        path: '/scan/:scanId',
        builder: (context, state) {
          final scanId = state.pathParameters['scanId']!;
          return ScanReviewScreen(scanId: scanId);
        },
      ),
      GoRoute(
        path: '/scan/:primaryId/merge/:duplicateId',
        builder: (context, state) {
          final primaryId = state.pathParameters['primaryId']!;
          final duplicateId = state.pathParameters['duplicateId']!;
          return ScanMergeScreen(
            primaryId: primaryId,
            duplicateId: duplicateId,
          );
        },
      ),
    ],
  );
});
