import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lf_controller/main.dart';
import 'package:lf_controller/models/robot_models.dart';
import 'package:lf_controller/widgets/intro_splash.dart';

void main() {
  group('ClientMessage JSON encoding', () {
    test('encodes mode, stop, move, pwm_limit, led, and pid contracts', () {
      expect(
        jsonDecode(ClientMessage.mode(RobotMode.auto)),
        {'type': 'mode', 'mode': 'AUTO'},
      );
      expect(jsonDecode(ClientMessage.stop()), {'type': 'stop'});
      expect(
        jsonDecode(ClientMessage.move(throttle: 150, steering: -140)),
        {'type': 'move', 'throttle': 100, 'steering': -100},
      );
      expect(
        jsonDecode(ClientMessage.pwmLimit(120)),
        {'type': 'pwm_limit', 'value': 100},
      );
      expect(
        jsonDecode(
          ClientMessage.led(
            front: true,
            rear: false,
            strobe: true,
            strobePattern: 9,
          ),
        ),
        {
          'type': 'led',
          'front': true,
          'rear': false,
          'strobe': true,
          'strobe_pattern': 1,
        },
      );
      expect(
        jsonDecode(ClientMessage.pid(const PidParams(kp: 35, ki: 0.5, kd: 14))),
        {'type': 'pid', 'kp': 35.0, 'ki': 0.5, 'kd': 14.0},
      );
    });
  });

  group('TelemetryMessage.tryParse', () {
    test('parses valid ESP32 telemetry payload', () {
      const payload = '''
      {
        "type": "telemetry",
        "mode": "AUTO",
        "pwm_limit": 75,
        "sensors": [0, 1, 1, 0, 0],
        "line_error": -0.5,
        "motor_left": 55,
        "motor_right": 75,
        "led_front": true,
        "led_rear": false,
        "led_strobe": true,
        "led_strobe_pattern": 3,
        "battery_v": 7.85,
        "pid": { "kp": 48.0, "ki": 0.8, "kd": 22.0 }
      }
      ''';

      final msg = TelemetryMessage.tryParse(payload);
      expect(msg, isNotNull);
      expect(msg!.mode, RobotMode.auto);
      expect(msg.pwmLimit, 75);
      expect(msg.sensors, [0, 1, 1, 0, 0]);
      expect(msg.lineError, -0.5);
      expect(msg.ledStrobe, isTrue);
      expect(msg.ledStrobePattern, 3);
      expect(msg.batteryV, 7.85);
      expect(findMatchingPidPreset(msg.pid)?.label, 'Tikungan Tajam');
    });

    test('rejects malformed JSON and invalid sensor tuples without throwing', () {
      expect(TelemetryMessage.tryParse('{broken json'), isNull);
      expect(TelemetryMessage.tryParse('{"type":"other"}'), isNull);
      expect(
        TelemetryMessage.tryParse(
          '{"type":"telemetry","mode":"STOP","pwm_limit":80,"sensors":[0,1,2,0,0],"line_error":0,"motor_left":0,"motor_right":0,"led_front":false,"led_rear":false,"battery_v":7.4,"pid":{"kp":35,"ki":0.5,"kd":14}}',
        ),
        isNull,
      );
    });
  });

  group('Robot host validation', () {
    test('accepts IPv4, IPv4:port, and cleans ws/http prefixes', () {
      expect(normalizeRobotHost(' ws://192.168.4.1/ws '), '192.168.4.1');
      expect(isValidRobotHost('192.168.4.1'), isTrue);
      expect(isValidRobotHost('192.168.4.1:8080'), isTrue);
      expect(isValidRobotHost('localhost:3000'), isTrue);
      expect(isValidRobotHost('999.168.4.1'), isFalse);
      expect(isValidRobotHost('192.168.4.1:99999'), isFalse);
      expect(isValidRobotHost(''), isFalse);
    });
  });

  testWidgets('Landscape 844x390: Preflight -> Cockpit Manual, Lights & PID popovers without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const LfControllerApp(autoConnect: false, showIntro: false),
    );
    expect(find.text('Dashboard Kontrol Robot'), findsOneWidget);

    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Kontrol'));
    await tester.pumpAndSettle();

    expect(find.text('Maju / Mundur'), findsOneWidget);
    expect(find.text('Belok'), findsOneWidget);
    expect(find.text('Sensor Garis (S1 - S5)'), findsOneWidget);

    await tester.tap(find.text('Lampu'));
    await tester.pumpAndSettle();
    expect(find.text('Kontrol Lampu'), findsOneWidget);

    await tester.tap(find.text('Atur PID'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan PID'), findsOneWidget);
  });

  testWidgets('Portrait 390x844: Auto works in portrait and Manual triggers Portrait Guard', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const LfControllerApp(autoConnect: false, showIntro: false),
    );
    await tester.tap(find.text('Otomatis'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Kontrol'));
    await tester.pumpAndSettle();

    expect(find.text('Sensor Garis (S1 - S5)'), findsOneWidget);
    expect(find.text('Adaptif'), findsOneWidget);

    await tester.tap(find.text('Manual'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Putar HP ke Landscape'), findsOneWidget);
  });

  testWidgets('Portrait 390x844: returning from Cockpit to Preflight stays top-anchored without vertical jump', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const LfControllerApp(autoConnect: false, showIntro: false),
    );
    final initialTop = tester.getTopLeft(find.text('Dashboard Kontrol Robot')).dy;

    await tester.tap(find.text('Buka Kontrol'));
    await tester.pumpAndSettle();

    await tester.tap(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'TactileKeycap').first);
    await tester.pump(const Duration(milliseconds: 60));
    final midTransitionTop =
        tester.getTopLeft(find.text('Dashboard Kontrol Robot')).dy;

    await tester.pumpAndSettle();
    final settledTop = tester.getTopLeft(find.text('Dashboard Kontrol Robot')).dy;

    // Must not start centered (~+120px lower) and jump upward when transition finishes.
    expect((midTransitionTop - initialTop).abs(), lessThan(16.0));
    expect((settledTop - initialTop).abs(), lessThan(1.0));
  });

  testWidgets('Host edit dialog opens cleanly and closes without Material Dialog shadow artifact', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const LfControllerApp(autoConnect: false, showIntro: false),
    );
    await tester.tap(find.text('192.168.4.1'));
    await tester.pumpAndSettle(const Duration(milliseconds: 260));

    expect(find.text('Alamat Host Robot'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Alamat Host Robot'), findsNothing);
  });

  testWidgets('Lights popover has no full-screen dark scrim and switches cleanly to PID', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const LfControllerApp(autoConnect: false, showIntro: false),
    );
    await tester.tap(find.text('Buka Kontrol'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lampu'));
    await tester.pumpAndSettle();
    expect(find.text('Kontrol Lampu'), findsOneWidget);

    final scrimFinder = find.byWidgetPredicate((widget) {
      if (widget is Container && widget.color == const Color(0x1416171A)) {
        return true;
      }
      return false;
    });
    expect(scrimFinder, findsNothing);

    await tester.tap(find.text('Atur PID'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan PID'), findsOneWidget);
  });

  testWidgets('IntroSplash morphs logo into Home badge once and first Buka Kontrol never replays Home stagger', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LfControllerApp(autoConnect: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('LF CONTROLLER'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Kontrol Robot'), findsOneWidget);
    expect(find.text('LF CONTROLLER'), findsNothing);
    expect(find.byType(RobotEmblem), findsOneWidget);

    final homeTitleYBeforeExit =
        tester.getTopLeft(find.text('Dashboard Kontrol Robot')).dy;

    // First-ever transition Home -> Cockpit must NOT remount/replay Home stagger.
    await tester.tap(find.text('Buka Kontrol'));
    await tester.pump(const Duration(milliseconds: 30));
    final homeTitleYDuringExit =
        tester.getTopLeft(find.text('Dashboard Kontrol Robot')).dy;
    expect((homeTitleYDuringExit - homeTitleYBeforeExit).abs(), lessThan(2.0));

    await tester.pumpAndSettle();
    expect(find.text('Sensor Garis (S1 - S5)'), findsOneWidget);

    await tester.tap(
      find
          .byWidgetPredicate((w) => w.runtimeType.toString() == 'TactileKeycap')
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Kontrol Robot'), findsOneWidget);
    expect(find.text('LF CONTROLLER'), findsNothing);
    expect(find.byType(RobotEmblem), findsOneWidget);
  });
}
