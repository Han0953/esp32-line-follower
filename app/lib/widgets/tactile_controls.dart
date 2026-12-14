import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'app_icons.dart';

enum KeycapVariant { normal, active, ledOn, stopMode }

class RecessedWell extends StatelessWidget {
  const RecessedWell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(6),
    this.borderRadius = 8,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surfaceRecessed,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderKeycap, width: 1),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.12, 1.0],
          colors: [
            Color(0xFFDAD7CE),
            AppColors.surfaceRecessed,
            AppColors.surfaceRecessed,
          ],
        ),
      ),
      child: child,
    );
  }
}

class ElevatedPanel extends StatelessWidget {
  const ElevatedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(10),
    this.borderRadius = 10,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderHairline, width: 1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowInkSoft,
            offset: Offset(0, 1.5),
            blurRadius: 3,
          ),
        ],
      ),
      child: child,
    );
  }
}

class TactileKeycap extends StatefulWidget {
  const TactileKeycap({
    super.key,
    required this.child,
    this.onPressed,
    this.variant = KeycapVariant.normal,
    this.isPressedOverride,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    this.borderRadius = 6,
    this.minHeight,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final KeycapVariant variant;
  final bool? isPressedOverride;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double? minHeight;
  final bool haptic;

  @override
  State<TactileKeycap> createState() => _TactileKeycapState();
}

class _TactileKeycapState extends State<TactileKeycap> {
  bool _hovered = false;
  bool _localPressed = false;

  bool get _pressed => widget.isPressedOverride ?? _localPressed;

  Color _bgColor() {
    if (_pressed && widget.variant == KeycapVariant.normal) {
      return AppColors.surfacePressed;
    }
    switch (widget.variant) {
      case KeycapVariant.active:
        return AppColors.accentActive;
      case KeycapVariant.ledOn:
        return AppColors.accentOnline;
      case KeycapVariant.stopMode:
        return _hovered && !_pressed
            ? AppColors.accentDangerHover
            : AppColors.accentDanger;
      case KeycapVariant.normal:
        return _hovered ? AppColors.surfaceHover : AppColors.surfaceElevated;
    }
  }

  Color _borderColor() {
    switch (widget.variant) {
      case KeycapVariant.active:
        return AppColors.accentActiveBorder;
      case KeycapVariant.ledOn:
        return AppColors.accentOnlineBorder;
      case KeycapVariant.stopMode:
        return AppColors.accentDangerEdge;
      case KeycapVariant.normal:
        return _hovered ? AppColors.borderHover : AppColors.borderKeycap;
    }
  }

  Color _lipColor() {
    switch (widget.variant) {
      case KeycapVariant.active:
        return AppColors.accentActiveEdge;
      case KeycapVariant.ledOn:
        return AppColors.accentOnlineEdge;
      case KeycapVariant.stopMode:
        return AppColors.accentDangerEdge;
      case KeycapVariant.normal:
        return AppColors.borderKeycap;
    }
  }

  Color _fgColor() {
    return widget.variant == KeycapVariant.normal
        ? AppColors.inkPrimary
        : AppColors.surfaceElevated;
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onPressed != null;
    final pressed = _pressed;
    final fg = _fgColor();

    Widget surface = AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      curve: const Cubic(0.2, 0.0, 0.0, 1.0),
      transform: Matrix4.translationValues(0, pressed ? 2.0 : 0.0, 0),
      constraints: widget.minHeight != null
          ? BoxConstraints(minHeight: widget.minHeight!)
          : null,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: _bgColor(),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: _borderColor(), width: 1),
        boxShadow: pressed
            ? const []
            : [
                BoxShadow(
                  color: _lipColor(),
                  offset: const Offset(0, 2),
                  blurRadius: 0,
                ),
                const BoxShadow(
                  color: AppColors.shadowInkSoft,
                  offset: Offset(0, 3),
                  blurRadius: 5,
                ),
              ],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: fg),
        child: widget.child,
      ),
    );

    if (!interactive) {
      return surface;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _localPressed = true),
        onTapUp: (_) {
          setState(() => _localPressed = false);
          if (widget.haptic) {
            HapticFeedback.selectionClick();
          }
          widget.onPressed?.call();
        },
        onTapCancel: () => setState(() => _localPressed = false),
        child: surface,
      ),
    );
  }
}

class EmergencyStopButton extends StatefulWidget {
  const EmergencyStopButton({
    super.key,
    required this.isStopActive,
    required this.onPressed,
    this.compact = false,
  });

  final bool isStopActive;
  final VoidCallback onPressed;
  final bool compact;

  @override
  State<EmergencyStopButton> createState() => _EmergencyStopButtonState();
}

class _EmergencyStopButtonState extends State<EmergencyStopButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = _hovered && !_pressed
        ? AppColors.accentDangerHover
        : AppColors.accentDanger;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.heavyImpact();
          widget.onPressed();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          curve: const Cubic(0.2, 0.0, 0.0, 1.0),
          transform: Matrix4.translationValues(0, _pressed ? 2.0 : 0.0, 0),
          constraints: BoxConstraints(
            minWidth: widget.compact ? 76 : 92,
            minHeight: 34,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: widget.isStopActive
                  ? AppColors.inkPrimary
                  : AppColors.accentDangerEdge,
              width: widget.isStopActive ? 2 : 1,
            ),
            boxShadow: _pressed || widget.isStopActive
                ? const []
                : const [
                    BoxShadow(
                      color: AppColors.accentDangerEdge,
                      offset: Offset(0, 2),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: AppColors.shadowInkMedium,
                      offset: Offset(0, 3),
                      blurRadius: 6,
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppIcon(
                AppIconName.stop,
                size: 15,
                color: AppColors.surfaceElevated,
              ),
              const SizedBox(width: 6),
              Text(
                'STOP',
                style: AppTextStyles.btnLabel(color: AppColors.surfaceElevated),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TactilePwmSlider extends StatelessWidget {
  const TactilePwmSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onDragStart,
    this.onDragEnd,
    this.tall = false,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;
  final bool tall;

  void _updateFromLocalX(double dx, double width) {
    if (width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    final next = (ratio * 100).round().clamp(0, 100);
    if (next != value) {
      onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trackHeight = tall ? 14.0 : 12.0;
    final thumbWidth = tall ? 26.0 : 22.0;
    final thumbHeight = tall ? 30.0 : 26.0;
    final fraction = (value.clamp(0, 100)) / 100.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        final usable = (trackWidth - thumbWidth).clamp(1.0, double.infinity);
        final thumbLeft = fraction * usable;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) {
              onDragStart?.call();
              _updateFromLocalX(d.localPosition.dx, trackWidth);
            },
            onHorizontalDragUpdate: (d) {
              _updateFromLocalX(d.localPosition.dx, trackWidth);
            },
            onHorizontalDragEnd: (_) => onDragEnd?.call(),
            onHorizontalDragCancel: () => onDragEnd?.call(),
            onTapDown: (d) {
              onDragStart?.call();
              HapticFeedback.selectionClick();
              _updateFromLocalX(d.localPosition.dx, trackWidth);
            },
            onTapUp: (_) => onDragEnd?.call(),
            onTapCancel: () => onDragEnd?.call(),
            child: SizedBox(
              height: thumbHeight + 8,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.centerLeft,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: trackHeight,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRecessed,
                      borderRadius: BorderRadius.circular(trackHeight / 2),
                      border: Border.all(color: AppColors.borderKeycap, width: 1),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: fraction,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.accentActive,
                            borderRadius: BorderRadius.circular(trackHeight / 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: thumbLeft,
                    child: Container(
                      width: thumbWidth,
                      height: thumbHeight,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: AppColors.borderHover, width: 1),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.borderHover,
                            offset: Offset(0, 2),
                            blurRadius: 0,
                          ),
                          BoxShadow(
                            color: AppColors.shadowInkMedium,
                            offset: Offset(0, 3),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 1.2,
                            height: 12,
                            color: AppColors.sliderGrip,
                          ),
                          const SizedBox(width: 3),
                          Container(
                            width: 1.2,
                            height: 12,
                            color: AppColors.sliderGrip,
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
    );
  }
}
