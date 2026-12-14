import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models/robot_models.dart';
import 'screens/cockpit_screen.dart';
import 'screens/preflight_screen.dart';
import 'services/robot_socket.dart';
import 'services/wifi_binder.dart';
import 'theme/app_theme.dart';
import 'widgets/intro_splash.dart';
import 'widgets/tactile_controls.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.bgChassis,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.bgChassis,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const LfControllerApp());
}

class LfControllerApp extends StatelessWidget {
  const LfControllerApp({
    super.key,
    this.autoConnect = true,
    this.showIntro = true,
  });

  final bool autoConnect;
  final bool showIntro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LF Controller',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: RobotShell(autoConnect: autoConnect, showIntro: showIntro),
    );
  }
}

class RobotShell extends StatefulWidget {
  const RobotShell({
    super.key,
    this.autoConnect = true,
    this.showIntro = true,
  });

  final bool autoConnect;
  final bool showIntro;

  @override
  State<RobotShell> createState() => _RobotShellState();
}

class _RobotShellState extends State<RobotShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const int _telemetrySyncLockMs = 400;

  late final RobotSocket _socket;
  late final AnimationController _homeEntranceCtrl;
  final GlobalKey _homeLogoSlotKey = GlobalKey();

  late bool _showingIntro = widget.showIntro;
  bool _inCockpit = false;
  RobotMode _preflightTargetMode = RobotMode.stop;
  RobotConnectionState _connectionState = RobotConnectionState.disconnected;

  RobotMode _mode = RobotMode.stop;
  int _pwmLimit = kDefaultPwmLimit;
  List<int> _sensors = const [0, 0, 0, 0, 0];
  double _lineError = 0.0;
  double _motorLeft = 0.0;
  double _motorRight = 0.0;
  int _throttle = 0;
  int _steering = 0;

  bool _ledFront = false;
  bool _ledRear = false;
  bool _ledStrobe = false;
  int _strobePattern = 1;
  double? _batteryV;
  PidParams _pid = PidParams.defaults;

  bool _isFullscreen = false;
  bool _isDraggingPwm = false;
  bool _pidPopoverOpen = false;
  bool _standbyHintActive = false;

  int _modeSyncLockUntil = 0;
  int _pwmSyncLockUntil = 0;
  int _ledSyncLockUntil = 0;
  Timer? _standbyHintTimer;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _homeEntranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    if (!widget.showIntro) {
      _homeEntranceCtrl.value = 1.0;
    }

    _socket = RobotSocket(
      onConnectionChange: _handleConnectionChange,
      onTelemetry: _applyTelemetry,
    );

    if (widget.autoConnect) {
      unawaited(_startPlatformAndSocket());
    }
  }

  Future<void> _startPlatformAndSocket() async {
    await WifiBinder.bindToWifi();
    if (mounted) {
      _socket.connect();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _resetManualDrive();
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.detached) {
        unawaited(WifiBinder.unbindWifi());
      }
    } else if (state == AppLifecycleState.resumed && widget.autoConnect) {
      unawaited(WifiBinder.bindToWifi());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _standbyHintTimer?.cancel();
    _homeEntranceCtrl.dispose();
    _socket.dispose();
    unawaited(WifiBinder.unbindWifi());
    super.dispose();
  }

  void _handleConnectionChange(RobotConnectionState next) {
    if (!mounted) return;
    setState(() => _connectionState = next);
  }

  void _syncOrientation() {
    if (!_isAndroid) return;
    final needsLandscape = _inCockpit && _mode == RobotMode.manual;
    if (needsLandscape) {
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
      );
    } else {
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
      );
    }
  }

  void _toggleFullscreen() {
    final next = !_isFullscreen;
    setState(() => _isFullscreen = next);
    if (_isAndroid) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(
          next ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
        ),
      );
    }
  }

  void _resetManualDrive() {
    if (_throttle != 0 || _steering != 0) {
      setState(() {
        _throttle = 0;
        _steering = 0;
      });
    }
    _socket.setManualDrive(0, 0);
  }

  void _setRobotMode(RobotMode target, {bool sendToRobot = true}) {
    if (_mode != target) {
      _resetManualDrive();
    }
    setState(() => _mode = target);
    _syncOrientation();

    if (sendToRobot) {
      _modeSyncLockUntil =
          DateTime.now().millisecondsSinceEpoch + _telemetrySyncLockMs;
      _socket.sendMode(target);
    }
  }

  void _triggerEmergencyStop() {
    _resetManualDrive();
    _modeSyncLockUntil =
        DateTime.now().millisecondsSinceEpoch + _telemetrySyncLockMs;
    setState(() {
      _mode = RobotMode.stop;
      _motorLeft = 0;
      _motorRight = 0;
    });
    _syncOrientation();
    _socket.sendEmergencyStop();
  }

  void _flashStandbyHint() {
    _standbyHintTimer?.cancel();
    setState(() => _standbyHintActive = true);
    _standbyHintTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _standbyHintActive = false);
      }
    });
  }

  void _setDrive({int? throttle, int? steering}) {
    final nextT = throttle ?? _throttle;
    final nextS = steering ?? _steering;
    if (nextT == _throttle && nextS == _steering) return;
    setState(() {
      _throttle = nextT;
      _steering = nextS;
    });
    _socket.setManualDrive(nextT, nextS);
  }

  void _setPwmLimit(int value, {required bool sendToRobot}) {
    final clamped = value.clamp(0, 100);
    final changed = clamped != _pwmLimit;
    setState(() => _pwmLimit = clamped);
    if (sendToRobot && changed) {
      _pwmSyncLockUntil =
          DateTime.now().millisecondsSinceEpoch + _telemetrySyncLockMs;
      _socket.sendPwmLimit(clamped);
    }
  }

  void _sendLed({
    required bool front,
    required bool rear,
    required bool strobe,
    required int pattern,
  }) {
    final nextPattern = clampStrobePattern(pattern);
    _ledSyncLockUntil =
        DateTime.now().millisecondsSinceEpoch + _telemetrySyncLockMs;
    setState(() {
      _ledFront = front;
      _ledRear = rear;
      _ledStrobe = strobe;
      _strobePattern = nextPattern;
    });
    _socket.sendLed(
      front: front,
      rear: rear,
      strobe: strobe,
      strobePattern: nextPattern,
    );
  }

  void _applyPid(PidParams nextPid) {
    setState(() => _pid = nextPid);
    _socket.sendPid(nextPid);
  }

  void _applyTelemetry(TelemetryMessage msg) {
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;

    var nextMode = _mode;
    if (msg.mode == _mode) {
      _modeSyncLockUntil = 0;
    } else if (now >= _modeSyncLockUntil) {
      nextMode = msg.mode;
    }

    var nextPwm = _pwmLimit;
    if (msg.pwmLimit == _pwmLimit) {
      _pwmSyncLockUntil = 0;
    } else if (!_isDraggingPwm && now >= _pwmSyncLockUntil) {
      nextPwm = msg.pwmLimit;
    }

    var nextFront = _ledFront;
    var nextRear = _ledRear;
    var nextStrobe = _ledStrobe;
    var nextPattern = _strobePattern;
    if (msg.ledFront == _ledFront &&
        msg.ledRear == _ledRear &&
        msg.ledStrobe == _ledStrobe &&
        msg.ledStrobePattern == _strobePattern) {
      _ledSyncLockUntil = 0;
    } else if (now >= _ledSyncLockUntil) {
      nextFront = msg.ledFront;
      nextRear = msg.ledRear;
      nextStrobe = msg.ledStrobe;
      nextPattern = msg.ledStrobePattern;
    }

    final modeChanged = nextMode != _mode;
    if (modeChanged) {
      _resetManualDrive();
    }

    setState(() {
      _mode = nextMode;
      _pwmLimit = nextPwm;
      _sensors = msg.sensors;
      _lineError = msg.lineError;
      _motorLeft = msg.motorLeft;
      _motorRight = msg.motorRight;
      _ledFront = nextFront;
      _ledRear = nextRear;
      _ledStrobe = nextStrobe;
      _strobePattern = nextPattern;
      _batteryV = msg.batteryV;
      if (!_pidPopoverOpen) {
        _pid = msg.pid;
      }
    });

    if (modeChanged) {
      _syncOrientation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: AppColors.bgChassis,
      // Keep background chassis stable when Android IME opens over dialogs/popovers.
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: reduceMotion
                ? const Duration(milliseconds: 140)
                : AppMotion.screen,
            reverseDuration: reduceMotion
                ? const Duration(milliseconds: 140)
                : AppMotion.screen,
            switchInCurve: Curves.linear,
            switchOutCurve: Curves.linear,
            // Tight StackFit.expand prevents Preflight's scroll container from centering during switch.
            layoutBuilder: (currentChild, previousChildren) {
              return Stack(
                fit: StackFit.expand,
                alignment: Alignment.topCenter,
                children: [
                  ...previousChildren,
                  ?currentChild,
                ],
              );
            },
            transitionBuilder: (child, anim) {
              // Buka Kontrol (->) slides rightward; Kembali (<-) slides leftward.
              return buildSequentialFadeThrough(
                child: child,
                animation: anim,
                reduceMotion: reduceMotion,
                enterSlideOffset: Offset(_inCockpit ? -0.06 : 0.06, 0),
                exitSlideOffset: Offset(_inCockpit ? 0.04 : -0.04, 0),
                enterScale: 0.98,
              );
            },
            child: _inCockpit
                ? CockpitScreen(
                    key: const ValueKey('cockpit'),
                    connectionState: _connectionState,
                    mode: _mode,
                    pwmLimit: _pwmLimit,
                    sensors: _sensors,
                    lineError: _lineError,
                    motorLeft: _motorLeft,
                    motorRight: _motorRight,
                    throttle: _throttle,
                    steering: _steering,
                    ledFront: _ledFront,
                    ledRear: _ledRear,
                    ledStrobe: _ledStrobe,
                    strobePattern: _strobePattern,
                    batteryV: _batteryV,
                    pid: _pid,
                    isFullscreen: _isFullscreen,
                    standbyHintActive: _standbyHintActive,
                    onBackPreflight: () {
                      _homeEntranceCtrl.value = 1.0;
                      _triggerEmergencyStop();
                      setState(() => _inCockpit = false);
                      _syncOrientation();
                    },
                    onToggleFullscreen: _toggleFullscreen,
                    onSelectMode: (m) => _setRobotMode(m, sendToRobot: true),
                    onEmergencyStop: _triggerEmergencyStop,
                    onThrottleChanged: (t) => _setDrive(throttle: t),
                    onSteeringChanged: (s) => _setDrive(steering: s),
                    onKeyboardDriveChanged: (t, s) =>
                        _setDrive(throttle: t, steering: s),
                    onInactiveManualAttempt: _flashStandbyHint,
                    onPwmChanged: (v) => _setPwmLimit(v, sendToRobot: true),
                    onPwmDragStart: () => _isDraggingPwm = true,
                    onPwmDragEnd: () => _isDraggingPwm = false,
                    onSendLed: _sendLed,
                    onApplyPid: _applyPid,
                    onPidPopoverChanged: (open) => _pidPopoverOpen = open,
                  )
                : PreflightScreen(
                    key: const ValueKey('preflight'),
                    host: _socket.host,
                    connectionState: _connectionState,
                    currentRobotMode: _mode,
                    selectedTargetMode: _preflightTargetMode,
                    batteryV: _batteryV,
                    isFullscreen: _isFullscreen,
                    entranceAnimation: _homeEntranceCtrl,
                    logoSlotKey: _homeLogoSlotKey,
                    hideDockedLogo: _showingIntro,
                    onSelectTargetMode: (m) =>
                        setState(() => _preflightTargetMode = m),
                    onChangeHost: (nextHost) {
                      _socket.setHost(nextHost);
                      setState(() {});
                    },
                    onToggleFullscreen: _toggleFullscreen,
                    onLaunchCockpit: () {
                      _homeEntranceCtrl.value = 1.0;
                      setState(() => _inCockpit = true);
                      _setRobotMode(_preflightTargetMode, sendToRobot: true);
                    },
                  ),
          ),
          if (_showingIntro)
            IntroSplash(
              targetLogoKey: _homeLogoSlotKey,
              onMorphStart: () {
                if (mounted && _homeEntranceCtrl.value < 1.0) {
                  _homeEntranceCtrl.forward();
                }
              },
              onCompleted: () {
                if (mounted) {
                  setState(() => _showingIntro = false);
                }
              },
            ),
        ],
      ),
    );
  }
}
