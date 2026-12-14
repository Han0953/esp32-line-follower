import 'dart:convert';

const String kDefaultRobotHost = '192.168.4.1';
const int kDefaultPwmLimit = 80;

enum RobotMode {
  stop('STOP', 'STOP', 'Berhenti (STOP)', 'STOP (Berhenti)'),
  auto('AUTO', 'Otomatis', 'Otomatis', 'Otomatis (Ikuti Garis)'),
  manual('MANUAL', 'Manual', 'Manual', 'Manual (Kontrol HP)');

  const RobotMode(
    this.wireValue,
    this.shortLabel,
    this.bootLabel,
    this.summaryLabel,
  );

  final String wireValue;
  final String shortLabel;
  final String bootLabel;
  final String summaryLabel;

  static RobotMode? tryParse(Object? raw) {
    if (raw is! String) return null;
    switch (raw.toUpperCase()) {
      case 'STOP':
        return RobotMode.stop;
      case 'AUTO':
        return RobotMode.auto;
      case 'MANUAL':
        return RobotMode.manual;
      default:
        return null;
    }
  }
}

class PidParams {
  const PidParams({
    required this.kp,
    required this.ki,
    required this.kd,
  });

  static const PidParams defaults = PidParams(kp: 35.0, ki: 0.5, kd: 14.0);

  final double kp;
  final double ki;
  final double kd;

  bool matches(PidParams other) {
    return (kp - other.kp).abs() < 1e-4 &&
        (ki - other.ki).abs() < 1e-4 &&
        (kd - other.kd).abs() < 1e-4;
  }

  String get compactSummary => '${_fmt(kp)} / ${_fmt(ki)} / ${_fmt(kd)}';

  static String _fmt(double v) {
    final s = v.toStringAsFixed(3);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

class PidPreset {
  const PidPreset({
    required this.id,
    required this.label,
    required this.detail,
    required this.params,
  });

  final String id;
  final String label;
  final String detail;
  final PidParams params;
}

const List<PidPreset> kPidPresets = [
  PidPreset(
    id: 'balanced',
    label: 'Standar',
    detail: 'Kp 35 / Ki 0.5 / Kd 14',
    params: PidParams(kp: 35.0, ki: 0.5, kd: 14.0),
  ),
  PidPreset(
    id: 'precision',
    label: 'Tikungan Tajam',
    detail: 'Kp 48 / Ki 0.8 / Kd 22',
    params: PidParams(kp: 48.0, ki: 0.8, kd: 22.0),
  ),
  PidPreset(
    id: 'highspeed',
    label: 'Lintasan Lurus',
    detail: 'Kp 26 / Ki 0.2 / Kd 18',
    params: PidParams(kp: 26.0, ki: 0.2, kd: 18.0),
  ),
];

PidPreset? findMatchingPidPreset(PidParams params) {
  for (final preset in kPidPresets) {
    if (preset.params.matches(params)) {
      return preset;
    }
  }
  return null;
}

class StrobePatternOption {
  const StrobePatternOption({required this.id, required this.label});

  final int id;
  final String label;
}

const List<StrobePatternOption> kStrobePatterns = [
  StrobePatternOption(id: 1, label: 'Patroli'),
  StrobePatternOption(id: 2, label: 'Bergantian'),
  StrobePatternOption(id: 3, label: 'Cepat'),
  StrobePatternOption(id: 4, label: 'Kilat'),
  StrobePatternOption(id: 5, label: 'Silang'),
];

int clampStrobePattern(int? raw) {
  if (raw != null && raw >= 1 && raw <= 5) {
    return raw;
  }
  return 1;
}

String strobePatternLabel(int patternId) {
  for (final option in kStrobePatterns) {
    if (option.id == patternId) {
      return option.label;
    }
  }
  return 'Patroli';
}

class ClientMessage {
  static String mode(RobotMode mode) =>
      jsonEncode({'type': 'mode', 'mode': mode.wireValue});

  static String stop() => jsonEncode({'type': 'stop'});

  static String move({required int throttle, required int steering}) =>
      jsonEncode({
        'type': 'move',
        'throttle': throttle.clamp(-100, 100),
        'steering': steering.clamp(-100, 100),
      });

  static String pwmLimit(int value) =>
      jsonEncode({'type': 'pwm_limit', 'value': value.clamp(0, 100)});

  static String led({
    required bool front,
    required bool rear,
    required bool strobe,
    required int strobePattern,
  }) =>
      jsonEncode({
        'type': 'led',
        'front': front,
        'rear': rear,
        'strobe': strobe,
        'strobe_pattern': clampStrobePattern(strobePattern),
      });

  static String pid(PidParams params) => jsonEncode({
        'type': 'pid',
        'kp': params.kp,
        'ki': params.ki,
        'kd': params.kd,
      });
}

class TelemetryMessage {
  const TelemetryMessage({
    required this.mode,
    required this.pwmLimit,
    required this.sensors,
    required this.lineError,
    required this.motorLeft,
    required this.motorRight,
    required this.ledFront,
    required this.ledRear,
    required this.ledStrobe,
    required this.ledStrobePattern,
    required this.batteryV,
    required this.pid,
  });

  final RobotMode mode;
  final int pwmLimit;
  final List<int> sensors;
  final double lineError;
  final double motorLeft;
  final double motorRight;
  final bool ledFront;
  final bool ledRear;
  final bool ledStrobe;
  final int ledStrobePattern;
  final double batteryV;
  final PidParams pid;

  static TelemetryMessage? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['type'] != 'telemetry') return null;

      final mode = RobotMode.tryParse(decoded['mode']);
      final pwmLimit = _asNum(decoded['pwm_limit']);
      final sensorsRaw = decoded['sensors'];
      final lineError = _asNum(decoded['line_error']);
      final motorLeft = _asNum(decoded['motor_left']);
      final motorRight = _asNum(decoded['motor_right']);
      final ledFront = decoded['led_front'];
      final ledRear = decoded['led_rear'];
      final ledStrobeRaw = decoded['led_strobe'];
      final ledStrobePatternRaw = decoded['led_strobe_pattern'];
      final batteryV = _asNum(decoded['battery_v']);
      final pidRaw = decoded['pid'];

      if (mode == null ||
          pwmLimit == null ||
          sensorsRaw is! List ||
          sensorsRaw.length != 5 ||
          lineError == null ||
          motorLeft == null ||
          motorRight == null ||
          ledFront is! bool ||
          ledRear is! bool ||
          batteryV == null ||
          pidRaw is! Map<String, dynamic>) {
        return null;
      }

      final sensors = <int>[];
      for (final item in sensorsRaw) {
        if (item is int && (item == 0 || item == 1)) {
          sensors.add(item);
        } else {
          return null;
        }
      }

      final kp = _asNum(pidRaw['kp']);
      final ki = _asNum(pidRaw['ki']);
      final kd = _asNum(pidRaw['kd']);
      if (kp == null || ki == null || kd == null) return null;

      final ledStrobe = ledStrobeRaw is bool ? ledStrobeRaw : false;
      final ledStrobePattern =
          ledStrobePatternRaw is num ? clampStrobePattern(ledStrobePatternRaw.toInt()) : 1;

      return TelemetryMessage(
        mode: mode,
        pwmLimit: pwmLimit.round().clamp(0, 100),
        sensors: List<int>.unmodifiable(sensors),
        lineError: lineError.toDouble(),
        motorLeft: motorLeft.toDouble(),
        motorRight: motorRight.toDouble(),
        ledFront: ledFront,
        ledRear: ledRear,
        ledStrobe: ledStrobe,
        ledStrobePattern: ledStrobePattern,
        batteryV: batteryV.toDouble(),
        pid: PidParams(
          kp: kp.toDouble(),
          ki: ki.toDouble(),
          kd: kd.toDouble(),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static num? _asNum(Object? value) {
    if (value is num && value.isFinite) return value;
    return null;
  }
}

String normalizeRobotHost(String raw) {
  var cleaned = raw.trim();
  cleaned = cleaned.replaceFirst(RegExp(r'^(ws|wss|http|https)://', caseSensitive: false), '');
  cleaned = cleaned.replaceFirst(RegExp(r'/.*$'), '');
  return cleaned;
}

bool isValidRobotHost(String raw) {
  final hostPort = normalizeRobotHost(raw);
  if (hostPort.isEmpty || hostPort.contains(RegExp(r'\s'))) {
    return false;
  }
  final parts = hostPort.split(':');
  if (parts.length > 2) return false;

  final host = parts[0];
  if (host.isEmpty) return false;

  if (parts.length == 2) {
    final port = int.tryParse(parts[1]);
    if (port == null || port < 1 || port > 65535) return false;
  }

  final ipv4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$').firstMatch(host);
  if (ipv4 != null) {
    for (var i = 1; i <= 4; i++) {
      final octet = int.tryParse(ipv4.group(i) ?? '');
      if (octet == null || octet < 0 || octet > 255) return false;
    }
    return true;
  }

  return RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(host);
}
