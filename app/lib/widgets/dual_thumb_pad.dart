import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'app_icons.dart';
import 'tactile_controls.dart';

class DualThumbAxisPad extends StatefulWidget {
  const DualThumbAxisPad({
    super.key,
    required this.title,
    required this.axis,
    required this.value,
    required this.enabled,
    required this.positiveLabel,
    required this.negativeLabel,
    required this.positiveIcon,
    required this.negativeIcon,
    required this.onChanged,
    required this.onInactiveAttempt,
  });

  final String title;
  final Axis axis;
  final int value;
  final bool enabled;
  final String positiveLabel;
  final String negativeLabel;
  final AppIconName positiveIcon;
  final AppIconName negativeIcon;
  final ValueChanged<int> onChanged;
  final VoidCallback onInactiveAttempt;

  @override
  State<DualThumbAxisPad> createState() => _DualThumbAxisPadState();
}

class _DualThumbAxisPadState extends State<DualThumbAxisPad> {
  static const double _hitSlop = 14.0;

  final GlobalKey _positiveKey = GlobalKey();
  final GlobalKey _negativeKey = GlobalKey();

  // Track pointer ID per pad so left-thumb and right-thumb touches never collide.
  int? _activePointerId;
  int _pointerValue = 0;

  @override
  void didUpdateWidget(covariant DualThumbAxisPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _activePointerId != null) {
      _activePointerId = null;
      _pointerValue = 0;
    }
  }

  bool _isInsideKey(GlobalKey key, Offset globalPos) {
    final ctx = key.currentContext;
    if (ctx == null) return false;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final origin = box.localToGlobal(Offset.zero);
    final rect = (origin & box.size).inflate(_hitSlop);
    return rect.contains(globalPos);
  }

  int _resolvePointerValue(Offset globalPos) {
    if (_isInsideKey(_positiveKey, globalPos)) {
      return 100;
    }
    if (_isInsideKey(_negativeKey, globalPos)) {
      return -100;
    }
    return 0;
  }

  void _emitIfChanged(int nextValue) {
    if (nextValue == _pointerValue) return;
    _pointerValue = nextValue;
    if (nextValue != 0) {
      HapticFeedback.lightImpact();
    }
    widget.onChanged(nextValue);
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointerId != null) return;
    final val = _resolvePointerValue(event.position);
    if (val == 0) return;

    if (!widget.enabled) {
      widget.onInactiveAttempt();
      return;
    }
    _activePointerId = event.pointer;
    _emitIfChanged(val);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointerId) return;
    if (!widget.enabled) {
      _releasePointer();
      return;
    }
    final val = _resolvePointerValue(event.position);
    _emitIfChanged(val);
  }

  void _handlePointerEnd(PointerEvent event) {
    if (event.pointer != _activePointerId) return;
    _releasePointer();
  }

  void _releasePointer() {
    _activePointerId = null;
    if (_pointerValue != 0) {
      _pointerValue = 0;
      widget.onChanged(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPosPressed = widget.value > 0;
    final isNegPressed = widget.value < 0;
    final readout = '${widget.value > 0 ? '+' : ''}${widget.value}%';

    final positivePad = _buildPadKeycap(
      key: _positiveKey,
      label: widget.positiveLabel,
      icon: widget.positiveIcon,
      pressed: isPosPressed,
    );

    final negativePad = _buildPadKeycap(
      key: _negativeKey,
      label: widget.negativeLabel,
      icon: widget.negativeIcon,
      pressed: isNegPressed,
    );

    return ElevatedPanel(
      padding: const EdgeInsets.all(8),
      borderRadius: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.title, style: AppTextStyles.microLabel()),
                Text(
                  readout,
                  style: AppTextStyles.monoValue(
                    size: 12,
                    color: widget.value != 0
                        ? AppColors.accentActive
                        : AppColors.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Opacity(
              opacity: widget.enabled ? 1.0 : 0.6,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _handlePointerDown,
                onPointerMove: _handlePointerMove,
                onPointerUp: _handlePointerEnd,
                onPointerCancel: _handlePointerEnd,
                child: RecessedWell(
                  padding: const EdgeInsets.all(6),
                  borderRadius: 8,
                  child: widget.axis == Axis.vertical
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: positivePad),
                            const SizedBox(height: 8),
                            Expanded(child: negativePad),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: negativePad),
                            const SizedBox(width: 8),
                            Expanded(child: positivePad),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPadKeycap({
    required Key key,
    required String label,
    required AppIconName icon,
    required bool pressed,
  }) {
    final fg = pressed ? AppColors.surfaceElevated : AppColors.inkPrimary;
    return KeyedSubtree(
      key: key,
      child: TactileKeycap(
        variant: pressed ? KeycapVariant.active : KeycapVariant.normal,
        isPressedOverride: pressed,
        borderRadius: 8,
        padding: const EdgeInsets.all(8),
        haptic: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, size: 26, color: fg),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyles.btnLabel(size: 13, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
