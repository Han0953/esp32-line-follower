import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class IntroSplash extends StatefulWidget {
  const IntroSplash({
    super.key,
    required this.onCompleted,
  });

  final VoidCallback onCompleted;

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _notified = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1080),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_notified) {
        _notified = true;
        widget.onCompleted();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ColoredBox(
      color: AppColors.bgChassis,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;

          // Exit phase: 0.78..1.00 fades cleanly into Preflight.
          final exitProgress = ((t - 0.78) / 0.22).clamp(0.0, 1.0);
          final exitCurve = AppMotion.easeOut.transform(exitProgress);
          final containerOpacity = 1.0 - exitCurve;
          final containerScale = reduceMotion ? 1.0 : 1.0 + (0.02 * exitCurve);

          // Housing emblem enter: 0.00..0.30
          final boxCurve = AppMotion.easeOut.transform((t / 0.30).clamp(0.0, 1.0));
          // Ring arc sweep: 0.14..0.52
          final ringCurve =
              AppMotion.easeInOut.transform(((t - 0.14) / 0.38).clamp(0.0, 1.0));
          // Vermilion core pulse: 0.28..0.54
          final dotCurve =
              AppMotion.easeOut.transform(((t - 0.28) / 0.26).clamp(0.0, 1.0));
          // Title & technical subtitle rise: 0.32..0.64
          final textCurve =
              AppMotion.easeOut.transform(((t - 0.32) / 0.32).clamp(0.0, 1.0));

          return Opacity(
            opacity: containerOpacity,
            child: Transform.scale(
              scale: containerScale,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: reduceMotion ? 1.0 : 0.90 + (0.10 * boxCurve),
                      child: Opacity(
                        opacity: boxCurve,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.shadowInkMedium,
                                offset: Offset(0, 8),
                                blurRadius: 20,
                                spreadRadius: -4,
                              ),
                            ],
                          ),
                          child: CustomPaint(
                            painter: _EmblemPainter(
                              ringSweep: reduceMotion ? 1.0 : ringCurve,
                              dotScale: reduceMotion ? 1.0 : dotCurve,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Transform.translate(
                      offset: Offset(
                        0,
                        reduceMotion ? 0 : (1.0 - textCurve) * 10.0,
                      ),
                      child: Opacity(
                        opacity: textCurve,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'LF CONTROLLER',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.2,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'ESP32 // 2WD LINE FOLLOWER',
                              style: AppTextStyles.monoValue(
                                size: 11,
                                color: AppColors.inkSecondary,
                                weight: FontWeight.w600,
                              ).copyWith(letterSpacing: 1.0),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter({
    required this.ringSweep,
    required this.dotScale,
  });

  final double ringSweep;
  final double dotScale;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.width * (14.0 / 64.0)),
    );

    canvas.drawRRect(
      rrect,
      Paint()..color = AppColors.inkPrimary,
    );

    final center = Offset(size.width * 0.5, size.height * 0.5);
    final ringRadius = size.width * (16.0 / 64.0);
    final ringStroke = size.width * (6.0 / 64.0);

    if (ringSweep > 0.001) {
      final ringPaint = Paint()
        ..color = AppColors.surfaceElevated
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringStroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        -math.pi * 0.5,
        math.pi * 2.0 * ringSweep,
        false,
        ringPaint,
      );
    }

    if (dotScale > 0.001) {
      final dotRadius = size.width * (5.0 / 64.0) * (0.55 + 0.45 * dotScale);
      canvas.drawCircle(
        center,
        dotRadius,
        Paint()..color = AppColors.accentDanger.withValues(alpha: dotScale),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) {
    return oldDelegate.ringSweep != ringSweep ||
        oldDelegate.dotScale != dotScale;
  }
}
