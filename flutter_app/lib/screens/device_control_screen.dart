import 'package:flutter/material.dart';
import '../models/smart_home_models.dart';
import '../services/esp32_client.dart';

class DeviceControlScreen extends StatefulWidget {
  final SmartDevice device;
  final String apiKey;
  final Esp32Client client;

  const DeviceControlScreen({
    super.key,
    required this.device,
    required this.apiKey,
    required this.client,
  });

  @override
  State<DeviceControlScreen> createState() => _DeviceControlScreenState();
}

class _DeviceControlScreenState extends State<DeviceControlScreen> {
  bool? _isOn;
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final status = await widget.client.fetchStatus(widget.device.baseUrl);
      if (!mounted) return;
      setState(() => _isOn = status.channelState(widget.device.channelId));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendAction(String action) async {
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final newState = await widget.client.sendRelayCommand(
        baseUrl: widget.device.baseUrl,
        channelId: widget.device.channelId,
        action: action,
        apiKey: widget.apiKey,
      );
      if (!mounted) return;
      setState(() => _isOn = newState);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading || _isSending ? null : _loadStatus,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Channel ${widget.device.channelId} • ${widget.device.baseUrl}',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              const CircularProgressIndicator()
            else
              Column(
                children: [
                  Icon(
                    Icons.power_settings_new,
                    size: 72,
                    color: _isOn == null
                        ? Colors.grey
                        : (_isOn! ? Colors.green : Colors.red),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isOn == null ? 'Status Unknown' : (_isOn! ? 'ON' : 'OFF'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSending ? null : () => _sendAction('on'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    child: const Text('Turn ON', style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSending ? null : () => _sendAction('off'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    child: const Text('Turn OFF', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isSending ? null : () => _sendAction('toggle'),
                child: const Text('Toggle'),
              ),
            ),
            if (_isSending) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
