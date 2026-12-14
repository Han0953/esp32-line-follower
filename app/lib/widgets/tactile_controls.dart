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
    this.pressScale = 0.975,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final KeycapVariant variant;
  final bool? isPressedOverride;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double? minHeight;
  final bool haptic;
  final double pressScale;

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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget surface = AnimatedScale(
      scale: pressed && !reduceMotion ? widget.pressScale : 1.0,
      duration: AppMotion.press,
      curve: AppMotion.easeOut,
      child: AnimatedContainer(
        duration: AppMotion.press,
        curve: AppMotion.easeOut,
        transform: Matrix4.translationValues(
          0,
          pressed && !reduceMotion ? 2.0 : 0.0,
          0,
        ),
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
        child: AnimatedDefaultTextStyle(
          duration: AppMotion.fast,
          curve: AppMotion.easeOut,
          style: TextStyle(color: fg),
          child: widget.child,
        ),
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

class TactileSegmentOption<T> {
  const TactileSegmentOption({
    required this.value,
    required this.label,
    required this.icon,
    this.activeVariant = KeycapVariant.active,
  });

  final T value;
  final String label;
  final AppIconName icon;
  final KeycapVariant activeVariant;
}

class TactileSegmentedControl<T> extends StatefulWidget {
  const TactileSegmentedControl({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.verticalItem = false,
    this.itemPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    this.borderRadius = 8,
    this.itemBorderRadius = 6,
    this.iconSize = 14,
    this.labelSize = 12.5,
    this.minSegmentWidth,
  });

  final List<TactileSegmentOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onSelected;
  final bool verticalItem;
  final EdgeInsetsGeometry itemPadding;
  final double borderRadius;
  final double itemBorderRadius;
  final double iconSize;
  final double labelSize;
  final double? minSegmentWidth;

  @override
  State<TactileSegmentedControl<T>> createState() =>
      _TactileSegmentedControlState<T>();
}

class _TactileSegmentedControlState<T>
    extends State<TactileSegmentedControl<T>> {
  int? _hoveredIdx;
  int? _pressedIdx;
  int _lastValidIdx = 0;

  @override
  void initState() {
    super.initState();
    final idx = _selectedIndex;
    if (idx >= 0) _lastValidIdx = idx;
  }

  @override
  void didUpdateWidget(covariant TactileSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idx = _selectedIndex;
    if (idx >= 0) _lastValidIdx = idx;
  }

  int get _selectedIndex =>
      widget.options.indexWhere((o) => o.value == widget.selectedValue);

  (Color bg, Color border, Color lip) _pillColors(KeycapVariant variant) {
    switch (variant) {
      case KeycapVariant.stopMode:
        return (
          AppColors.accentDanger,
          AppColors.accentDangerEdge,
          AppColors.accentDangerEdge,
        );
      case KeycapVariant.ledOn:
        return (
          AppColors.accentOnline,
          AppColors.accentOnlineBorder,
          AppColors.accentOnlineEdge,
        );
      case KeycapVariant.active:
      case KeycapVariant.normal:
        return (
          AppColors.accentActive,
          AppColors.accentActiveBorder,
          AppColors.accentActiveEdge,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.options.length;
    if (count == 0) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selectedIdx = _selectedIndex;
    final hasSelection = selectedIdx >= 0;
    final displayIdx = hasSelection
        ? selectedIdx
        : _lastValidIdx.clamp(0, count - 1);
    final alignmentX =
        count == 1 ? 0.0 : -1.0 + (2.0 * displayIdx / (count - 1));
    final activeVariant = widget.options[displayIdx].activeVariant;
    final (pillBg, pillBorder, pillLip) = _pillColors(activeVariant);

    final slideDuration =
        reduceMotion ? const Duration(milliseconds: 80) : AppMotion.tabSlide;

    return RecessedWell(
      padding: const EdgeInsets.all(4),
      borderRadius: widget.borderRadius,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: slideDuration,
              curve: AppMotion.easeInOut,
              alignment: Alignment(alignmentX, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: AnimatedOpacity(
                    duration: AppMotion.fast,
                    curve: AppMotion.easeOut,
                    opacity: hasSelection ? 1.0 : 0.0,
                    child: AnimatedScale(
                      duration: AppMotion.fast,
                      curve: AppMotion.easeOut,
                      scale: hasSelection ? 1.0 : 0.94,
                      child: AnimatedContainer(
                        duration: slideDuration,
                        curve: AppMotion.easeOut,
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius:
                              BorderRadius.circular(widget.itemBorderRadius),
                          border: Border.all(color: pillBorder, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: pillLip,
                              offset: const Offset(0, 1.5),
                              blurRadius: 0,
                            ),
                            const BoxShadow(
                              color: AppColors.shadowInkSoft,
                              offset: Offset(0, 2),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: _buildOptionButton(
                    index: i,
                    option: widget.options[i],
                    selected: i == selectedIdx,
                    reduceMotion: reduceMotion,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionButton({
    required int index,
    required TactileSegmentOption<T> option,
    required bool selected,
    required bool reduceMotion,
  }) {
    final hovered = _hoveredIdx == index && !selected;
    final pressed = _pressedIdx == index;
    final fg = selected ? AppColors.surfaceElevated : AppColors.inkPrimary;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredIdx = index),
      onExit: (_) => setState(() {
        if (_hoveredIdx == index) _hoveredIdx = null;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressedIdx = index),
        onTapUp: (_) {
          setState(() => _pressedIdx = null);
          HapticFeedback.selectionClick();
          widget.onSelected(option.value);
        },
        onTapCancel: () => setState(() {
          if (_pressedIdx == index) _pressedIdx = null;
        }),
        child: AnimatedScale(
          scale: pressed && !reduceMotion ? 0.96 : 1.0,
          duration: AppMotion.press,
          curve: AppMotion.easeOut,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            constraints: widget.minSegmentWidth != null
                ? BoxConstraints(minWidth: widget.minSegmentWidth!)
                : null,
            padding: widget.itemPadding,
            decoration: BoxDecoration(
              color: hovered ? AppColors.surfaceHover.withValues(alpha: 0.6) : Colors.transparent,
              borderRadius: BorderRadius.circular(widget.itemBorderRadius),
            ),
            child: widget.verticalItem
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(option.icon, size: widget.iconSize, color: fg),
                      const SizedBox(height: 5),
                      AnimatedDefaultTextStyle(
                        duration: AppMotion.fast,
                        curve: AppMotion.easeOut,
                        style: AppTextStyles.btnLabel(
                          size: widget.labelSize,
                          color: fg,
                        ),
                        child: Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(option.icon, size: widget.iconSize, color: fg),
                      const SizedBox(width: 6),
                      Flexible(
                        child: AnimatedDefaultTextStyle(
                          duration: AppMotion.fast,
                          curve: AppMotion.easeOut,
                          style: AppTextStyles.btnLabel(
                            size: widget.labelSize,
                            color: fg,
                          ),
                          child: Text(
                            option.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? 0.965 : 1.0,
          duration: AppMotion.press,
          curve: AppMotion.easeOut,
          child: AnimatedContainer(
            duration: AppMotion.press,
            curve: AppMotion.easeOut,
            transform: Matrix4.translationValues(
              0,
              _pressed && !reduceMotion ? 2.0 : 0.0,
              0,
            ),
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
      ),
    );
  }
}

class TactilePwmSlider extends StatefulWidget {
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

  @override
  State<TactilePwmSlider> createState() => _TactilePwmSliderState();
}

class _TactilePwmSliderState extends State<TactilePwmSlider> {
  bool _dragging = false;

  void _updateFromLocalX(double dx, double width) {
    if (width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    final next = (ratio * 100).round().clamp(0, 100);
    if (next != widget.value) {
      widget.onChanged(next);
    }
  }

  void _setDragging(bool active) {
    if (_dragging == active) return;
    setState(() => _dragging = active);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final trackHeight = widget.tall ? 14.0 : 12.0;
    final thumbWidth = widget.tall ? 26.0 : 22.0;
    final thumbHeight = widget.tall ? 30.0 : 26.0;
    final fraction = (widget.value.clamp(0, 100)) / 100.0;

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
              _setDragging(true);
              widget.onDragStart?.call();
              _updateFromLocalX(d.localPosition.dx, trackWidth);
            },
            onHorizontalDragUpdate: (d) {
              _updateFromLocalX(d.localPosition.dx, trackWidth);
            },
            onHorizontalDragEnd: (_) {
              _setDragging(false);
              widget.onDragEnd?.call();
            },
            onHorizontalDragCancel: () {
              _setDragging(false);
              widget.onDragEnd?.call();
            },
            onTapDown: (d) {
              _setDragging(true);
              widget.onDragStart?.call();
              HapticFeedback.selectionClick();
              _updateFromLocalX(d.localPosition.dx, trackWidth);
            },
            onTapUp: (_) {
              _setDragging(false);
              widget.onDragEnd?.call();
            },
            onTapCancel: () {
              _setDragging(false);
              widget.onDragEnd?.call();
            },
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
                    child: AnimatedScale(
                      scale: _dragging && !reduceMotion ? 1.08 : 1.0,
                      duration: AppMotion.press,
                      curve: AppMotion.easeOut,
                      child: AnimatedContainer(
                        duration: AppMotion.press,
                        curve: AppMotion.easeOut,
                        width: thumbWidth,
                        height: thumbHeight,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: _dragging
                                ? AppColors.accentActive
                                : AppColors.borderHover,
                            width: _dragging ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _dragging
                                  ? AppColors.accentActiveBorder
                                  : AppColors.borderHover,
                              offset: const Offset(0, 2),
                              blurRadius: 0,
                            ),
                            const BoxShadow(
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
                              color: _dragging
                                  ? AppColors.accentActive
                                  : AppColors.sliderGrip,
                            ),
                            const SizedBox(width: 3),
                            Container(
                              width: 1.2,
                              height: 12,
                              color: _dragging
                                  ? AppColors.accentActive
                                  : AppColors.sliderGrip,
                            ),
                          ],
                        ),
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

Future<T?> showTactileDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: AppColors.modalBackdrop,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, animation, _, child) {
      final reduceMotion = MediaQuery.disableAnimationsOf(ctx);
      final isReversing = animation.status == AnimationStatus.reverse;
      final curved = CurvedAnimation(
        parent: animation,
        curve: isReversing ? Curves.easeIn : AppMotion.easeOut,
      );
      if (reduceMotion) {
        return FadeTransition(opacity: curved, child: child);
      }
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Widget buildSequentialFadeThrough({
  required Widget child,
  required Animation<double> animation,
  required bool reduceMotion,
  Offset enterSlideOffset = Offset.zero,
  Offset exitSlideOffset = Offset.zero,
  double enterScale = 0.97,
  Alignment scaleAlignment = Alignment.center,
}) {
  // Split timeline: outgoing exits fully during 0..35%, incoming enters during 35..100%.
  final isExiting = animation.status == AnimationStatus.reverse ||
      animation.status == AnimationStatus.dismissed;

  if (isExiting) {
    final exitAnim = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
    );
    if (reduceMotion) {
      return FadeTransition(opacity: exitAnim, child: child);
    }
    return FadeTransition(
      opacity: exitAnim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: exitSlideOffset,
          end: Offset.zero,
        ).animate(exitAnim),
        child: child,
      ),
    );
  }

  final enterAnim = CurvedAnimation(
    parent: animation,
    curve: const Interval(0.35, 1.0, curve: AppMotion.easeOut),
  );
  if (reduceMotion) {
    return FadeTransition(opacity: enterAnim, child: child);
  }
  return FadeTransition(
    opacity: enterAnim,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: enterSlideOffset,
        end: Offset.zero,
      ).animate(enterAnim),
      child: ScaleTransition(
        alignment: scaleAlignment,
        scale: Tween<double>(begin: enterScale, end: 1.0).animate(enterAnim),
        child: child,
      ),
    ),
  );
}
