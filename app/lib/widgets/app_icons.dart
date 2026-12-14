import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum AppIconName {
  wifi,
  battery,
  stop,
  auto,
  manual,
  arrowUp,
  arrowDown,
  arrowLeft,
  arrowRight,
  headlight,
  taillight,
  strobe,
  lights,
  sliders,
  chevronDown,
  rotatePhone,
  check,
  shield,
  maximize,
  minimize,
  info,
  edit,
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    this.size = 16,
    this.color,
    this.strokeWidth = 2.0,
  });

  final AppIconName name;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF16171A);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GeometricIconPainter(
          name: name,
          color: resolvedColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _GeometricIconPainter extends CustomPainter {
  const _GeometricIconPainter({
    required this.name,
    required this.color,
    required this.strokeWidth,
  });

  final AppIconName name;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, size.height / 24.0);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (name) {
      case AppIconName.wifi:
        _drawWifi(canvas, stroke, fill);
      case AppIconName.battery:
        _drawBattery(canvas, stroke);
      case AppIconName.stop:
        _drawStop(canvas, stroke, fill);
      case AppIconName.auto:
        _drawAuto(canvas, stroke, fill);
      case AppIconName.manual:
        _drawManual(canvas, stroke, fill);
      case AppIconName.arrowUp:
        canvas.drawLine(const Offset(12, 19), const Offset(12, 5), stroke);
        _drawPolyline(canvas, const [Offset(5, 12), Offset(12, 5), Offset(19, 12)], stroke);
      case AppIconName.arrowDown:
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), stroke);
        _drawPolyline(canvas, const [Offset(19, 12), Offset(12, 19), Offset(5, 12)], stroke);
      case AppIconName.arrowLeft:
        canvas.drawLine(const Offset(19, 12), const Offset(5, 12), stroke);
        _drawPolyline(canvas, const [Offset(12, 19), Offset(5, 12), Offset(12, 5)], stroke);
      case AppIconName.arrowRight:
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), stroke);
        _drawPolyline(canvas, const [Offset(12, 5), Offset(19, 12), Offset(12, 19)], stroke);
      case AppIconName.headlight:
        _drawHeadlight(canvas, stroke);
      case AppIconName.taillight:
        _drawTaillight(canvas, stroke);
      case AppIconName.strobe:
        _drawStrobe(canvas, stroke);
      case AppIconName.lights:
        _drawLights(canvas, stroke);
      case AppIconName.sliders:
        _drawSliders(canvas, stroke);
      case AppIconName.chevronDown:
        _drawPolyline(canvas, const [Offset(6, 9), Offset(12, 15), Offset(18, 9)], stroke);
      case AppIconName.rotatePhone:
        _drawRotatePhone(canvas, stroke, fill);
      case AppIconName.check:
        _drawPolyline(canvas, const [Offset(20, 6), Offset(9, 17), Offset(4, 12)], stroke);
      case AppIconName.shield:
        _drawShield(canvas, stroke);
      case AppIconName.maximize:
        _drawMaximize(canvas, stroke);
      case AppIconName.minimize:
        _drawMinimize(canvas, stroke);
      case AppIconName.info:
        canvas.drawCircle(const Offset(12, 12), 10, stroke);
        canvas.drawLine(const Offset(12, 16), const Offset(12, 12), stroke);
        canvas.drawCircle(const Offset(12, 8), 0.9, fill);
      case AppIconName.edit:
        _drawEdit(canvas, stroke);
    }

    canvas.restore();
  }

  void _drawPolyline(Canvas canvas, List<Offset> pts, Paint paint) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  void _drawWifi(Canvas canvas, Paint stroke, Paint fill) {
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(12, 20), radius: 14),
      -math.pi * 0.77,
      math.pi * 0.54,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(12, 20), radius: 9.5),
      -math.pi * 0.76,
      math.pi * 0.52,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(12, 20), radius: 5.2),
      -math.pi * 0.74,
      math.pi * 0.48,
      false,
      stroke,
    );
    canvas.drawCircle(const Offset(12, 20), 1.3, fill);
  }

  void _drawBattery(Canvas canvas, Paint stroke) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(2, 7, 16, 10), const Radius.circular(2)),
      stroke,
    );
    canvas.drawLine(const Offset(22, 10.5), const Offset(22, 13.5), stroke);
    canvas.drawLine(const Offset(6, 10), const Offset(6, 14), stroke);
    canvas.drawLine(const Offset(10, 10), const Offset(10, 14), stroke);
  }

  void _drawStop(Canvas canvas, Paint stroke, Paint fill) {
    final octagon = Path()
      ..moveTo(7.86, 2)
      ..lineTo(16.14, 2)
      ..lineTo(22, 7.86)
      ..lineTo(22, 16.14)
      ..lineTo(16.14, 22)
      ..lineTo(7.86, 22)
      ..lineTo(2, 16.14)
      ..lineTo(2, 7.86)
      ..close();
    canvas.drawPath(octagon, stroke);
    canvas.drawRect(const Rect.fromLTWH(9, 9, 6, 6), fill);
  }

  void _drawAuto(Canvas canvas, Paint stroke, Paint fill) {
    final curve = Path()
      ..moveTo(4, 19)
      ..cubicTo(4, 14, 20, 16, 20, 10)
      ..cubicTo(20, 4, 4, 6, 4, 2);
    canvas.drawPath(curve, stroke);
    canvas.drawCircle(const Offset(12, 11), 2.5, fill);
  }

  void _drawManual(Canvas canvas, Paint stroke, Paint fill) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(2, 6, 20, 12), const Radius.circular(3)),
      stroke,
    );
    canvas.drawLine(const Offset(6, 12), const Offset(10, 12), stroke);
    canvas.drawLine(const Offset(8, 10), const Offset(8, 14), stroke);
    canvas.drawCircle(const Offset(15.5, 13), 1.1, fill);
    canvas.drawCircle(const Offset(18, 11), 1.1, fill);
  }

  void _drawHeadlight(Canvas canvas, Paint stroke) {
    final lens = Path()
      ..moveTo(11, 6)
      ..lineTo(6, 6)
      ..arcToPoint(const Offset(6, 14), radius: const Radius.circular(4), clockwise: false)
      ..lineTo(11, 14)
      ..close();
    canvas.drawPath(lens, stroke);
    canvas.drawLine(const Offset(15, 7), const Offset(21, 7), stroke);
    canvas.drawLine(const Offset(15, 10), const Offset(22, 10), stroke);
    canvas.drawLine(const Offset(15, 13), const Offset(21, 13), stroke);
  }

  void _drawTaillight(Canvas canvas, Paint stroke) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(3, 6, 8, 8), const Radius.circular(2)),
      stroke,
    );
    canvas.drawLine(const Offset(15, 7), const Offset(20, 6), stroke);
    canvas.drawLine(const Offset(15, 10), const Offset(21, 10), stroke);
    canvas.drawLine(const Offset(15, 13), const Offset(20, 14), stroke);
  }

  void _drawStrobe(Canvas canvas, Paint stroke) {
    final dome = Path()
      ..moveTo(7, 18)
      ..lineTo(7, 13)
      ..arcToPoint(const Offset(17, 13), radius: const Radius.circular(5))
      ..lineTo(17, 18);
    canvas.drawPath(dome, stroke);
    canvas.drawLine(const Offset(5, 18), const Offset(19, 18), stroke);
    canvas.drawLine(const Offset(12, 3), const Offset(12, 5), stroke);
    canvas.drawLine(const Offset(4.9, 6.9), const Offset(6.3, 8.3), stroke);
    canvas.drawLine(const Offset(19.1, 6.9), const Offset(17.7, 8.3), stroke);
  }

  void _drawLights(Canvas canvas, Paint stroke) {
    canvas.drawCircle(const Offset(12, 12), 4, stroke);
    canvas.drawLine(const Offset(12, 2), const Offset(12, 4), stroke);
    canvas.drawLine(const Offset(12, 20), const Offset(12, 22), stroke);
    canvas.drawLine(const Offset(4.93, 4.93), const Offset(6.34, 6.34), stroke);
    canvas.drawLine(const Offset(17.66, 17.66), const Offset(19.07, 19.07), stroke);
    canvas.drawLine(const Offset(2, 12), const Offset(4, 12), stroke);
    canvas.drawLine(const Offset(20, 12), const Offset(22, 12), stroke);
    canvas.drawLine(const Offset(6.34, 17.66), const Offset(4.93, 19.07), stroke);
    canvas.drawLine(const Offset(19.07, 4.93), const Offset(17.66, 6.34), stroke);
  }

  void _drawSliders(Canvas canvas, Paint stroke) {
    canvas.drawLine(const Offset(4, 21), const Offset(4, 14), stroke);
    canvas.drawLine(const Offset(4, 10), const Offset(4, 3), stroke);
    canvas.drawLine(const Offset(12, 21), const Offset(12, 12), stroke);
    canvas.drawLine(const Offset(12, 8), const Offset(12, 3), stroke);
    canvas.drawLine(const Offset(20, 21), const Offset(20, 16), stroke);
    canvas.drawLine(const Offset(20, 12), const Offset(20, 3), stroke);
    canvas.drawLine(const Offset(2, 14), const Offset(6, 14), stroke);
    canvas.drawLine(const Offset(10, 8), const Offset(14, 8), stroke);
    canvas.drawLine(const Offset(18, 16), const Offset(22, 16), stroke);
  }

  void _drawRotatePhone(Canvas canvas, Paint stroke, Paint fill) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 2.5, 12, 19), const Radius.circular(2.5)),
      stroke,
    );
    canvas.drawLine(const Offset(10, 5.5), const Offset(14, 5.5), stroke);
    canvas.drawCircle(const Offset(12, 18.5), 1.0, fill);
  }

  void _drawShield(Canvas canvas, Paint stroke) {
    final shield = Path()
      ..moveTo(12, 22)
      ..cubicTo(12, 22, 20, 18, 20, 12)
      ..lineTo(20, 5)
      ..lineTo(12, 2)
      ..lineTo(4, 5)
      ..lineTo(4, 12)
      ..cubicTo(4, 18, 12, 22, 12, 22)
      ..close();
    canvas.drawPath(shield, stroke);
    _drawPolyline(canvas, const [Offset(9, 12), Offset(11, 14), Offset(15, 10)], stroke);
  }

  void _drawMaximize(Canvas canvas, Paint stroke) {
    _drawPolyline(canvas, const [Offset(8, 3), Offset(3, 3), Offset(3, 8)], stroke);
    _drawPolyline(canvas, const [Offset(16, 3), Offset(21, 3), Offset(21, 8)], stroke);
    _drawPolyline(canvas, const [Offset(3, 16), Offset(3, 21), Offset(8, 21)], stroke);
    _drawPolyline(canvas, const [Offset(21, 16), Offset(21, 21), Offset(16, 21)], stroke);
  }

  void _drawMinimize(Canvas canvas, Paint stroke) {
    _drawPolyline(canvas, const [Offset(8, 3), Offset(8, 8), Offset(3, 8)], stroke);
    _drawPolyline(canvas, const [Offset(21, 8), Offset(16, 8), Offset(16, 3)], stroke);
    _drawPolyline(canvas, const [Offset(3, 16), Offset(8, 16), Offset(8, 21)], stroke);
    _drawPolyline(canvas, const [Offset(16, 21), Offset(16, 16), Offset(21, 16)], stroke);
  }

  void _drawEdit(Canvas canvas, Paint stroke) {
    final pen = Path()
      ..moveTo(16.5, 3.5)
      ..lineTo(20.5, 7.5)
      ..lineTo(8, 20)
      ..lineTo(3, 21)
      ..lineTo(4, 16)
      ..close();
    canvas.drawPath(pen, stroke);
  }

  @override
  bool shouldRepaint(covariant _GeometricIconPainter oldDelegate) {
    return oldDelegate.name != name ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
