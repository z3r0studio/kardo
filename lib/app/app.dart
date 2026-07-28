import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'dart:async';

import 'router.dart';
import 'theme.dart';

class KardoApp extends ConsumerStatefulWidget {
  const KardoApp({super.key});

  @override
  ConsumerState<KardoApp> createState() => _KardoAppState();
}

class _KardoAppState extends ConsumerState<KardoApp> {
  static const _splashVisibleFor = Duration(milliseconds: 650);

  var _showStartupSplash = true;
  Timer? _startupSplashTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startupSplashTimer = Timer(_splashVisibleFor, () {
        if (!mounted) {
          return;
        }
        setState(() {
          _showStartupSplash = false;
        });
      });
    });
  }

  @override
  void dispose() {
    _startupSplashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Kardo',
      debugShowCheckedModeBanner: false,
      theme: buildLightAppTheme(),
      darkTheme: buildDarkAppTheme(),
      themeMode: ThemeMode.system,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            IgnorePointer(
              ignoring: !_showStartupSplash,
              child: AnimatedOpacity(
                opacity: _showStartupSplash ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                child: const _StartupSplashOverlay(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StartupSplashOverlay extends StatelessWidget {
  const _StartupSplashOverlay();

  @override
  Widget build(BuildContext context) {
    final colors = context.kardoColors;

    return ColoredBox(
      color: colors.splashBackground,
      child: Center(
        child: Image.asset(
          'assets/splashlogo/kardo_lightsplash.png',
          width: 200,
          height: 200,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
