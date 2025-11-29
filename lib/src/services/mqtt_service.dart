import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

enum ElevatorStatus { detenido, subiendo, bajando }

class MqttService extends ChangeNotifier {
  MqttServerClient? _client;
  bool _connecting = false;
  Timer? _reconnectTimer;

  ElevatorStatus _status = ElevatorStatus.detenido;
  int _pisoActual = 0;
  bool _emergenciaActiva = false;

  String? _lastError;

  final String _topicCommandTx = 'tecnoacceso/elevator/cmd';
  final String _topicStatusRx = 'tecnoacceso/elevator/status';

  ElevatorStatus get status => _status;
  int get pisoActual => _pisoActual;
  bool get emergenciaActiva => _emergenciaActiva;

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  bool get isConnecting => _connecting;
  String? get lastError => _lastError;

  Future<void> connect() async {
    if (_connecting || isConnected) return;

    _connecting = true;
    _lastError = null;
    notifyListeners();

    _client = MqttServerClient.withPort(
      'ws://broker.hivemq.com/mqtt', // 👈 incluye esquema y path /mqtt
      'tecnoacceso_${DateTime.now().millisecondsSinceEpoch}',
      8000, // puerto WebSocket demo de HiveMQ
    );

    _client!
      ..useWebSocket = true // usamos WebSocket
      ..port = 8000 // protocolo WS público de HiveMQ
      ..keepAlivePeriod = 20
      ..logging(on: kDebugMode)
      ..onConnected = _onConnected
      ..onDisconnected = _onDisconnected;

    try {
      debugPrint('🔌 Conectando a MQTT...');
      await _client!.connect();
      debugPrint('✅ Conectado a MQTT');
    } catch (e) {
      debugPrint('❌ Error al conectar MQTT: $e');
      _client?.disconnect();
      _connecting = false;
      _lastError = 'Error al conectar MQTT: $e';
      notifyListeners();
      return;
    }

    // Si llegó aquí, intentó conectar. Revisamos si quedó conectado:
    _connecting = false;
    if (!isConnected) {
      _lastError =
          'No se pudo establecer conexión (estado: ${_client?.connectionStatus?.state})';
    }
    notifyListeners();
  }

  void _onConnected() {
    debugPrint('✅ onConnected MQTT, suscribiendo a $_topicStatusRx');

    _client!.subscribe(_topicStatusRx, MqttQos.atMostOnce);

    _client!.updates?.listen((events) {
      if (events.isEmpty) return;

      final recMess = events.first.payload as MqttPublishMessage;
      final topic = events.first.topic;
      final payload =
          MqttPublishPayload.bytesToStringAsString(recMess.payload.message);

      debugPrint('📥 MQTT [$topic] $payload');
      _handleMessage(topic, payload);
    });

    notifyListeners();
  }

  void _onDisconnected() {
    debugPrint('⚠ MQTT desconectado');
    _connecting = false;
    // No hacemos reconexión automática todavía para no confundir
    notifyListeners();
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _client?.disconnect();
    notifyListeners();
  }

  void _handleMessage(String topic, String msg) {
    if (topic == _topicStatusRx) {
      try {
        final data = jsonDecode(msg);

        final String st = (data['status'] ?? 'stop').toString();
        switch (st.toLowerCase()) {
          case 'up':
            _status = ElevatorStatus.subiendo;
            break;
          case 'down':
            _status = ElevatorStatus.bajando;
            break;
          default:
            _status = ElevatorStatus.detenido;
        }

        _pisoActual = (data['floor'] ?? 0) as int;
        _emergenciaActiva =
            (data['emergency'] ?? false).toString().toLowerCase() == 'true';
      } catch (e) {
        debugPrint('⚠ Error parseando status MQTT: $e');
      }
      notifyListeners();
    }
  }

  void _publishCommand(String cmd) {
    if (!isConnected || _client == null) {
      debugPrint('⚠ No se puede publicar, MQTT no conectado');
      return;
    }

    final builder = MqttClientPayloadBuilder()..addString(cmd);

    debugPrint('📤 MQTT $_topicCommandTx => $cmd');

    _client!.publishMessage(
      _topicCommandTx,
      MqttQos.atMostOnce,
      builder.payload!,
    );
  }

  void subir() {
    _publishCommand('UP');
    _status = ElevatorStatus.subiendo;
    notifyListeners();
  }

  void bajar() {
    _publishCommand('DOWN');
    _status = ElevatorStatus.bajando;
    notifyListeners();
  }

  void detener() {
    _publishCommand('STOP');
    _status = ElevatorStatus.detenido;
    notifyListeners();
  }

  void activarEmergencia() {
    _publishCommand('EMERGENCY_ON');
    _emergenciaActiva = true;
    _status = ElevatorStatus.detenido;
    notifyListeners();
  }

  void desactivarEmergencia() {
    _publishCommand('EMERGENCY_OFF');
    _emergenciaActiva = false;
    notifyListeners();
  }
}
