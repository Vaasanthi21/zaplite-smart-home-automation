import 'dart:convert';

enum DeviceType { light, fan, socket, appliance }

class SmartDevice {
  final String id;
  final String name;
  final DeviceType type;
  final String baseUrl;
  final int channelId;

  const SmartDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.baseUrl,
    required this.channelId,
  });

  SmartDevice copyWith({
    String? name,
    DeviceType? type,
    String? baseUrl,
    int? channelId,
  }) {
    return SmartDevice(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      baseUrl: baseUrl ?? this.baseUrl,
      channelId: channelId ?? this.channelId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'baseUrl': baseUrl,
        'channelId': channelId,
      };

  factory SmartDevice.fromJson(Map<String, dynamic> json) {
    return SmartDevice(
      id: json['id'] as String,
      name: json['name'] as String,
      type: DeviceType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => DeviceType.appliance,
      ),
      baseUrl: json['baseUrl'] as String,
      channelId: json['channelId'] as int,
    );
  }
}

class Room {
  final String id;
  final String name;
  final List<SmartDevice> devices;

  const Room({
    required this.id,
    required this.name,
    required this.devices,
  });

  Room copyWith({String? name, List<SmartDevice>? devices}) {
    return Room(
      id: id,
      name: name ?? this.name,
      devices: devices ?? this.devices,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'devices': devices.map((d) => d.toJson()).toList(),
      };

  factory Room.fromJson(Map<String, dynamic> json) {
    final rawDevices = (json['devices'] as List<dynamic>? ?? [])
        .map((e) => SmartDevice.fromJson(e as Map<String, dynamic>))
        .toList();
    return Room(
      id: json['id'] as String,
      name: json['name'] as String,
      devices: rawDevices,
    );
  }

  static List<Room> defaultRooms({String defaultBaseUrl = 'http://zaplite.local'}) {
    return [
      Room(
        id: 'living-room',
        name: 'Living Room',
        devices: [
          SmartDevice(
            id: 'lr-light',
            name: 'Ceiling Light',
            type: DeviceType.light,
            baseUrl: defaultBaseUrl,
            channelId: 0,
          ),
          SmartDevice(
            id: 'lr-fan',
            name: 'Ceiling Fan',
            type: DeviceType.fan,
            baseUrl: defaultBaseUrl,
            channelId: 1,
          ),
        ],
      ),
      Room(
        id: 'bedroom',
        name: 'Bedroom',
        devices: [
          SmartDevice(
            id: 'br-socket',
            name: 'Desk Socket',
            type: DeviceType.socket,
            baseUrl: defaultBaseUrl,
            channelId: 2,
          ),
        ],
      ),
    ];
  }

  static String encodeList(List<Room> rooms) =>
      jsonEncode(rooms.map((r) => r.toJson()).toList());

  static List<Room> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class RelayChannelStatus {
  final int id;
  final String name;
  final int pin;
  final bool state;

  const RelayChannelStatus({
    required this.id,
    required this.name,
    required this.pin,
    required this.state,
  });

  factory RelayChannelStatus.fromJson(Map<String, dynamic> json) {
    return RelayChannelStatus(
      id: json['id'] as int,
      name: json['name'] as String? ?? 'Channel ${json['id']}',
      pin: json['pin'] as int? ?? 0,
      state: json['state'] as bool? ?? false,
    );
  }
}

class Esp32Status {
  final String hostname;
  final String ip;
  final int rssi;
  final int uptimeMs;
  final List<RelayChannelStatus> channels;

  const Esp32Status({
    required this.hostname,
    required this.ip,
    required this.rssi,
    required this.uptimeMs,
    required this.channels,
  });

  factory Esp32Status.fromJson(Map<String, dynamic> json) {
    final channels = (json['channels'] as List<dynamic>? ?? [])
        .map((c) => RelayChannelStatus.fromJson(c as Map<String, dynamic>))
        .toList();
    return Esp32Status(
      hostname: json['hostname'] as String? ?? 'zaplite',
      ip: json['ip'] as String? ?? 'unknown',
      rssi: json['rssi'] as int? ?? 0,
      uptimeMs: json['uptime_ms'] as int? ?? 0,
      channels: channels,
    );
  }

  bool? channelState(int channelId) {
    for (final ch in channels) {
      if (ch.id == channelId) return ch.state;
    }
    return null;
  }
}

class AppSettings {
  final String baseUrl;
  final String apiKey;

  const AppSettings({
    this.baseUrl = 'http://zaplite.local',
    this.apiKey = '',
  });
}
