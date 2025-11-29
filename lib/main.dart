import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/app.dart';
import 'src/services/db_service.dart';
import 'src/services/auth_service.dart';
import 'src/services/mqtt_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DBService.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => MqttService()),
      ],
      child: const MyApp(),
    ),
  );
}
