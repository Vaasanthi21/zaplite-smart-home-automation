import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/esp32_client.dart';
import 'services/storage_service.dart';

void main() {
  runApp(const ZapliteApp());
}

class ZapliteApp extends StatelessWidget {
  final Esp32Client? client;
  final StorageService? storage;

  const ZapliteApp({
    super.key,
    this.client,
    this.storage,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zaplite Smart Home',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: HomeScreen(
        client: client ?? Esp32Client(),
        storage: storage ?? StorageService(),
      ),
    );
  }
}
