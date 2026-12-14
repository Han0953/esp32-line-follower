import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/robot_models.dart';
import '../services/robot_socket.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/dual_thumb_pad.dart';
import '../widgets/popovers.dart';
import '../widgets/tactile_controls.dart';

class CockpitScreen extends StatefulWidget {
  const CockpitScreen({
    super.key,
    required this.connectionState,
    required this.mode,
    required this.pwmLimit,
    required this.sensors,
    required this.lineError,
    required this.motorLeft,
    required this.motorRight,
    required this.throttle,
    required this.steering,
    required this.ledFront,
    required this.ledRear,
    required this.ledStrobe,
    required this.strobePattern,
    required this.batteryV,
    required this.pid,
    required this.isFullscreen,
    required this.standbyHintActive,
    required this.onBackPreflight,
    required this.onToggleFullscreen,
    required this.onSelectMode,
    required this.onEmergencyStop,
    required this.onThrottleChanged,
    required this.onSteeringChanged,
    required this.onKeyboardDriveChanged,
    required this.onInactiveManualAttempt,
    required this.onPwmChanged,
    required this.onPwmDragStart,
    required this.onPwmDragEnd,
    required this.onSendLed,
    required this.onApplyPid,
    required this.onPidPopoverChanged,
  });

  final RobotConnectionState connectionState;
  final RobotMode mode;
  final int pwmLimit;
  final List<int> sensors;
  final double lineError;
  final double motorLeft;
  final double motorRight;
  final int throttle;
  final int steering;
  final bool ledFront;
  final bool ledRear;
  final bool ledStrobe;
  final int strobePattern;
  final double? batteryV;
  final PidParams pid;
  final bool isFullscreen;
  final bool standbyHintActive;

  final VoidCallback onBackPreflight;
  final VoidCallback onToggleFullscreen;
  final ValueChanged<RobotMode> onSelectMode;
  final VoidCallback onEmergencyStop;
  final ValueChanged<int> onThrottleChanged;
  final ValueChanged<int> onSteeringChanged;
  final void Function(int throttle, int steering) onKeyboardDriveChanged;
  final VoidCallback onInactiveManualAttempt;
  final ValueChanged<int> onPwmChanged;
  final VoidCallback onPwmDragStart;
  final VoidCallback onPwmDragEnd;
  final void Function({
    required bool front,
    required bool rear,
    required bool strobe,
    required int pattern,
  }) onSendLed;
  final ValueChanged<PidParams> onApplyPid;
  final ValueChanged<bool> onPidPopoverChanged;

  @override
  State<CockpitScreen> createState() => _CockpitScreenState();
}

class _CockpitScreenState extends State<CockpitScreen> {
  final FocusNode _keyboardFocus = FocusNode();
  final Set<LogicalKeyboardKey> _pressedKeys = <LogicalKeyboardKey>{};

  bool _lightsOpen = false;
  bool _pidOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboardFocus.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant CockpitScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode && widget.mode != RobotMode.manual) {
      _pressedKeys.clear();
    }
  }

  @override
  void dispose() {
    _keyboardFocus.dispose();
    super.dispose();
  }

  void _setLightsOpen(bool open) {
    setState(() {
      _lightsOpen = open;
      if (open && _pidOpen) {
        _pidOpen = false;
        widget.onPidPopoverChanged(false);
      }
    });
  }

  void _setPidOpen(bool open) {
    setState(() {
      _pidOpen = open;
      if (open) _lightsOpen = false;
    });
    widget.onPidPopoverChanged(open);
  }

  void _closePopovers() {
    if (!_lightsOpen && !_pidOpen) return;
    final wasPid = _pidOpen;
    setState(() {
      _lightsOpen = false;
      _pidOpen = false;
    });
    if (wasPid) widget.onPidPopoverChanged(false);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary != _keyboardFocus) {
      // Do not intercept keystrokes while typing inside PID number fields.
      if (event is KeyDownEvent &&
          event.logicalKey == LogicalKeyboardKey.escape) {
        _closePopovers();
        _keyboardFocus.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (event is KeyDownEvent && key == LogicalKeyboardKey.escape) {
      if (_lightsOpen || _pidOpen) {
        _closePopovers();
        return KeyEventResult.handled;
      }
    }

    if (event is KeyDownEvent && key == LogicalKeyboardKey.space) {
      _pressedKeys.clear();
      widget.onEmergencyStop();
      return KeyEventResult.handled;
    }

    final isDriveKey = key == LogicalKeyboardKey.keyW ||
        key == LogicalKeyboardKey.keyS ||
        key == LogicalKeyboardKey.keyA ||
        key == LogicalKeyboardKey.keyD ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight;

    if (!isDriveKey) return KeyEventResult.ignored;

    if (event is KeyDownEvent) {
      if (widget.mode != RobotMode.manual) {
        widget.onInactiveManualAttempt();
        return KeyEventResult.handled;
      }
      if (_pressedKeys.add(key)) {
        _emitKeyboardDrive();
      }
      return KeyEventResult.handled;
    }

    if (event is KeyUpEvent) {
      if (_pressedKeys.remove(key)) {
        _emitKeyboardDrive();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _emitKeyboardDrive() {
    final up = _pressedKeys.contains(LogicalKeyboardKey.keyW) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowUp);
    final down = _pressedKeys.contains(LogicalKeyboardKey.keyS) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowDown);
    final left = _pressedKeys.contains(LogicalKeyboardKey.keyA) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowLeft);
    final right = _pressedKeys.contains(LogicalKeyboardKey.keyD) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowRight);

    final nextThrottle = up && !down ? 100 : (down && !up ? -100 : 0);
    final nextSteering = left && !right ? -100 : (right && !left ? 100 : 0);
    widget.onKeyboardDriveChanged(nextThrottle, nextSteering);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasPopover = _lightsOpen || _pidOpen;

    return Focus(
      focusNode: _keyboardFocus,
      onKeyEvent: _handleKeyEvent,
      child: SizedBox.expand(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isPortrait = constraints.maxHeight > constraints.maxWidth;
              final isManual = widget.mode == RobotMode.manual;
              final showPortraitGuard = isManual && isPortrait;
              final pad = isPortrait ? 12.0 : 8.0;
              final gap = isPortrait ? 12.0 : 8.0;

              final cockpitBody = Stack(
                key: const ValueKey('cockpit-active'),
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.all(pad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHudBar(isPortrait: isPortrait),
                        SizedBox(height: gap),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: reduceMotion
                                ? const Duration(milliseconds: 120)
                                : AppMotion.tabSlide,
                            reverseDuration: const Duration(milliseconds: 170),
                            switchInCurve: AppMotion.easeOut,
                            switchOutCurve: AppMotion.easeOut,
                            layoutBuilder: (currentChild, previousChildren) {
                              return Stack(
                                fit: StackFit.expand,
                                children: [
                                  ...previousChildren,
                                  if (currentChild != null) currentChild,
                                ],
                              );
                            },
                            transitionBuilder: (child, anim) {
                              if (reduceMotion) {
                                return FadeTransition(opacity: anim, child: child);
                              }
                              return FadeTransition(
                                opacity: anim,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.97, end: 1.0)
                                      .animate(anim),
                                  child: child,
                                ),
                              );
                            },
                            child: isManual
                                ? Row(
                                    key: const ValueKey('layout-manual'),
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        flex: 27,
                                        child: DualThumbAxisPad(
                                          title: 'Maju / Mundur',
                                          axis: Axis.vertical,
                                          value: widget.throttle,
                                          enabled: isManual,
                                          positiveLabel: 'Maju',
                                          negativeLabel: 'Mundur',
                                          positiveIcon: AppIconName.arrowUp,
                                          negativeIcon: AppIconName.arrowDown,
                                          onChanged: widget.onThrottleChanged,
                                          onInactiveAttempt:
                                              widget.onInactiveManualAttempt,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 46,
                                        child: _buildCenterColumn(
                                          isPortrait: false,
                                          compact: true,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 27,
                                        child: DualThumbAxisPad(
                                          title: 'Belok',
                                          axis: Axis.horizontal,
                                          value: widget.steering,
                                          enabled: isManual,
                                          positiveLabel: 'Kanan',
                                          negativeLabel: 'Kiri',
                                          positiveIcon: AppIconName.arrowRight,
                                          negativeIcon: AppIconName.arrowLeft,
                                          onChanged: widget.onSteeringChanged,
                                          onInactiveAttempt:
                                              widget.onInactiveManualAttempt,
                                        ),
                                      ),
                                    ],
                                  )
                                : Center(
                                    key: const ValueKey('layout-centered'),
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 560),
                                      child: _buildCenterColumn(
                                        isPortrait: isPortrait,
                                        compact: !isPortrait,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    bottom: isPortrait ? 72 : 58,
                    child: IgnorePointer(
                      ignoring: !hasPopover,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _closePopovers,
                        child: AnimatedContainer(
                          duration: AppMotion.fast,
                          curve: AppMotion.easeOut,
                          color: hasPopover
                              ? const Color(0x1416171A)
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !hasPopover,
                      child: Padding(
                        padding: EdgeInsets.all(pad),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: isPortrait ? 66 : 56,
                            ),
                            child: FractionallySizedBox(
                              widthFactor: isManual ? 0.48 : 1.0,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: 540,
                                  maxHeight: (constraints.maxHeight -
                                          (isPortrait ? 180 : 112))
                                      .clamp(120.0, double.infinity),
                                ),
                                child: AnimatedSwitcher(
                                  duration: reduceMotion
                                      ? const Duration(milliseconds: 110)
                                      : AppMotion.popover,
                                  reverseDuration:
                                      const Duration(milliseconds: 140),
                                  switchInCurve: AppMotion.easeOut,
                                  switchOutCurve: AppMotion.easeOut,
                                  layoutBuilder: (currentChild, previousChildren) {
                                    return Stack(
                                      alignment: Alignment.bottomCenter,
                                      children: [
                                        ...previousChildren,
                                        if (currentChild != null) currentChild,
                                      ],
                                    );
                                  },
                                  transitionBuilder: (child, anim) {
                                    if (reduceMotion) {
                                      return FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      );
                                    }
                                    final isLights =
                                        child.key == const ValueKey('popover-lights');
                                    final origin = isLights
                                        ? Alignment.bottomLeft
                                        : Alignment.bottomRight;
                                    return FadeTransition(
                                      opacity: anim,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0, 0.04),
                                          end: Offset.zero,
                                        ).animate(anim),
                                        child: ScaleTransition(
                                          alignment: origin,
                                          scale: Tween<double>(
                                            begin: 0.94,
                                            end: 1.0,
                                          ).animate(anim),
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: _lightsOpen
                                      ? LightsPopoverPanel(
                                          key: const ValueKey('popover-lights'),
                                          ledFront: widget.ledFront,
                                          ledRear: widget.ledRear,
                                          ledStrobe: widget.ledStrobe,
                                          strobePattern: widget.strobePattern,
                                          onSendLed: widget.onSendLed,
                                          onClose: () => _setLightsOpen(false),
                                        )
                                      : _pidOpen
                                          ? PidPopoverPanel(
                                              key: const ValueKey('popover-pid'),
                                              initialPid: widget.pid,
                                              onApply: widget.onApplyPid,
                                              onClose: () => _setPidOpen(false),
                                            )
                                          : const SizedBox.shrink(
                                              key: ValueKey('popover-closed'),
                                            ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );

              return AnimatedSwitcher(
                duration: reduceMotion
                    ? const Duration(milliseconds: 120)
                    : AppMotion.tabSlide,
                switchInCurve: AppMotion.easeOut,
                switchOutCurve: AppMotion.easeOut,
                layoutBuilder: (currentChild, previousChildren) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  );
                },
                transitionBuilder: (child, anim) {
                  if (reduceMotion) {
                    return FadeTransition(opacity: anim, child: child);
                  }
                  return FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.97, end: 1.0).animate(anim),
                      child: child,
                    ),
                  );
                },
                child: showPortraitGuard
                    ? _PortraitGuardView(
                        key: const ValueKey('portrait-guard'),
                        onSelectAuto: () => widget.onSelectMode(RobotMode.auto),
                        onEmergencyStop: widget.onEmergencyStop,
                      )
                    : cockpitBody,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHudBar({required bool isPortrait}) {
    final (wsLabel, wsColor) = switch (widget.connectionState) {
      RobotConnectionState.connected => ('Terhubung', AppColors.accentOnline),
      RobotConnectionState.connecting => ('Menghubungkan', AppColors.accentAmber),
      RobotConnectionState.disconnected => ('Terputus', AppColors.accentDanger),
    };

    final hasBatt =
        widget.batteryV != null && widget.batteryV!.isFinite && widget.batteryV! > 0;
    final battLow = hasBatt && widget.batteryV! < 6.6;
    final battText =
        hasBatt ? '${widget.batteryV!.toStringAsFixed(2)} V' : '--.- V';

    final leftGroup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TactileKeycap(
          padding: EdgeInsets.symmetric(
            horizontal: isPortrait ? 8 : 10,
            vertical: 6,
          ),
          onPressed: () {
            _closePopovers();
            widget.onBackPreflight();
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(AppIconName.arrowLeft, size: 14),
              if (!isPortrait) ...[
                const SizedBox(width: 5),
                const Text(
                  'Kembali',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        RecessedWell(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          borderRadius: 6,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: AppMotion.fast,
                curve: AppMotion.easeOut,
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: wsColor,
                ),
              ),
              const SizedBox(width: 5),
              const AppIcon(AppIconName.wifi, size: 13),
              const SizedBox(width: 5),
              Text(
                wsLabel,
                style: AppTextStyles.monoValue(size: 11.5, color: wsColor),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        RecessedWell(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          borderRadius: 6,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(AppIconName.battery, size: 13),
              const SizedBox(width: 5),
              Text(
                battText,
                style: AppTextStyles.monoValue(
                  size: 11.5,
                  color: battLow ? AppColors.accentDanger : AppColors.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final segmentedMode = TactileSegmentedControl<RobotMode>(
      selectedValue: widget.mode == RobotMode.stop ? null : widget.mode,
      onSelected: (mode) {
        _closePopovers();
        widget.onSelectMode(mode);
      },
      borderRadius: 8,
      itemBorderRadius: 5,
      iconSize: 14,
      labelSize: 12.5,
      itemPadding: EdgeInsets.symmetric(
        horizontal: isPortrait ? 10 : 10,
        vertical: isPortrait ? 9 : 5,
      ),
      options: const [
        TactileSegmentOption(
          value: RobotMode.manual,
          label: 'Manual',
          icon: AppIconName.manual,
          activeVariant: KeycapVariant.active,
        ),
        TactileSegmentOption(
          value: RobotMode.auto,
          label: 'Otomatis',
          icon: AppIconName.auto,
          activeVariant: KeycapVariant.active,
        ),
      ],
    );

    final modeSwitch = isPortrait
        ? segmentedMode
        : SizedBox(width: 212, child: segmentedMode);

    final rightGroup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TactileKeycap(
          variant:
              widget.isFullscreen ? KeycapVariant.active : KeycapVariant.normal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          onPressed: widget.onToggleFullscreen,
          child: AppIcon(
            widget.isFullscreen ? AppIconName.minimize : AppIconName.maximize,
            size: 14,
            color: widget.isFullscreen
                ? AppColors.surfaceElevated
                : AppColors.inkPrimary,
          ),
        ),
        const SizedBox(width: 6),
        EmergencyStopButton(
          isStopActive: widget.mode == RobotMode.stop,
          compact: isPortrait,
          onPressed: () {
            _closePopovers();
            widget.onEmergencyStop();
          },
        ),
      ],
    );

    if (isPortrait) {
      return ElevatedPanel(
        padding: const EdgeInsets.all(10),
        borderRadius: 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: leftGroup,
                  ),
                ),
                const SizedBox(width: 6),
                rightGroup,
              ],
            ),
            const SizedBox(height: 8),
            modeSwitch,
          ],
        ),
      );
    }

    return ElevatedPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      borderRadius: 10,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: leftGroup,
              ),
            ),
          ),
          const SizedBox(width: 6),
          modeSwitch,
          const SizedBox(width: 6),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: rightGroup,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterColumn({
    required bool isPortrait,
    required bool compact,
  }) {
    final gap = isPortrait ? 12.0 : 8.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _buildSensorPanel(isPortrait: isPortrait)),
        SizedBox(height: gap),
        _buildPwmPanel(isPortrait: isPortrait),
        SizedBox(height: gap),
        _buildUtilityBar(isPortrait: isPortrait),
      ],
    );
  }

  Widget _buildSensorPanel({required bool isPortrait}) {
    final activeCount = widget.sensors.where((s) => s == 1).length;
    final (statusText, statusColor, errorColor) = _resolveSensorStatus(activeCount);

    final errText =
        '${widget.lineError > 0 ? '+' : ''}${widget.lineError.toStringAsFixed(2)}';
    final lVal = widget.motorLeft.round();
    final rVal = widget.motorRight.round();
    final lText = '${lVal > 0 ? '+' : ''}$lVal%';
    final rText = '${rVal > 0 ? '+' : ''}$rVal%';

    const weights = ['-2', '-1', '0', '+1', '+2'];

    return ElevatedPanel(
      padding: EdgeInsets.all(isPortrait ? 12 : 7),
      borderRadius: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sensor Garis (S1 - S5)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.microLabel(size: isPortrait ? 12 : 10.5),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.monoValue(
                    size: isPortrait ? 12.5 : 11,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isPortrait ? 10 : 5),
          Expanded(
            child: RecessedWell(
              padding: EdgeInsets.all(isPortrait ? 6 : 4),
              borderRadius: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < 5; i++) ...[
                    Expanded(
                      child: _SensorCell(
                        label: 'S${i + 1}',
                        weight: weights[i],
                        detected: i < widget.sensors.length && widget.sensors[i] == 1,
                        large: isPortrait,
                      ),
                    ),
                    if (i < 4) const SizedBox(width: 5),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: isPortrait ? 10 : 5),
          RecessedWell(
            padding: EdgeInsets.symmetric(
              horizontal: isPortrait ? 10 : 8,
              vertical: isPortrait ? 6 : 4,
            ),
            borderRadius: 6,
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _TelemetryMetric(
                      label: 'Error Garis',
                      value: errText,
                      valueColor: errorColor,
                      large: isPortrait,
                    ),
                  ),
                  const VerticalDivider(
                    width: 16,
                    thickness: 1,
                    color: AppColors.borderHairline,
                  ),
                  Expanded(
                    child: _TelemetryMetric(
                      label: 'Motor Kiri',
                      value: lText,
                      valueColor: lVal != 0
                          ? AppColors.accentActive
                          : AppColors.inkPrimary,
                      large: isPortrait,
                    ),
                  ),
                  const VerticalDivider(
                    width: 16,
                    thickness: 1,
                    color: AppColors.borderHairline,
                  ),
                  Expanded(
                    child: _TelemetryMetric(
                      label: 'Motor Kanan',
                      value: rText,
                      valueColor: rVal != 0
                          ? AppColors.accentActive
                          : AppColors.inkPrimary,
                      large: isPortrait,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (String, Color, Color) _resolveSensorStatus(int activeCount) {
    if (widget.standbyHintActive) {
      return (
        'Pilih mode Manual dulu',
        AppColors.accentAmber,
        AppColors.inkPrimary,
      );
    }
    if (activeCount == 0) {
      return switch (widget.mode) {
        RobotMode.auto => (
            'Mencari Garis...',
            AppColors.accentAmber,
            AppColors.accentAmber,
          ),
        RobotMode.manual => (
            'Mode Manual',
            AppColors.inkSecondary,
            AppColors.inkPrimary,
          ),
        RobotMode.stop => (
            'Berhenti',
            AppColors.inkSecondary,
            AppColors.inkPrimary,
          ),
      };
    }
    return (
      'Garis Terbaca ($activeCount/5)',
      AppColors.accentDanger,
      widget.lineError.abs() >= 1.5
          ? AppColors.accentAmber
          : AppColors.inkPrimary,
    );
  }

  Widget _buildPwmPanel({required bool isPortrait}) {
    return ElevatedPanel(
      padding: EdgeInsets.symmetric(
        horizontal: isPortrait ? 12 : 10,
        vertical: isPortrait ? 10 : 7,
      ),
      borderRadius: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Batas Kecepatan',
                    style: AppTextStyles.microLabel(size: isPortrait ? 12 : 11),
                  ),
                  AnimatedSwitcher(
                    duration: AppMotion.fast,
                    switchInCurve: AppMotion.easeOut,
                    switchOutCurve: AppMotion.easeOut,
                    transitionBuilder: (child, anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.92, end: 1.0)
                              .animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: widget.mode == RobotMode.auto
                        ? Padding(
                            key: const ValueKey('badge-adaptif'),
                            padding: const EdgeInsets.only(left: 8),
                            child: RecessedWell(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              borderRadius: 4,
                              child: const Text(
                                'Adaptif',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accentActive,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey('badge-none')),
                  ),
                ],
              ),
              Text(
                '${widget.pwmLimit}%',
                style: AppTextStyles.telemetryNum(
                  size: isPortrait ? 19 : 16,
                  color: AppColors.accentActive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TactilePwmSlider(
            value: widget.pwmLimit,
            tall: isPortrait,
            onDragStart: widget.onPwmDragStart,
            onChanged: widget.onPwmChanged,
            onDragEnd: widget.onPwmDragEnd,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final tick in const ['0%', '25%', '50%', '75%', '100%'])
                Text(
                  tick,
                  style: AppTextStyles.monoValue(
                    size: 10,
                    color: AppColors.inkSecondary,
                    weight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUtilityBar({required bool isPortrait}) {
    final activeLights = (widget.ledFront ? 1 : 0) +
        (widget.ledRear ? 1 : 0) +
        (widget.ledStrobe ? 1 : 0);

    final lightsVariant = _lightsOpen
        ? KeycapVariant.active
        : (activeLights > 0 ? KeycapVariant.ledOn : KeycapVariant.normal);
    final pidVariant =
        _pidOpen ? KeycapVariant.active : KeycapVariant.normal;

    final lightsFg = lightsVariant == KeycapVariant.normal
        ? AppColors.inkPrimary
        : AppColors.surfaceElevated;
    final lightsSub = lightsVariant == KeycapVariant.normal
        ? AppColors.inkSecondary
        : AppColors.surfaceElevated.withValues(alpha: 0.85);

    final pidFg = pidVariant == KeycapVariant.normal
        ? AppColors.inkPrimary
        : AppColors.surfaceElevated;
    final pidSub = pidVariant == KeycapVariant.normal
        ? AppColors.inkSecondary
        : AppColors.surfaceElevated.withValues(alpha: 0.85);

    return RecessedWell(
      padding: const EdgeInsets.all(6),
      borderRadius: 10,
      child: Row(
        children: [
          Expanded(
            child: TactileKeycap(
              variant: lightsVariant,
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: isPortrait ? 10 : 7,
              ),
              onPressed: () => _setLightsOpen(!_lightsOpen),
              child: Row(
                children: [
                  AppIcon(AppIconName.lights, size: 15, color: lightsFg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lampu',
                          style: TextStyle(
                            fontSize: isPortrait ? 13.5 : 12,
                            fontWeight: FontWeight.w600,
                            color: lightsFg,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$activeLights/3 Aktif',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.monoValue(
                            size: isPortrait ? 11 : 10,
                            color: lightsSub,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _lightsOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 150),
                    child: AppIcon(
                      AppIconName.chevronDown,
                      size: 13,
                      color: lightsFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TactileKeycap(
              variant: pidVariant,
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: isPortrait ? 10 : 7,
              ),
              onPressed: () => _setPidOpen(!_pidOpen),
              child: Row(
                children: [
                  AppIcon(AppIconName.sliders, size: 15, color: pidFg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Atur PID',
                          style: TextStyle(
                            fontSize: isPortrait ? 13.5 : 12,
                            fontWeight: FontWeight.w600,
                            color: pidFg,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.pid.compactSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.monoValue(
                            size: isPortrait ? 11 : 10,
                            color: pidSub,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _pidOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 150),
                    child: AppIcon(
                      AppIconName.chevronDown,
                      size: 13,
                      color: pidFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SensorCell extends StatelessWidget {
  const _SensorCell({
    required this.label,
    required this.weight,
    required this.detected,
    required this.large,
  });

  final String label;
  final String weight;
  final bool detected;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final fg = detected ? AppColors.surfaceElevated : AppColors.inkSecondary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(vertical: large ? 8 : 3, horizontal: 2),
      decoration: BoxDecoration(
        color: detected ? AppColors.accentDanger : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: detected ? AppColors.accentDangerEdge : AppColors.borderKeycap,
          width: 1,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: large ? 13 : 10.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            SizedBox(height: large ? 6 : 2),
            Container(
              width: large ? 12 : 8,
              height: large ? 12 : 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fg.withValues(alpha: detected ? 0.95 : 0.45),
              ),
            ),
            SizedBox(height: large ? 6 : 2),
            Text(
              weight,
              style: AppTextStyles.monoValue(
                size: large ? 11.5 : 9.5,
                color: fg,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryMetric extends StatelessWidget {
  const _TelemetryMetric({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.large,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.microLabel(size: large ? 11 : 10)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.telemetryNum(
            size: large ? 18 : 15,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _PortraitGuardView extends StatefulWidget {
  const _PortraitGuardView({
    required this.onSelectAuto,
    required this.onEmergencyStop,
  });

  final VoidCallback onSelectAuto;
  final VoidCallback onEmergencyStop;

  @override
  State<_PortraitGuardView> createState() => _PortraitGuardViewState();
}

class _PortraitGuardViewState extends State<_PortraitGuardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _angleForProgress(double t) {
    if (t < 0.18) return 0.0;
    if (t < 0.46) {
      final p = Curves.easeInOutCubic.transform((t - 0.18) / 0.28);
      return -math.pi * 0.5 * p;
    }
    if (t < 0.74) return -math.pi * 0.5;
    if (t < 0.94) {
      final p = Curves.easeInOutCubic.transform((t - 0.74) / 0.20);
      return -math.pi * 0.5 * (1.0 - p);
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      color: AppColors.bgChassis,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: ElevatedPanel(
          padding: const EdgeInsets.all(24),
          borderRadius: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RecessedWell(
                padding: EdgeInsets.zero,
                borderRadius: 12,
                child: SizedBox(
                  width: 136,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 68,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: AppColors.borderHover,
                            width: 1.5,
                          ),
                        ),
                      ),
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (_, child) {
                          final angle = reduceMotion
                              ? -math.pi * 0.25
                              : _angleForProgress(_controller.value);
                          return Transform.rotate(angle: angle, child: child);
                        },
                        child: const AppIcon(
                          AppIconName.rotatePhone,
                          size: 44,
                          color: AppColors.accentActive,
                          strokeWidth: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Putar HP ke Landscape',
                textAlign: TextAlign.center,
                style: AppTextStyles.startTitle(),
              ),
              const SizedBox(height: 6),
              const Text(
                'Kontrol manual dua jempol membutuhkan layar mendatar. Mode Otomatis dan STOP tetap bisa digunakan dalam posisi berdiri.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TactileKeycap(
                      variant: KeycapVariant.active,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      onPressed: widget.onSelectAuto,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const AppIcon(
                            AppIconName.auto,
                            size: 15,
                            color: AppColors.surfaceElevated,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Otomatis',
                            style: AppTextStyles.btnLabel(
                              color: AppColors.surfaceElevated,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TactileKeycap(
                      variant: KeycapVariant.stopMode,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      onPressed: widget.onEmergencyStop,
                      child: Row(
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
                            style: AppTextStyles.btnLabel(
                              color: AppColors.surfaceElevated,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
