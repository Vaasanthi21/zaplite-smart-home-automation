import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/smart_home_models.dart';

class Esp32ClientException implements Exception {
  final String message;
  final int? statusCode;

  const Esp32ClientException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class Esp32Client {
  final http.Client _httpClient;
  final Duration timeout;
  final int maxRetries;

  Esp32Client({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 4),
    this.maxRetries = 1,
  }) : _httpClient = httpClient ?? http.Client();

  String _normalizeBaseUrl(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) {
      throw const Esp32ClientException('Device address is empty.');
    }
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  Future<Esp32Status> fetchStatus(String baseUrl) async {
    final uri = Uri.parse('${_normalizeBaseUrl(baseUrl)}/status');
    final response = await _runWithRetry(() => _httpClient.get(uri).timeout(timeout));
    if (response.statusCode != 200) {
      throw Esp32ClientException(
        'Failed to load device status (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return Esp32Status.fromJson(decoded);
    } on FormatException {
      throw const Esp32ClientException('Invalid JSON response from ESP32.');
    }
  }

  Future<bool> sendRelayCommand({
    required String baseUrl,
    required int channelId,
    required String action,
    required String apiKey,
  }) async {
    if (!['on', 'off', 'toggle'].contains(action)) {
      throw Esp32ClientException('Unsupported relay action: $action');
    }
    final uri = Uri.parse('${_normalizeBaseUrl(baseUrl)}/relay/$channelId/$action');
    final headers = <String, String>{
      'X-API-Key': apiKey,
      'Content-Type': 'application/json',
    };

    final response = await _runWithRetry(
      () => _httpClient.post(uri, headers: headers).timeout(timeout),
    );

    if (response.statusCode == 401) {
      throw const Esp32ClientException(
        'Unauthorized: check your X-API-Key in Settings.',
        statusCode: 401,
      );
    }
    if (response.statusCode == 404) {
      throw Esp32ClientException(
        'Relay channel $channelId not found on device.',
        statusCode: 404,
      );
    }
    if (response.statusCode != 200) {
      throw Esp32ClientException(
        'Command failed (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return decoded['state'] as bool? ?? false;
    } on FormatException {
      throw const Esp32ClientException('Invalid response body from ESP32.');
    }
  }

  Future<http.Response> _runWithRetry(Future<http.Response> Function() request) async {
    Object? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await request();
      } on TimeoutException {
        lastError = const Esp32ClientException('ESP32 request timed out.');
      } on Exception catch (e) {
        lastError = Esp32ClientException('ESP32 unreachable: $e');
      }
    }
    throw lastError ?? const Esp32ClientException('ESP32 unreachable.');
  }
}
