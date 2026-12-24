import 'package:flutter/material.dart';
import '../models/smart_home_models.dart';
import '../services/esp32_client.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings initialSettings;
  final Esp32Client client;
  final StorageService storage;

  const SettingsScreen({
    super.key,
    required this.initialSettings,
    required this.client,
    required this.storage,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  late final TextEditingController _apiKeyController;
  String? _statusMessage;
  bool _isTesting = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialSettings.baseUrl);
    _apiKeyController = TextEditingController(text: widget.initialSettings.apiKey);
  }

  @override
  void dispose() {
    _urlController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _statusMessage = null;
    });
    try {
      final status = await widget.client.fetchStatus(_urlController.text);
      if (!mounted) return;
      setState(
        () => _statusMessage =
            'Connected to ${status.hostname}.local (${status.ip}), ${status.channels.length} channels',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Connection failed: $e');
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  Future<void> _save() async {
    final settings = AppSettings(
      baseUrl: _urlController.text.trim().isEmpty
          ? 'http://zaplite.local'
          : _urlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
    );
    await widget.storage.saveSettings(settings);
    if (!mounted) return;
    Navigator.pop(context, settings);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controller Settings')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'ESP32 Address',
                hintText: 'http://zaplite.local',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _apiKeyController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'X-API-Key',
                hintText: 'Shared secret from secrets.h',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _isTesting ? null : _testConnection,
              icon: const Icon(Icons.network_check),
              label: Text(_isTesting ? 'Checking...' : 'Test Connection'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _save,
              child: const Text('Save Settings'),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 16),
              Text(_statusMessage!),
            ],
          ],
        ),
      ),
    );
  }
}
