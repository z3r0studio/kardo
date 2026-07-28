import 'dart:math' as math;

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'kardo_icons.dart';

enum KardoSnackbarTone { info, success, warning, error }

void showKardoSnackBar(
  BuildContext context, {
  required String message,
  KardoSnackbarTone tone = KardoSnackbarTone.info,
  String? title,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final theme = Theme.of(context);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        elevation: 0,
        dismissDirection: DismissDirection.horizontal,
        behavior: SnackBarBehavior.fixed,
        backgroundColor: Colors.transparent,
        padding: const EdgeInsets.only(top: 13, bottom: 8),
        content: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: AwesomeSnackbarContent(
            title: title ?? _snackBarTitleForTone(tone),
            message: message,
            color: _snackBarColorForTone(context, tone),
            contentType: _contentTypeForTone(tone),
            titleTextStyle: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
            messageTextStyle: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.96),
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ),
      snackBarAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 380),
        reverseDuration: Duration(milliseconds: 280),
      ),
    );
}

String _snackBarTitleForTone(KardoSnackbarTone tone) {
  switch (tone) {
    case KardoSnackbarTone.success:
      return 'Done';
    case KardoSnackbarTone.warning:
      return 'Heads Up';
    case KardoSnackbarTone.error:
      return 'Something Went Wrong';
    case KardoSnackbarTone.info:
      return 'Good To Know';
  }
}

ContentType _contentTypeForTone(KardoSnackbarTone tone) {
  switch (tone) {
    case KardoSnackbarTone.success:
      return ContentType.success;
    case KardoSnackbarTone.warning:
      return ContentType.warning;
    case KardoSnackbarTone.error:
      return ContentType.failure;
    case KardoSnackbarTone.info:
      return ContentType.help;
  }
}

Color _snackBarColorForTone(BuildContext context, KardoSnackbarTone tone) {
  final scheme = Theme.of(context).colorScheme;

  switch (tone) {
    case KardoSnackbarTone.success:
      return Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF143021)
          : const Color(0xFF156C43);
    case KardoSnackbarTone.warning:
      return Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF233454)
          : const Color(0xFF2F64FF);
    case KardoSnackbarTone.error:
      return Theme.of(context).brightness == Brightness.dark
          ? scheme.errorContainer
          : const Color(0xFFD74141);
    case KardoSnackbarTone.info:
      return Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF18253E)
          : const Color(0xFF315CDE);
  }
}

class KardoEmptyState extends StatelessWidget {
  const KardoEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.kardoColors;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 44 : 52,
              height: compact ? 44 : 52,
              decoration: BoxDecoration(
                color: colors.subtleSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
                size: compact ? 22 : 26,
              ),
            ),
            SizedBox(height: compact ? 10 : 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.mutedText),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class KardoErrorState extends StatelessWidget {
  const KardoErrorState({
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: KardoEmptyState(
          icon: KardoIcons.error,
          title: title,
          message: message,
          actionLabel: onRetry == null ? null : retryLabel,
          onAction: onRetry,
        ),
      ),
    );
  }
}

class KardoSkeletonBox extends StatelessWidget {
  const KardoSkeletonBox({
    required this.height,
    this.width,
    this.radius = 16,
    super.key,
  });

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.05);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class KardoInlineSpinner extends StatelessWidget {
  const KardoInlineSpinner({
    this.size = 18,
    this.strokeWidth = 3,
    this.color,
    this.trackColor,
    super.key,
  });

  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    return KardoSpinner(
      size: size,
      strokeWidth: strokeWidth,
      color: color,
      trackColor: trackColor,
    );
  }
}

class KardoPanelSpinner extends StatelessWidget {
  const KardoPanelSpinner({this.size = 54, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return KardoSpinner(
      size: size,
      strokeWidth: 8,
      showSurface: true,
      surfacePadding: EdgeInsets.all(size * 0.42),
      radius: 32,
    );
  }
}

class KardoSpinner extends StatefulWidget {
  const KardoSpinner({
    this.size = 18,
    this.strokeWidth = 3,
    this.color,
    this.trackColor,
    this.showSurface = false,
    this.surfacePadding = const EdgeInsets.all(0),
    this.radius = 20,
    super.key,
  });

  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final bool showSurface;
  final EdgeInsets surfacePadding;
  final double radius;

  @override
  State<KardoSpinner> createState() => _KardoSpinnerState();
}

class _KardoSpinnerState extends State<KardoSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kardoColors;
    final ring = SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: _controller.value * math.pi * 2,
            child: CustomPaint(
              painter: _KardoSpinnerPainter(
                color: widget.color ?? theme.colorScheme.primary,
                trackColor:
                    widget.trackColor ??
                    theme.colorScheme.primary.withValues(alpha: 0.12),
                strokeWidth: widget.strokeWidth,
              ),
            ),
          );
        },
      ),
    );

    if (!widget.showSurface) {
      return ring;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(widget.radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.22 : 0.06,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
        border: Border.all(
          color: colors.subtleSurface.withValues(
            alpha: theme.brightness == Brightness.dark ? 0.55 : 0.85,
          ),
        ),
      ),
      child: Padding(padding: widget.surfacePadding, child: ring),
    );
  }
}

class _KardoSpinnerPainter extends CustomPainter {
  const _KardoSpinnerPainter({
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.shortestSide - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.92,
      math.pi * 1.36,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _KardoSpinnerPainter oldDelegate) {
    return color != oldDelegate.color ||
        trackColor != oldDelegate.trackColor ||
        strokeWidth != oldDelegate.strokeWidth;
  }
}
