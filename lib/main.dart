
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:robot_arm/robotBloc/robot_bloc.dart';

import 'core/network/robot_websocket_client.dart';
import 'dashboard.dart';


void main() {
  final client = RobotWebSocketClient();

  runApp(
    BlocProvider(
      create: (_) => RobotBloc(client),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const RobotControlPage(),
    );
  }
}
