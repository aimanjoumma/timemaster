import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:timemaster/screens/home_screen.dart';
import 'package:timemaster/services/db.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize FFI for Windows
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  
  // Initialize database
  await AppDb.instance.init();
  
  if (!Platform.isAndroid && !Platform.isIOS) {
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow();
    await windowManager.setSize(const Size(800, 600));
    await windowManager.center();
    await windowManager.show();
  }
  
  runApp(const TimeMasterApp());
}

class TimeMasterApp extends StatelessWidget {
  const TimeMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TimeMaster',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}