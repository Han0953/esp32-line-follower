import 'package:material_ui/material_ui.dart';

import '../models/robot_models.dart';
import '../services/robot_socket.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/popovers.dart';
import '../widgets/tactile_controls.dart';

class PreflightScreen extends StatefulWidget {
  const PreflightScreen({
    super.key,
    required this.host,
    required this.connectionState,
    required this.currentRobotMode,
    required this.selectedTargetMode,
    required this.batteryV,
    required this.isFullscreen,
    required this.onSelectTargetMode,
    required this.onChangeHost,
    required this.onToggleFullscreen,
    required this.onLaunchCockpit,
    this.animateEntrance = false,
    this.onEntranceCompleted,
  });

  final String host;
  final RobotConnectionState connectionState;
  final RobotMode currentRobotMode;
  final RobotMode selectedTargetMode;
  final double? batteryV;
  final bool isFullscreen;
  final ValueChanged<RobotMode> onSelectTargetMode;
  final ValueChanged<String> onChangeHost;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onLaunchCockpit;
  final bool animateEntrance;
  final VoidCallback? onEntranceCompleted;

  @override
  State<PreflightScreen> createState() => _PreflightScreenState();
}

class _PreflightScreenState extends State<PreflightScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  bool _playedEntrance = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    if (widget.animateEntrance) {
      _playedEntrance = true;
      _entranceCtrl.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onEntranceCompleted?.call();
        }
      });
      _entranceCtrl.forward();
    } else {
      _entranceCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  Widget _stagger({required int step, required Widget child}) {
    if (!_playedEntrance) return child;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return child;

    const starts = [0.0, 0.12, 0.24, 0.36];
    const ends = [0.56, 0.68, 0.84, 1.0];
    final start = starts[step.clamp(0, 3)];
    final end = ends[step.clamp(0, 3)];

    return AnimatedBuilder(
      animation: _entranceCtrl,
      child: child,
      builder: (_, builtChild) {
        final raw = ((_entranceCtrl.value - start) / (end - start)).clamp(0.0, 1.0);
        final p = AppMotion.easeOut.transform(raw);
        return Opacity(
          opacity: p,
          child: Transform.translate(
            offset: Offset(0, (1.0 - p) * 14.0),
            child: Transform.scale(
              scale: 0.985 + (0.015 * p),
              child: builtChild,
            ),
          ),
        );
      },
    );
  }

  void _openHostDialog(BuildContext context) {
    showTactileDialog<void>(
      context: context,
      builder: (_) => _HostEditDialog(
        currentHost: widget.host,
        onSave: widget.onChangeHost,
      ),
    );
  }

  void _openGuideDialog(BuildContext context) {
    showTactileDialog<void>(
      context: context,
      builder: (_) => const QuickGuideDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Expand to full viewport and anchor top so screen transitions never jump from center to top.
    return SizedBox.expand(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape =
                constraints.maxWidth > constraints.maxHeight &&
                constraints.maxWidth >= 560;

            if (isLandscape) {
              return Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 115,
                      child: _buildIdentityPanel(context, compact: true),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 85,
                      child: _buildLaunchPanel(context, compact: true),
                    ),
                  ],
                ),
              );
            }

            return Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildIdentityPanel(context, compact: false),
                    const SizedBox(height: 14),
                    _buildLaunchPanel(context, compact: false),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIdentityPanel(BuildContext context, {required bool compact}) {
    final (wsLabel, wsColor) = switch (widget.connectionState) {
      RobotConnectionState.connected => ('Terhubung', AppColors.accentOnline),
      RobotConnectionState.connecting => ('Menghubungkan...', AppColors.accentAmber),
      RobotConnectionState.disconnected => ('Terputus', AppColors.accentDanger),
    };

    final hasBattery = widget.batteryV != null &&
        widget.batteryV!.isFinite &&
        widget.batteryV! > 0;
    final lowBattery = hasBattery && widget.batteryV! < 6.6;
    final batteryText =
        hasBattery ? '${widget.batteryV!.toStringAsFixed(2)} V' : '--.- V';
    final batteryDotColor = !hasBattery
        ? AppColors.inkSecondary
        : (lowBattery ? AppColors.accentDanger : AppColors.accentOnline);
    final batteryTextColor =
        lowBattery ? AppColors.accentDanger : AppColors.inkPrimary;

    final topSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            RecessedWell(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              borderRadius: 6,
              child: const Text(
                'ESP32 Line Follower',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
            TactileKeycap(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              onPressed: () => _openHostDialog(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.host,
                    style: AppTextStyles.monoValue(
                      size: 11,
                      color: AppColors.inkSecondary,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const AppIcon(
                    AppIconName.edit,
                    size: 12,
                    color: AppColors.inkSecondary,
                  ),
                ],
              ),
            ),
            TactileKeycap(
              variant: widget.isFullscreen
                  ? KeycapVariant.active
                  : KeycapVariant.normal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              onPressed: widget.onToggleFullscreen,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    widget.isFullscreen
                        ? AppIconName.minimize
                        : AppIconName.maximize,
                    size: 13,
                    color: widget.isFullscreen
                        ? AppColors.surfaceElevated
                        : AppColors.inkPrimary,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Layar Penuh',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 8 : 12),
        Text(
          'Dashboard Kontrol Robot',
          style: AppTextStyles.startTitle(compact: compact),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: compact ? 11.5 : 13,
              height: 1.45,
              color: AppColors.inkSecondary,
            ),
            children: const [
              TextSpan(
                text:
                    'Panel untuk menggerakkan robot secara manual lewat layar HP atau menjalankan mode ikuti garis otomatis. Pastikan perangkat sudah terhubung ke Wi-Fi ',
              ),
              TextSpan(
                text: 'ESP32-Robot-LF',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
              TextSpan(text: '.'),
            ],
          ),
        ),
      ],
    );

    final statusBox = RecessedWell(
      padding: EdgeInsets.all(compact ? 8 : 10),
      borderRadius: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('STATUS SISTEM', style: AppTextStyles.microLabel(size: 10.5)),
          const SizedBox(height: 6),
          _StatusRow(
            dotColor: wsColor,
            icon: AppIconName.wifi,
            label: 'Koneksi Robot',
            value: wsLabel,
            valueColor: wsColor,
          ),
          const SizedBox(height: 6),
          _StatusRow(
            dotColor: AppColors.accentOnline,
            icon: AppIconName.shield,
            label: 'Status Awal',
            value: widget.currentRobotMode.bootLabel,
            valueColor: AppColors.inkPrimary,
          ),
          const SizedBox(height: 6),
          _StatusRow(
            dotColor: batteryDotColor,
            icon: AppIconName.battery,
            label: 'Baterai',
            value: batteryText,
            valueColor: batteryTextColor,
          ),
        ],
      ),
    );

    final animatedTop = _stagger(step: 0, child: topSection);
    final animatedStatus = _stagger(step: 1, child: statusBox);

    return ElevatedPanel(
      padding: EdgeInsets.all(compact ? 12 : 16),
      borderRadius: 12,
      child: compact
          ? LayoutBuilder(
              builder: (_, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      animatedTop,
                      const SizedBox(height: 10),
                      animatedStatus,
                    ],
                  ),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                animatedTop,
                const SizedBox(height: 14),
                animatedStatus,
              ],
            ),
    );
  }

  Widget _buildLaunchPanel(BuildContext context, {required bool compact}) {
    final topControls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text('PILIH MODE AWAL', style: AppTextStyles.microLabel(size: 10.5)),
            TactileKeycap(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              onPressed: () => _openGuideDialog(context),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIconName.info, size: 14, color: AppColors.inkPrimary),
                  SizedBox(width: 6),
                  Text(
                    'Panduan Singkat',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TactileSegmentedControl<RobotMode>(
          selectedValue: widget.selectedTargetMode,
          onSelected: widget.onSelectTargetMode,
          verticalItem: true,
          borderRadius: 10,
          itemBorderRadius: 7,
          iconSize: 18,
          labelSize: 12.5,
          itemPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          options: const [
            TactileSegmentOption(
              value: RobotMode.stop,
              label: 'STOP',
              icon: AppIconName.stop,
              activeVariant: KeycapVariant.stopMode,
            ),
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
        ),
        const SizedBox(height: 10),
        RecessedWell(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          borderRadius: 8,
          child: Row(
            children: [
              Text('Mode Dipilih', style: AppTextStyles.microLabel()),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AnimatedSwitcher(
                    duration: AppMotion.fast,
                    switchInCurve: AppMotion.easeOut,
                    switchOutCurve: AppMotion.easeOut,
                    transitionBuilder: (child, anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.2),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      widget.selectedTargetMode.summaryLabel,
                      key: ValueKey(widget.selectedTargetMode),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: AppTextStyles.monoValue(size: 11.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final launchButton = TactileKeycap(
      variant: KeycapVariant.active,
      borderRadius: 10,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 12 : 14),
      onPressed: widget.onLaunchCockpit,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Buka Kontrol',
            style: AppTextStyles.btnLabel(
              size: compact ? 13.5 : 15,
              color: AppColors.surfaceElevated,
            ),
          ),
          const AppIcon(
            AppIconName.arrowRight,
            size: 18,
            color: AppColors.surfaceElevated,
          ),
        ],
      ),
    );

    final animatedControls = _stagger(step: 2, child: topControls);
    final animatedLaunch = _stagger(step: 3, child: launchButton);

    return ElevatedPanel(
      padding: EdgeInsets.all(compact ? 12 : 16),
      borderRadius: 12,
      child: compact
          ? LayoutBuilder(
              builder: (_, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      animatedControls,
                      const SizedBox(height: 12),
                      animatedLaunch,
                    ],
                  ),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                animatedControls,
                const SizedBox(height: 16),
                animatedLaunch,
              ],
            ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.dotColor,
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final Color dotColor;
  final AppIconName icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return ElevatedPanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      borderRadius: 6,
      child: Row(
        children: [
          AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
            ),
          ),
          const SizedBox(width: 8),
          AppIcon(icon, size: 15, color: AppColors.inkPrimary),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: AppTextStyles.monoValue(size: 11.5, color: valueColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _HostEditDialog extends StatefulWidget {
  const _HostEditDialog({
    required this.currentHost,
    required this.onSave,
  });

  final String currentHost;
  final ValueChanged<String> onSave;

  @override
  State<_HostEditDialog> createState() => _HostEditDialogState();
}

class _HostEditDialogState extends State<_HostEditDialog> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentHost);
    _focusNode = FocusNode();
    // Wait until dialog scale animation completes before summoning Android IME to prevent inset flash.
    Future<void>.delayed(const Duration(milliseconds: 210), () {
      if (mounted && !_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final normalized = normalizeRobotHost(_controller.text);
    if (!isValidRobotHost(normalized)) {
      setState(() => _error = 'Format IP/host tidak valid (contoh: 192.168.4.1)');
      return;
    }
    widget.onSave(normalized);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderHover),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.shadowInkMedium,
                        offset: Offset(0, 10),
                        blurRadius: 24,
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Alamat Host Robot',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Default SoftAP ESP32 adalah 192.168.4.1. Ubah hanya untuk simulasi lokal.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      RecessedWell(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        child: TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          style: AppTextStyles.monoValue(size: 13.5),
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: kDefaultRobotHost,
                          ),
                          onSubmitted: (_) => _submit(),
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentDanger,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          TactileKeycap(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            onPressed: () {
                              _controller.text = kDefaultRobotHost;
                              setState(() => _error = null);
                            },
                            child: const Text(
                              'Default',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TactileKeycap(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text(
                                  'Batal',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TactileKeycap(
                                variant: KeycapVariant.active,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                onPressed: _submit,
                                child: Text(
                                  'Hubungkan',
                                  style: AppTextStyles.btnLabel(
                                    size: 12,
                                    color: AppColors.surfaceElevated,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
