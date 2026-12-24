import 'package:flutter/material.dart';
import '../models/smart_home_models.dart';
import '../services/esp32_client.dart';
import '../services/storage_service.dart';
import 'room_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final Esp32Client client;
  final StorageService storage;

  const HomeScreen({
    super.key,
    required this.client,
    required this.storage,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Room> _rooms = [];
  AppSettings _settings = const AppSettings();
  Esp32Status? _status;
  bool _isLoading = true;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final settings = await widget.storage.loadSettings();
    final rooms = await widget.storage.loadRooms(defaultBaseUrl: settings.baseUrl);
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _rooms = rooms;
      _isLoading = false;
    });
    await _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    setState(() => _isChecking = true);
    try {
      final status = await widget.client.fetchStatus(_settings.baseUrl);
      if (!mounted) return;
      setState(() => _status = status);
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = null);
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.push<AppSettings>(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          initialSettings: _settings,
          client: widget.client,
          storage: widget.storage,
        ),
      ),
    );
    if (updated != null) {
      setState(() => _settings = updated);
      await _refreshStatus();
    }
  }

  Future<void> _updateRoom(Room updatedRoom) async {
    final updatedRooms = _rooms
        .map((r) => r.id == updatedRoom.id ? updatedRoom : r)
        .toList();
    setState(() => _rooms = updatedRooms);
    await widget.storage.saveRooms(updatedRooms);
  }

  @override
  Widget build(BuildContext context) {
    final online = _status != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zaplite Smart Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh status',
            onPressed: _isChecking ? null : _refreshStatus,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: online ? Colors.green.shade50 : Colors.red.shade50,
                  child: Row(
                    children: [
                      Icon(
                        online ? Icons.wifi : Icons.wifi_off,
                        size: 18,
                        color: online ? Colors.green.shade800 : Colors.red.shade800,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          online
                              ? 'Connected: ${_status!.ip} (RSSI ${_status!.rssi} dBm)'
                              : 'Offline — unable to reach ${_settings.baseUrl}',
                          style: TextStyle(
                            color: online ? Colors.green.shade900 : Colors.red.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rooms.length,
                    itemBuilder: (context, index) {
                      final room = _rooms[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.home_outlined)),
                          title: Text(room.name),
                          subtitle: Text(
                            '${room.devices.length} device${room.devices.length == 1 ? '' : 's'}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomScreen(
                                  room: room,
                                  settings: _settings,
                                  client: widget.client,
                                  initialStatus: _status,
                                  onRoomUpdated: _updateRoom,
                                ),
                              ),
                            );
                            await _refreshStatus();
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
