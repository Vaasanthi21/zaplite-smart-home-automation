import 'package:shared_preferences/shared_preferences.dart';
import '../models/smart_home_models.dart';

class StorageService {
  static const _roomsKey = 'zaplite_rooms_v1';
  static const _baseUrlKey = 'zaplite_base_url_v1';
  static const _apiKeyKey = 'zaplite_api_key_v1';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      baseUrl: prefs.getString(_baseUrlKey) ?? 'http://zaplite.local',
      apiKey: prefs.getString(_apiKeyKey) ?? '',
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, settings.baseUrl.trim());
    await prefs.setString(_apiKeyKey, settings.apiKey.trim());
  }

  Future<List<Room>> loadRooms({required String defaultBaseUrl}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_roomsKey);
    if (raw == null || raw.isEmpty) {
      return Room.defaultRooms(defaultBaseUrl: defaultBaseUrl);
    }
    try {
      return Room.decodeList(raw);
    } catch (_) {
      return Room.defaultRooms(defaultBaseUrl: defaultBaseUrl);
    }
  }

  Future<void> saveRooms(List<Room> rooms) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roomsKey, Room.encodeList(rooms));
  }
}
