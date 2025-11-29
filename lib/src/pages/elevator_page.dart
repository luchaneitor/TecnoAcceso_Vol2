import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/mqtt_service.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';

class ElevatorPage extends StatefulWidget {
  const ElevatorPage({super.key});

  @override
  State<ElevatorPage> createState() => _ElevatorPageState();
}

class _ElevatorPageState extends State<ElevatorPage> {
  List<Map<String, dynamic>> _movimientos = [];
  bool _cargandoHistorial = false;

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    setState(() {
      _cargandoHistorial = true;
    });

    final auth = context.read<AuthService>();

    final data = await DBService.getUltimosMovimientos(
      usuarioFiltrado: auth.isAdmin ? null : auth.currentUser!.username,
      limit: 50,
    );

    setState(() {
      _movimientos = data;
      _cargandoHistorial = false;
    });
  }

  Future<void> _registrarMovimiento(
      String accion, int piso, String detalle) async {
    final auth = context.read<AuthService>();
    final user = auth.currentUser!;
    await DBService.insertMovimiento(
      accion: accion,
      usuario: user.username,
      dependencia: user.dependencia,
      piso: piso,
      detalle: detalle,
    );
    await _cargarHistorial();
  }

  String _statusText(ElevatorStatus status) {
    switch (status) {
      case ElevatorStatus.subiendo:
        return 'Subiendo';
      case ElevatorStatus.bajando:
        return 'Bajando';
      case ElevatorStatus.detenido:
      default:
        return 'Detenido';
    }
  }

  Color _statusColor(ElevatorStatus status) {
    switch (status) {
      case ElevatorStatus.subiendo:
        return Colors.green;
      case ElevatorStatus.bajando:
        return Colors.orange;
      case ElevatorStatus.detenido:
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryBlue = Color(0xFF1565C0);
    final mqtt = context.watch<MqttService>();
    final auth = context.watch<AuthService>();
    final user = auth.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tecnoacceso',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () {
              auth.logout();
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFE3F2FD),
              Color(0xFFFFFFFF),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              // Info de usuario + conexión
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: primaryBlue.withOpacity(0.15),
                    child: Icon(
                      auth.isAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.nombre,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${user.tipo.toUpperCase()} • ${user.dependencia}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            mqtt.isConnected
                                ? Icons.wifi
                                : (mqtt.isConnecting
                                    ? Icons.wifi_find
                                    : Icons.wifi_off),
                            size: 18,
                            color: mqtt.isConnected
                                ? Colors.green
                                : Colors.redAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            mqtt.isConnected
                                ? 'Conectado'
                                : (mqtt.isConnecting
                                    ? 'Conectando...'
                                    : 'Desconectado'),
                            style: TextStyle(
                              fontSize: 12,
                              color: mqtt.isConnected
                                  ? Colors.green
                                  : Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 28,
                        child: ElevatedButton(
                          onPressed: () {
                            if (mqtt.isConnected) {
                              mqtt.disconnect();
                            } else {
                              mqtt.connect();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: Colors.white,
                            foregroundColor: primaryBlue,
                            elevation: 0,
                            side: BorderSide(
                              color: primaryBlue.withOpacity(0.4),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            mqtt.isConnected ? 'Desconectar' : 'Conectar',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
              const SizedBox(height: 12),

              if (mqtt.lastError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      mqtt.lastError!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),

              // Tarjeta estado del elevador
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estado del elevador',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  _statusColor(mqtt.status).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  mqtt.status == ElevatorStatus.subiendo
                                      ? Icons.arrow_upward
                                      : mqtt.status == ElevatorStatus.bajando
                                          ? Icons.arrow_downward
                                          : Icons.stop_circle_outlined,
                                  size: 18,
                                  color: _statusColor(mqtt.status),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _statusText(mqtt.status),
                                  style: TextStyle(
                                    color: _statusColor(mqtt.status),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: primaryBlue.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.circle,
                                  size: 12,
                                  color: primaryBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Piso ${mqtt.pisoActual}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Text(
                            'Emergencia: ',
                            style: TextStyle(fontSize: 14),
                          ),
                          Text(
                            mqtt.emergenciaActiva ? 'ACTIVA' : 'Normal',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: mqtt.emergenciaActiva
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Controles
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Column(
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Controles',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: mqtt.isConnected
                                ? () async {
                                    mqtt.subir();
                                    await _registrarMovimiento(
                                      'SUBIR',
                                      mqtt.pisoActual,
                                      'Subir elevador',
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.arrow_upward),
                            label: const Text('Subir'),
                          ),
                          ElevatedButton.icon(
                            onPressed: mqtt.isConnected
                                ? () async {
                                    mqtt.bajar();
                                    await _registrarMovimiento(
                                      'BAJAR',
                                      mqtt.pisoActual,
                                      'Bajar elevador',
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.arrow_downward),
                            label: const Text('Bajar'),
                          ),
                          ElevatedButton.icon(
                            onPressed: mqtt.isConnected
                                ? () async {
                                    mqtt.detener();
                                    await _registrarMovimiento(
                                      'DETENER',
                                      mqtt.pisoActual,
                                      'Detener elevador',
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.stop),
                            label: const Text('Detener'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: mqtt.emergenciaActiva
                              ? Colors.red
                              : Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: mqtt.isConnected
                            ? () async {
                                if (mqtt.emergenciaActiva) {
                                  mqtt.desactivarEmergencia();
                                  await _registrarMovimiento(
                                    'EMERGENCIA_OFF',
                                    mqtt.pisoActual,
                                    'Quitar emergencia',
                                  );
                                } else {
                                  mqtt.activarEmergencia();
                                  await _registrarMovimiento(
                                    'EMERGENCIA_ON',
                                    mqtt.pisoActual,
                                    'Activar emergencia',
                                  );
                                }
                              }
                            : null,
                        icon: const Icon(Icons.warning_amber_rounded),
                        label: Text(
                          mqtt.emergenciaActiva
                              ? 'Quitar Emergencia'
                              : 'Activar Emergencia',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Historial
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.isAdmin
                              ? 'Historial de movimientos (todos)'
                              : 'Tus últimos movimientos',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: _cargandoHistorial
                              ? const Center(
                                  child: CircularProgressIndicator(),
                                )
                              : _movimientos.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Sin movimientos todavía',
                                        style: TextStyle(
                                          color: Colors.black54,
                                          fontSize: 13,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      itemCount: _movimientos.length,
                                      itemBuilder: (context, index) {
                                        final mov = _movimientos[index];
                                        return ListTile(
                                          dense: true,
                                          leading: Icon(
                                            Icons.history,
                                            color: primaryBlue.withOpacity(0.8),
                                            size: 20,
                                          ),
                                          title: Text(
                                            '${mov['accion']} - Piso ${mov['piso']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                          subtitle: Text(
                                            '${mov['usuario']} (${mov['dependencia']})\n${mov['timestamp']}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
