import 'package:material_ui/material_ui.dart';

import '../models/robot_models.dart';
import '../services/robot_socket.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/popovers.dart';
import '../widgets/tactile_controls.dart';

class PreflightScreen extends StatelessWidget {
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

  void _openHostDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: AppColors.modalBackdrop,
      builder: (_) => _HostEditDialog(
        currentHost: host,
        onSave: onChangeHost,
      ),
    );
  }

  void _openGuideDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: AppColors.modalBackdrop,
      builder: (_) => const QuickGuideDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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

          return SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildIdentityPanel(context, compact: false),
                const SizedBox(height: 14),
                _buildLaunchPanel(context, compact: false),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildIdentityPanel(BuildContext context, {required bool compact}) {
    final (wsLabel, wsColor) = switch (connectionState) {
      RobotConnectionState.connected => ('Terhubung', AppColors.accentOnline),
      RobotConnectionState.connecting => ('Menghubungkan...', AppColors.accentAmber),
      RobotConnectionState.disconnected => ('Terputus', AppColors.accentDanger),
    };

    final hasBattery = batteryV != null && batteryV!.isFinite && batteryV! > 0;
    final lowBattery = hasBattery && batteryV! < 6.6;
    final batteryText = hasBattery ? '${batteryV!.toStringAsFixed(2)} V' : '--.- V';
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
                    host,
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
              variant:
                  isFullscreen ? KeycapVariant.active : KeycapVariant.normal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              onPressed: onToggleFullscreen,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    isFullscreen
                        ? AppIconName.minimize
                        : AppIconName.maximize,
                    size: 13,
                    color: isFullscreen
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
            value: currentRobotMode.bootLabel,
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
                      topSection,
                      const SizedBox(height: 10),
                      statusBox,
                    ],
                  ),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                topSection,
                const SizedBox(height: 14),
                statusBox,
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
        RecessedWell(
          padding: const EdgeInsets.all(6),
          borderRadius: 10,
          child: Row(
            children: [
              Expanded(
                child: _PreflightModeBtn(
                  icon: AppIconName.stop,
                  label: 'STOP',
                  selected: selectedTargetMode == RobotMode.stop,
                  selectedVariant: KeycapVariant.stopMode,
                  onTap: () => onSelectTargetMode(RobotMode.stop),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PreflightModeBtn(
                  icon: AppIconName.manual,
                  label: 'Manual',
                  selected: selectedTargetMode == RobotMode.manual,
                  selectedVariant: KeycapVariant.active,
                  onTap: () => onSelectTargetMode(RobotMode.manual),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PreflightModeBtn(
                  icon: AppIconName.auto,
                  label: 'Otomatis',
                  selected: selectedTargetMode == RobotMode.auto,
                  selectedVariant: KeycapVariant.active,
                  onTap: () => onSelectTargetMode(RobotMode.auto),
                ),
              ),
            ],
          ),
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
                child: Text(
                  selectedTargetMode.summaryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.monoValue(size: 11.5),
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
      onPressed: onLaunchCockpit,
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
                      topControls,
                      const SizedBox(height: 12),
                      launchButton,
                    ],
                  ),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                topControls,
                const SizedBox(height: 16),
                launchButton,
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
          Container(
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

class _PreflightModeBtn extends StatelessWidget {
  const _PreflightModeBtn({
    required this.icon,
    required this.label,
    required this.selected,
    required this.selectedVariant,
    required this.onTap,
  });

  final AppIconName icon;
  final String label;
  final bool selected;
  final KeycapVariant selectedVariant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.surfaceElevated : AppColors.inkPrimary;
    return TactileKeycap(
      variant: selected ? selectedVariant : KeycapVariant.normal,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 18, color: fg),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.btnLabel(size: 12.5, color: fg),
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
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentHost);
  }

  @override
  void dispose() {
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
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Row(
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
    );
  }
}
