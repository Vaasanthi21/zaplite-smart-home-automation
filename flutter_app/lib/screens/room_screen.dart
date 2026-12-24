import 'package:flutter/material.dart';
import '../models/smart_home_models.dart';
import '../services/esp32_client.dart';
import 'device_control_screen.dart';

class RoomScreen extends StatefulWidget {
  final Room room;
  final AppSettings settings;
  final Esp32Client client;
  final Esp32Status? initialStatus;
  final Future<void> Function(Room updatedRoom) onRoomUpdated;

  const RoomScreen({
    super.key,
    required this.room,
    required this.settings,
    required this.client,
    required this.initialStatus,
    required this.onRoomUpdated,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  late Room _room;
  Esp32Status? _status;

  @override
  void initState() {
    super.initState();
    _room = widget.room;
    _status = widget.initialStatus;
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    try {
      final status = await widget.client.fetchStatus(widget.settings.baseUrl);
      if (!mounted) return;
      setState(() => _status = status);
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = null);
    }
  }

  IconData _iconForType(DeviceType type) {
    switch (type) {
      case DeviceType.light:
        return Icons.lightbulb_outline;
      case DeviceType.fan:
        return Icons.air;
      case DeviceType.socket:
        return Icons.power_outlined;
      case DeviceType.appliance:
        return Icons.electrical_services;
    }
  }

  Future<void> _showAddDeviceDialog() async {
    final nameCtrl = TextEditingController();
    final channelCtrl = TextEditingController(text: '0');
    DeviceType selectedType = DeviceType.appliance;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Device'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Device name'),
              ),
              TextField(
                controller: channelCtrl,
                decoration: const InputDecoration(labelText: 'Relay channel ID (0, 1, 2...)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DeviceType>(
                value: selectedType,
                decoration: const InputDecoration(labelText: 'Device type'),
                items: DeviceType.values
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase())))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedType = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      final channelId = int.tryParse(channelCtrl.text.trim()) ?? 0;
      final newDevice = SmartDevice(
        id: 'dev-${DateTime.now().millisecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        type: selectedType,
        baseUrl: widget.settings.baseUrl,
        channelId: channelId,
      );
      final updated = _room.copyWith(devices: [..._room.devices, newDevice]);
      setState(() => _room = updated);
      await widget.onRoomUpdated(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_room.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshStatus,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDeviceDialog,
        tooltip: 'Add device',
        child: const Icon(Icons.add),
      ),
      body: _room.devices.isEmpty
          ? const Center(child: Text('No devices in this room yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _room.devices.length,
              itemBuilder: (context, index) {
                final device = _room.devices[index];
                final isOn = _status?.channelState(device.channelId);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(child: Icon(_iconForType(device.type))),
                    title: Text(device.name),
                    subtitle: Text('Channel ${device.channelId} • ${device.baseUrl}'),
                    trailing: Chip(
                      label: Text(
                        isOn == null ? 'Unknown' : (isOn ? 'ON' : 'OFF'),
                      ),
                      backgroundColor: isOn == null
                          ? Colors.grey.shade200
                          : (isOn ? Colors.green.shade100 : Colors.red.shade100),
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DeviceControlScreen(
                            device: device,
                            apiKey: widget.settings.apiKey,
                            client: widget.client,
                          ),
                        ),
                      );
                      await _refreshStatus();
                    },
                  ),
                );
              },
            ),
    );
  }
}
