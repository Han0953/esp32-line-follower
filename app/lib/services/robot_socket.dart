import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/robot_models.dart';

enum RobotConnectionState { connecting, connected, disconnected }

class RobotSocket {
  RobotSocket({
    required this.onConnectionChange,
    required this.onTelemetry,
    String initialHost = kDefaultRobotHost,
  }) : _host = normalizeRobotHost(initialHost);

  static const Duration _reconnectDelay = Duration(milliseconds: 1000);
  // 100 ms heartbeat keeps the ESP32 400 ms manual-mode watchdog alive while a thumb pad is held.
  static const Duration _heartbeatInterval = Duration(milliseconds: 100);

  final void Function(RobotConnectionState state) onConnectionChange;
  final void Function(TelemetryMessage telemetry) onTelemetry;

  String _host;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;

  int _generation = 0;
  int _throttle = 0;
  int _steering = 0;
  bool _isOpen = false;
  bool _disposed = false;

  String get host => _host;

  void connect() {
    if (_disposed) return;
    _clearReconnectTimer();
    _closeChannelSilently();

    final gen = ++_generation;
    _isOpen = false;
    onConnectionChange(RobotConnectionState.connecting);

    final uri = Uri.parse('ws://$_host/ws');
    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      _subscription = channel.stream.listen(
        (dynamic data) {
          if (_disposed || gen != _generation) return;
          if (data is! String) return;
          final parsed = TelemetryMessage.tryParse(data);
          if (parsed != null) {
            onTelemetry(parsed);
          }
        },
        onError: (_) => _handleDisconnect(gen),
        onDone: () => _handleDisconnect(gen),
        cancelOnError: true,
      );

      channel.ready.then((_) {
        if (_disposed || gen != _generation) return;
        _isOpen = true;
        onConnectionChange(RobotConnectionState.connected);
      }).catchError((_) {
        _handleDisconnect(gen);
      });
    } catch (_) {
      _handleDisconnect(gen);
    }
  }

  void setHost(String nextHost) {
    final normalized = normalizeRobotHost(nextHost);
    if (normalized.isEmpty || normalized == _host) return;
    _host = normalized;
    _throttle = 0;
    _steering = 0;
    _stopHeartbeat();
    connect();
  }

  bool sendRaw(String payload) {
    final ch = _channel;
    if (!_isOpen || ch == null) return false;
    try {
      ch.sink.add(payload);
      return true;
    } catch (_) {
      return false;
    }
  }

  bool sendMode(RobotMode mode) => sendRaw(ClientMessage.mode(mode));

  bool sendPwmLimit(int value) => sendRaw(ClientMessage.pwmLimit(value));

  bool sendLed({
    required bool front,
    required bool rear,
    required bool strobe,
    required int strobePattern,
  }) =>
      sendRaw(
        ClientMessage.led(
          front: front,
          rear: rear,
          strobe: strobe,
          strobePattern: strobePattern,
        ),
      );

  bool sendPid(PidParams params) => sendRaw(ClientMessage.pid(params));

  void setManualDrive(int nextThrottle, int nextSteering) {
    final clampedThrottle = nextThrottle.clamp(-100, 100);
    final clampedSteering = nextSteering.clamp(-100, 100);
    final changed =
        clampedThrottle != _throttle || clampedSteering != _steering;

    _throttle = clampedThrottle;
    _steering = clampedSteering;

    if (changed) {
      sendRaw(ClientMessage.move(throttle: _throttle, steering: _steering));
    }

    if (_throttle != 0 || _steering != 0) {
      _ensureHeartbeat();
    } else {
      _stopHeartbeat();
    }
  }

  void sendEmergencyStop() {
    _throttle = 0;
    _steering = 0;
    _stopHeartbeat();
    sendRaw(ClientMessage.stop());
  }

  void dispose() {
    _disposed = true;
    _generation++;
    _clearReconnectTimer();
    _stopHeartbeat();
    _closeChannelSilently();
  }

  void _ensureHeartbeat() {
    if (_heartbeatTimer != null) return;
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (_throttle == 0 && _steering == 0) {
        _stopHeartbeat();
        return;
      }
      sendRaw(ClientMessage.move(throttle: _throttle, steering: _steering));
    });
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  void _handleDisconnect(int gen) {
    if (_disposed || gen != _generation) return;
    _isOpen = false;
    _stopHeartbeat();
    _closeChannelSilently();
    onConnectionChange(RobotConnectionState.disconnected);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed || _reconnectTimer != null) return;
    _reconnectTimer = Timer(_reconnectDelay, () {
      _reconnectTimer = null;
      connect();
    });
  }

  void _clearReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _closeChannelSilently() {
    final sub = _subscription;
    _subscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        unawaited(ch.sink.close());
      } catch (_) {
      }
    }
  }
}
