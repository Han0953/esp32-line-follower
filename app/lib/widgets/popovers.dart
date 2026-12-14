import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/robot_models.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';
import 'tactile_controls.dart';

class LightsPopoverPanel extends StatelessWidget {
  const LightsPopoverPanel({
    super.key,
    required this.ledFront,
    required this.ledRear,
    required this.ledStrobe,
    required this.strobePattern,
    required this.onSendLed,
    required this.onClose,
  });

  final bool ledFront;
  final bool ledRear;
  final bool ledStrobe;
  final int strobePattern;
  final void Function({
    required bool front,
    required bool rear,
    required bool strobe,
    required int pattern,
  }) onSendLed;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final activeCount =
        (ledFront ? 1 : 0) + (ledRear ? 1 : 0) + (ledStrobe ? 1 : 0);

    return _PopoverShell(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kontrol Lampu',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                Text(
                  '$activeCount/3 Menyala',
                  style: AppTextStyles.monoValue(
                    size: 11,
                    color: AppColors.inkSecondary,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Divider(height: 1, color: AppColors.borderHairline),
            const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 138,
                    child: RecessedWell(
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _LightToggleRow(
                            icon: AppIconName.headlight,
                            title: 'Lampu Depan',
                            subtitle: 'LED Putih',
                            isOn: ledFront,
                            activeVariant: KeycapVariant.ledOn,
                            onTap: () => onSendLed(
                              front: !ledFront,
                              rear: ledRear,
                              strobe: ledStrobe,
                              pattern: strobePattern,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _LightToggleRow(
                            icon: AppIconName.taillight,
                            title: 'Lampu Belakang',
                            subtitle: 'LED Merah',
                            isOn: ledRear,
                            activeVariant: KeycapVariant.ledOn,
                            onTap: () => onSendLed(
                              front: ledFront,
                              rear: !ledRear,
                              strobe: ledStrobe,
                              pattern: strobePattern,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _LightToggleRow(
                            icon: AppIconName.strobe,
                            title: 'Strobo Biru',
                            subtitle: 'Pola: ${strobePatternLabel(strobePattern)}',
                            isOn: ledStrobe,
                            activeVariant: KeycapVariant.active,
                            onTap: () => onSendLed(
                              front: ledFront,
                              rear: ledRear,
                              strobe: !ledStrobe,
                              pattern: strobePattern,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 82,
                    child: RecessedWell(
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
                              'Pola Strobo',
                              style: AppTextStyles.microLabel(size: 10.5),
                            ),
                          ),
                          const SizedBox(height: 4),
                          for (final pat in kStrobePatterns) ...[
                            TactileKeycap(
                              variant: pat.id == strobePattern
                                  ? KeycapVariant.active
                                  : KeycapVariant.normal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              borderRadius: 5,
                              onPressed: () => onSendLed(
                                front: ledFront,
                                rear: ledRear,
                                strobe: true,
                                pattern: pat.id,
                              ),
                              child: Text(
                                pat.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (pat.id != kStrobePatterns.last.id)
                              const SizedBox(height: 4),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    TactileKeycap(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      onPressed: () => onSendLed(
                        front: false,
                        rear: false,
                        strobe: false,
                        pattern: strobePattern,
                      ),
                      child: const Text(
                        'Matikan Semua',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TactileKeycap(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      onPressed: () => onSendLed(
                        front: true,
                        rear: true,
                        strobe: true,
                        pattern: strobePattern,
                      ),
                      child: const Text(
                        'Semua ON',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                TactileKeycap(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  onPressed: onClose,
                  child: const Text(
                    'Tutup',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LightToggleRow extends StatelessWidget {
  const _LightToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isOn,
    required this.activeVariant,
    required this.onTap,
  });

  final AppIconName icon;
  final String title;
  final String subtitle;
  final bool isOn;
  final KeycapVariant activeVariant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isOn ? AppColors.surfaceElevated : AppColors.inkPrimary;
    final subColor = isOn
        ? AppColors.surfaceElevated.withValues(alpha: 0.85)
        : AppColors.inkSecondary;

    return TactileKeycap(
      variant: isOn ? activeVariant : KeycapVariant.normal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      onPressed: onTap,
      child: Row(
        children: [
          AppIcon(icon, size: 15, color: fg),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    height: 1.15,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: subColor, height: 1.15),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isOn ? 'ON' : 'OFF',
            style: AppTextStyles.monoValue(size: 10, color: fg),
          ),
          const SizedBox(width: 4),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOn ? AppColors.surfaceElevated : AppColors.borderKeycap,
            ),
          ),
        ],
      ),
    );
  }
}

class PidPopoverPanel extends StatefulWidget {
  const PidPopoverPanel({
    super.key,
    required this.initialPid,
    required this.onApply,
    required this.onClose,
  });

  final PidParams initialPid;
  final ValueChanged<PidParams> onApply;
  final VoidCallback onClose;

  @override
  State<PidPopoverPanel> createState() => _PidPopoverPanelState();
}

class _PidPopoverPanelState extends State<PidPopoverPanel> {
  late final TextEditingController _kpCtrl;
  late final TextEditingController _kiCtrl;
  late final TextEditingController _kdCtrl;

  bool _dropdownOpen = false;
  String _selectedPresetId = 'balanced';
  String _presetLabel = 'Standar';
  String _feedback = '';
  Color _feedbackColor = AppColors.accentOnline;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    _kpCtrl = TextEditingController(text: '${widget.initialPid.kp}');
    _kiCtrl = TextEditingController(text: '${widget.initialPid.ki}');
    _kdCtrl = TextEditingController(text: '${widget.initialPid.kd}');
    _syncPresetFromParams(widget.initialPid);
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _kpCtrl.dispose();
    _kiCtrl.dispose();
    _kdCtrl.dispose();
    super.dispose();
  }

  void _syncPresetFromParams(PidParams params) {
    final match = findMatchingPidPreset(params);
    _selectedPresetId = match?.id ?? 'custom';
    _presetLabel = match?.label ?? 'Kustom';
  }

  void _onManualEdit() {
    final kp = double.tryParse(_kpCtrl.text.replaceAll(',', '.'));
    final ki = double.tryParse(_kiCtrl.text.replaceAll(',', '.'));
    final kd = double.tryParse(_kdCtrl.text.replaceAll(',', '.'));
    if (kp != null && ki != null && kd != null) {
      setState(() {
        _syncPresetFromParams(PidParams(kp: kp, ki: ki, kd: kd));
      });
    }
  }

  void _selectPreset(PidPreset preset) {
    setState(() {
      _selectedPresetId = preset.id;
      _presetLabel = preset.label;
      _kpCtrl.text = '${preset.params.kp}';
      _kiCtrl.text = '${preset.params.ki}';
      _kdCtrl.text = '${preset.params.kd}';
      _dropdownOpen = false;
    });
  }

  void _handleApply() {
    final kp = double.tryParse(_kpCtrl.text.replaceAll(',', '.'));
    final ki = double.tryParse(_kiCtrl.text.replaceAll(',', '.'));
    final kd = double.tryParse(_kdCtrl.text.replaceAll(',', '.'));

    if (kp == null ||
        ki == null ||
        kd == null ||
        !kp.isFinite ||
        !ki.isFinite ||
        !kd.isFinite) {
      setState(() {
        _feedback = 'Angka tidak valid';
        _feedbackColor = AppColors.accentDanger;
      });
      return;
    }

    final next = PidParams(
      kp: double.parse(kp.clamp(0.0, 250.0).toStringAsFixed(2)),
      ki: double.parse(ki.clamp(0.0, 50.0).toStringAsFixed(3)),
      kd: double.parse(kd.clamp(0.0, 250.0).toStringAsFixed(2)),
    );

    widget.onApply(next);
    _feedbackTimer?.cancel();
    setState(() {
      _syncPresetFromParams(next);
      _feedback = 'Tersimpan';
      _feedbackColor = AppColors.accentOnline;
    });
    _feedbackTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() => _feedback = '');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _PopoverShell(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pengaturan PID',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                if (_feedback.isNotEmpty)
                  Text(
                    _feedback,
                    style: AppTextStyles.monoValue(
                      size: 11.5,
                      color: _feedbackColor,
                      weight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const Divider(height: 1, color: AppColors.borderHairline),
            const SizedBox(height: 8),
            Text('Preset', style: AppTextStyles.microLabel()),
            const SizedBox(height: 4),
            TactileKeycap(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              onPressed: () => setState(() => _dropdownOpen = !_dropdownOpen),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _presetLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _dropdownOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 150),
                    child: const AppIcon(
                      AppIconName.chevronDown,
                      size: 14,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: AppMotion.popover,
              curve: AppMotion.easeOut,
              alignment: Alignment.topCenter,
              child: _dropdownOpen
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.borderHover),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < kPidPresets.length; i++) ...[
                              _PresetOptionTile(
                                preset: kPidPresets[i],
                                selected: kPidPresets[i].id == _selectedPresetId,
                                onTap: () => _selectPreset(kPidPresets[i]),
                              ),
                              if (i < kPidPresets.length - 1)
                                const Divider(
                                  height: 1,
                                  color: AppColors.borderHairline,
                                ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PidNumberField(
                    label: 'Kp',
                    controller: _kpCtrl,
                    onChanged: _onManualEdit,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PidNumberField(
                    label: 'Ki',
                    controller: _kiCtrl,
                    onChanged: _onManualEdit,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PidNumberField(
                    label: 'Kd',
                    controller: _kdCtrl,
                    onChanged: _onManualEdit,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TactileKeycap(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  onPressed: widget.onClose,
                  child: Text('Tutup', style: AppTextStyles.btnLabel(size: 12)),
                ),
                const SizedBox(width: 8),
                TactileKeycap(
                  variant: KeycapVariant.active,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  onPressed: _handleApply,
                  child: Text(
                    'Simpan',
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
      ),
    );
  }
}

class _PresetOptionTile extends StatefulWidget {
  const _PresetOptionTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final PidPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PresetOptionTile> createState() => _PresetOptionTileState();
}

class _PresetOptionTileState extends State<_PresetOptionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? AppColors.surfaceRecessed
        : (_hovered ? AppColors.surfaceHover : AppColors.surfaceElevated);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          color: bg,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.preset.label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  Text(
                    widget.preset.detail,
                    style: AppTextStyles.monoValue(
                      size: 10,
                      color: AppColors.inkSecondary,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Opacity(
                opacity: widget.selected ? 1.0 : 0.0,
                child: const AppIcon(
                  AppIconName.check,
                  size: 14,
                  color: AppColors.accentActive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PidNumberField extends StatelessWidget {
  const _PidNumberField({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.microLabel()),
        const SizedBox(height: 3),
        RecessedWell(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          borderRadius: 6,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppTextStyles.monoValue(size: 13),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 6),
            ),
            onChanged: (_) => onChanged(),
          ),
        ),
      ],
    );
  }
}

class QuickGuideDialog extends StatelessWidget {
  const QuickGuideDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: _PopoverShell(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Panduan Singkat Penggunaan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        TactileKeycap(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text(
                            'Tutup',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: AppColors.borderHairline),
                    const SizedBox(height: 10),
                    const RecessedWell(
                      padding: EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _GuideRow(
                            icon: AppIconName.manual,
                            color: AppColors.accentActive,
                            title: 'Mode Manual (Landscape): ',
                            body:
                                'Gunakan jempol kiri untuk maju/mundur dan jempol kanan untuk belok kiri/kanan. Saat tombol dilepas, robot otomatis berhenti.',
                          ),
                          SizedBox(height: 10),
                          _GuideRow(
                            icon: AppIconName.auto,
                            color: AppColors.accentActive,
                            title: 'Mode Otomatis (Portrait / Landscape): ',
                            body:
                                'Robot mengikuti garis hitam dengan kecepatan adaptif (cepat di lurus, melambat di tikungan). Bisa juga diaktifkan lewat tombol fisik di robot.',
                          ),
                          SizedBox(height: 10),
                          _GuideRow(
                            icon: AppIconName.sliders,
                            color: AppColors.accentAmber,
                            title: 'Atur PID: ',
                            body:
                                'Mengatur kehalusan belok mode Otomatis: Kp (respons belok), Ki (koreksi penyimpangan lama), dan Kd (peredam goyangan). Pilih preset atau ubah angka lalu tekan Simpan.',
                          ),
                          SizedBox(height: 10),
                          _GuideRow(
                            icon: AppIconName.lights,
                            color: AppColors.accentOnline,
                            title: 'Lampu & Kecepatan: ',
                            body:
                                'Buka menu Lampu untuk Lampu Depan, Belakang, dan 5 pola Strobo Biru, serta geser slider untuk membatasi kecepatan motor.',
                          ),
                          SizedBox(height: 10),
                          _GuideRow(
                            icon: AppIconName.stop,
                            color: AppColors.accentDanger,
                            title: 'Tombol STOP: ',
                            body:
                                'Tekan kapan saja di layar (atau tombol fisik saat mode Otomatis) untuk langsung mematikan kedua motor.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final AppIconName icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AppIcon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.inkPrimary,
              ),
              children: [
                TextSpan(
                  text: title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: body),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PopoverShell extends StatelessWidget {
  const _PopoverShell({
    required this.child,
    this.padding = const EdgeInsets.all(10),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderHover, width: 1),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowInkMedium,
              offset: Offset(0, 10),
              blurRadius: 24,
              spreadRadius: -4,
            ),
            BoxShadow(
              color: AppColors.shadowInkSoft,
              offset: Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
