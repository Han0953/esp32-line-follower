import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class RobotEmblem extends StatelessWidget {
  const RobotEmblem({
    super.key,
    required this.size,
    this.ringSweep = 1.0,
    this.dotScale = 1.0,
  });

  final double size;
  final double ringSweep;
  final double dotScale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EmblemPainter(
          ringSweep: ringSweep,
          dotScale: dotScale,
        ),
      ),
    );
  }
}

class IntroSplash extends StatefulWidget {
  const IntroSplash({
    super.key,
    required this.targetLogoKey,
    required this.onMorphStart,
    required this.onCompleted,
  });

  final GlobalKey targetLogoKey;
  final VoidCallback onMorphStart;
  final VoidCallback onCompleted;

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash>
    with SingleTickerProviderStateMixin {
  static const double _introLogoSize = 76.0;

  late final AnimationController _controller;
  final GlobalKey _overlayKey = GlobalKey();

  Rect? _targetRect;
  bool _morphNotified = false;
  bool _completedNotified = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1180),
    );
    _controller.addListener(_onTick);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completedNotified) {
        _completedNotified = true;
        widget.onCompleted();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureTargetLogo();
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  void _onTick() {
    if (!_morphNotified && _controller.value >= 0.54) {
      _morphNotified = true;
      _measureTargetLogo();
      widget.onMorphStart();
    }
  }

  void _measureTargetLogo() {
    final targetCtx = widget.targetLogoKey.currentContext;
    final overlayCtx = _overlayKey.currentContext;
    if (targetCtx == null || overlayCtx == null) return;

    final targetBox = targetCtx.findRenderObject() as RenderBox?;
    final overlayBox = overlayCtx.findRenderObject() as RenderBox?;
    if (targetBox == null ||
        overlayBox == null ||
        !targetBox.hasSize ||
        !overlayBox.hasSize) {
      return;
    }

    final globalTopLeft = targetBox.localToGlobal(Offset.zero);
    final localTopLeft = overlayBox.globalToLocal(globalTopLeft);
    _targetRect = localTopLeft & targetBox.size;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      key: _overlayKey,
      builder: (context, constraints) {
        final size = constraints.biggest;
        final centerLogoRect = Rect.fromCenter(
          center: Offset(size.width * 0.5, size.height * 0.5 - 24),
          width: _introLogoSize,
          height: _introLogoSize,
        );

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;

            final boxCurve = AppMotion.easeOut.transform(
              (t / 0.24).clamp(0.0, 1.0),
            );
            final ringCurve = AppMotion.easeInOut.transform(
              ((t - 0.10) / 0.34).clamp(0.0, 1.0),
            );
            final dotCurve = AppMotion.easeOut.transform(
              ((t - 0.22) / 0.24).clamp(0.0, 1.0),
            );

            final textEnter = AppMotion.easeOut.transform(
              ((t - 0.24) / 0.26).clamp(0.0, 1.0),
            );
            final textExit = AppMotion.easeOut.transform(
              ((t - 0.50) / 0.16).clamp(0.0, 1.0),
            );
            final textOpacity = (textEnter * (1.0 - textExit)).clamp(0.0, 1.0);
            final textDy = reduceMotion
                ? 0.0
                : ((1.0 - textEnter) * 10.0) - (textExit * 6.0);

            // Flight morph: 0.54..0.96 glides logo cleanly into the Home badge slot.
            final rawFlight = ((t - 0.54) / 0.42).clamp(0.0, 1.0);
            final flightCurve = AppMotion.easeInOut.transform(rawFlight);
            final backdropOpacity =
                1.0 - AppMotion.easeOut.transform(((t - 0.54) / 0.36).clamp(0.0, 1.0));

            final target = _targetRect;
            final bool canMorph = !reduceMotion && target != null;
            final Rect liveRect = canMorph
                ? (Rect.lerp(centerLogoRect, target, flightCurve) ??
                    centerLogoRect)
                : centerLogoRect;

            final double logoOpacity = canMorph
                ? boxCurve
                : (boxCurve * backdropOpacity).clamp(0.0, 1.0);
            final double logoScale =
                reduceMotion ? 1.0 : (0.90 + 0.10 * boxCurve);
            final double shadowFactor =
                (1.0 - flightCurve).clamp(0.0, 1.0) * boxCurve;

            return Stack(
              fit: StackFit.expand,
              children: [
                if (backdropOpacity > 0.001)
                  Opacity(
                    opacity: backdropOpacity,
                    child: const ColoredBox(color: AppColors.bgChassis),
                  ),
                if (textOpacity > 0.001)
                  Positioned(
                    left: 24,
                    right: 24,
                    top: centerLogoRect.bottom + 18,
                    child: Transform.translate(
                      offset: Offset(0, textDy),
                      child: Opacity(
                        opacity: textOpacity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'LF CONTROLLER',
                              textAlign: TextAlign.center,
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
                              textAlign: TextAlign.center,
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
                  ),
                Positioned.fromRect(
                  rect: liveRect,
                  child: Opacity(
                    opacity: logoOpacity,
                    child: Transform.scale(
                      scale: logoScale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            liveRect.width * (14.0 / 64.0),
                          ),
                          boxShadow: shadowFactor > 0.01
                              ? [
                                  BoxShadow(
                                    color: AppColors.shadowInkMedium
                                        .withValues(alpha: 0.18 * shadowFactor),
                                    offset: Offset(0, 8 * shadowFactor),
                                    blurRadius: 20 * shadowFactor,
                                    spreadRadius: -4 * shadowFactor,
                                  ),
                                ]
                              : const [],
                        ),
                        child: RobotEmblem(
                          size: liveRect.width,
                          ringSweep: reduceMotion ? 1.0 : ringCurve,
                          dotScale: reduceMotion ? 1.0 : dotCurve,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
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
