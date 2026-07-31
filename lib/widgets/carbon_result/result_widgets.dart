import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/widgets/carbon_result/footprint_verdict.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Shared building blocks for the carbon-result experience. One
/// implementation serves both the authenticated result page and the guest
/// result page (M12/D6) — they differ only in data source and CTAs.

/// Glass-style icon button used in the result header.
class ResultGlassButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool loading;

  const ResultGlassButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.white : Colors.black;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Ink(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: baseColor.withValues(alpha: isDark ? 0.08 : 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: baseColor.withValues(alpha: isDark ? 0.12 : 0.08),
                width: 1.5,
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          context.eco.accent,
                        ),
                      ),
                    )
                  : Icon(
                      icon,
                      color: onPressed == null
                          ? baseColor.withValues(alpha: 0.35)
                          : baseColor.withValues(alpha: 0.85),
                      size: 22,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated radial gradient + floating leaves behind the result content.
class ResultBackground extends StatelessWidget {
  final Animation<double> animation;
  final Color footprintColor;

  const ResultBackground({
    super.key,
    required this.animation,
    required this.footprintColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final eco = context.eco;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(
                    math.sin(t * math.pi * 2) * 0.5,
                    math.cos(t * math.pi * 2) * 0.3 - 0.3,
                  ),
                  radius: 1.8,
                  colors: [
                    footprintColor.withAlpha(
                        (30 + 20 * math.sin(t * math.pi * 4)).round()),
                    eco.accent.withAlpha(
                        (15 + 10 * math.sin(t * math.pi * 2)).round()),
                    eco.background,
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
            CustomPaint(
              painter: _FloatingLeavesPainter(
                animationValue: t,
                isDark: isDark,
                accentColor: eco.accent,
                footprintColor: footprintColor,
              ),
              size: Size.infinite,
            ),
          ],
        );
      },
    );
  }
}

/// Header row: optional leading button, kicker + title, share button.
class ResultHeader extends StatelessWidget {
  final String kicker;
  final String title;
  final Widget? leading;
  final bool sharing;
  final VoidCallback? onShare;

  const ResultHeader({
    super.key,
    required this.kicker,
    required this.title,
    this.leading,
    required this.sharing,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kicker,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: eco.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: eco.textBody,
                  ),
                ),
              ],
            ),
          ),
          ResultGlassButton(
            icon: Icons.ios_share_rounded,
            semanticLabel: 'Share your result',
            onPressed: sharing ? null : onShare,
            loading: sharing,
          ),
        ],
      ),
    );
  }
}

/// Category breakdown card. Pass per-category kg; zero/absent categories are
/// still listed so the story stays complete, and a fully-empty breakdown
/// renders an honest "not available" note instead of fabricated percentages.
class ResultBreakdownSection extends StatelessWidget {
  final double? electricity;
  final double? homeFuels;
  final double? transport;
  final double? flights;
  final double? food;
  final double? lifestyle;

  const ResultBreakdownSection({
    super.key,
    this.electricity,
    this.homeFuels,
    this.transport,
    this.flights,
    this.food,
    this.lifestyle,
  });

  bool get _hasAny =>
      electricity != null ||
      homeFuels != null ||
      transport != null ||
      flights != null ||
      food != null ||
      lifestyle != null;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final eco = context.eco;
    final baseColor = isDark ? Colors.white : Colors.black;

    final values = <double>[
      electricity ?? 0.0,
      homeFuels ?? 0.0,
      transport ?? 0.0,
      flights ?? 0.0,
      food ?? 0.0,
      lifestyle ?? 0.0,
    ];
    final total = values.fold(0.0, (a, b) => a + b);

    final shellDecoration = BoxDecoration(
      color: baseColor.withValues(alpha: isDark ? 0.04 : 0.03),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: baseColor.withValues(alpha: isDark ? 0.08 : 0.06),
      ),
    );

    if (!_hasAny || total <= 0) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: shellDecoration,
        child: Row(
          children: [
            Icon(Icons.pie_chart_outline_rounded,
                color: eco.textBody.withValues(alpha: 0.4), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Category breakdown isn\'t available for this result.',
                style: TextStyle(
                  fontSize: 13,
                  color: eco.textBody.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Integer percentages that always sum to 100 (largest bucket absorbs the
    // rounding remainder).
    final percents = values.map((v) => ((v / total) * 100).round()).toList();
    final sum = percents.fold(0, (a, b) => a + b);
    if (sum != 100) {
      final maxIndex =
          percents.indexOf(percents.reduce((a, b) => a > b ? a : b));
      percents[maxIndex] += 100 - sum;
    }

    const labels = [
      'Electricity',
      'Home Fuels',
      'Transport',
      'Flights',
      'Food',
      'Lifestyle',
    ];
    const icons = [
      Icons.bolt_rounded,
      Icons.local_fire_department_rounded,
      Icons.directions_car_rounded,
      Icons.flight_rounded,
      Icons.restaurant_rounded,
      Icons.devices_rounded,
    ];
    final colors = [
      EcoCategoryColors.electricity,
      EcoCategoryColors.homeFuels,
      EcoCategoryColors.transport,
      EcoCategoryColors.flights,
      EcoCategoryColors.food,
      EcoCategoryColors.lifestyle,
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: shellDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: eco.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.pie_chart_rounded,
                  color: eco.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'What Makes Up Your Footprint',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: eco.textBody,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (int i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _BreakdownItem(
              icon: icons[i],
              label: labels[i],
              kg: values[i],
              percentage: percents[i],
              color: colors[i],
            ),
          ],
        ],
      ),
    );
  }
}

class _BreakdownItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final double kg;
  final int percentage;
  final Color color;

  const _BreakdownItem({
    required this.icon,
    required this.label,
    required this.kg,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = context.eco.textBody;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textColor.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    '${kg.toStringAsFixed(1)} kg · $percentage%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor:
                      (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Accent-tinted info card (next steps / save-your-results pitch).
class ResultInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const ResultInfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final eco = context.eco;
    final baseColor = isDark ? Colors.white : Colors.black;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            eco.accent.withValues(alpha: isDark ? 0.12 : 0.08),
            baseColor.withValues(alpha: isDark ? 0.04 : 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: eco.accent.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: eco.accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: eco.accent.withValues(alpha: 0.20),
                  blurRadius: 12,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Icon(icon, color: eco.accent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: eco.textBody,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: eco.textBody.withValues(alpha: 0.65),
                    height: 1.3,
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

/// Honest empty state for an invalid/missing result (replaces the old
/// fabricated 30.0 kg).
class ResultInvalidState extends StatelessWidget {
  final String message;
  final String ctaLabel;
  final VoidCallback onPressed;

  const ResultInvalidState({
    super.key,
    required this.message,
    required this.ctaLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Scaffold(
      backgroundColor: eco.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.calculate_outlined,
                  size: 56, color: eco.textBody.withValues(alpha: 0.4)),
              const SizedBox(height: 20),
              Text(
                "We couldn't calculate your footprint",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: eco.textBody,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: eco.textBody.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    onPressed();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: eco.accent,
                    foregroundColor: eco.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    ctaLabel,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders the share card to a PNG and opens the system share sheet.
/// Both result pages share this verbatim.
Future<void> shareResultCard({
  required BuildContext context,
  required GlobalKey boundaryKey,
  required AnimationController countController,
  required double value,
  required FootprintVerdict verdict,
}) async {
  HapticFeedback.mediumImpact();
  final pixelRatio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);

  try {
    if (countController.status != AnimationStatus.completed) {
      countController.value = 1.0;
    }
    await WidgetsBinding.instance.endOfFrame;
    await Future.delayed(const Duration(milliseconds: 100));

    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Share card boundary not found');
    }

    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw StateError('Failed to encode share image');
    }

    final file = XFile.fromData(
      byteData.buffer.asUint8List(),
      mimeType: 'image/png',
      name: 'ecocue-carbon-footprint.png',
    );

    if (!context.mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;

    await Share.shareXFiles(
      [file],
      text:
          '${verdict.emoji} My carbon footprint is ${value.toStringAsFixed(1)} kg CO₂e/day, rated "${verdict.label}"!\n\nTrack yours with EcoCue now!\n\nDownload & Explore: https://linktr.ee/EcoCue',
      subject: 'My EcoCue Carbon Footprint Results',
      sharePositionOrigin: sharePositionOrigin,
    );
  } catch (e) {
    if (!context.mounted) return;
    AppSnackBar.error(context, 'Couldn\'t share right now. Please try again.');
  }
}

class _FloatingLeavesPainter extends CustomPainter {
  final double animationValue;
  final bool isDark;
  final Color accentColor;
  final Color footprintColor;

  _FloatingLeavesPainter({
    required this.animationValue,
    required this.isDark,
    required this.accentColor,
    required this.footprintColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);

    for (int i = 0; i < 12; i++) {
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      final leafSize = 8 + random.nextDouble() * 12;
      final speed = 0.3 + random.nextDouble() * 0.5;
      final wobble = math.sin((animationValue + i * 0.15) * 2 * math.pi) * 25;
      final rotation =
          animationValue * math.pi * 2 * (0.5 + random.nextDouble());

      final x = baseX + wobble;
      final y = (baseY + animationValue * size.height * speed) %
          (size.height + 50);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);

      final leafPaint = Paint()
        ..color = accentColor.withValues(
            alpha: (isDark ? 0.25 : 0.18) + random.nextDouble() * 0.08);

      final path = Path()
        ..moveTo(0, -leafSize / 2)
        ..quadraticBezierTo(leafSize / 3, -leafSize / 4, leafSize / 4, 0)
        ..quadraticBezierTo(leafSize / 3, leafSize / 4, 0, leafSize / 2)
        ..quadraticBezierTo(-leafSize / 3, leafSize / 4, -leafSize / 4, 0)
        ..quadraticBezierTo(-leafSize / 3, -leafSize / 4, 0, -leafSize / 2);

      canvas.drawPath(path, leafPaint);
      canvas.restore();
    }

    for (int i = 0; i < 5; i++) {
      final orbX = random.nextDouble() * size.width;
      final orbY = random.nextDouble() * size.height * 0.7;
      final orbSize = 60 + random.nextDouble() * 80;
      final phase = (animationValue + i * 0.2) * 2 * math.pi;
      final opacity = 0.03 + math.sin(phase).abs() * 0.04;

      final orbPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            footprintColor.withValues(alpha: opacity),
            footprintColor.withValues(alpha: 0),
          ],
        ).createShader(
            Rect.fromCircle(center: Offset(orbX, orbY), radius: orbSize));

      canvas.drawCircle(Offset(orbX, orbY), orbSize, orbPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingLeavesPainter oldDelegate) =>
      animationValue != oldDelegate.animationValue;
}
