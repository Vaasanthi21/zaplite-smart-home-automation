import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zaplite_smart_home/services/esp32_client.dart';

void main() {
  group('Esp32Client', () {
    test('fetchStatus parses multi-channel JSON response', () async {
      final mockHttp = MockClient((request) async {
        expect(request.url.toString(), 'http://zaplite.local/status');
        return http.Response(
          jsonEncode({
            'hostname': 'zaplite',
            'ip': '192.168.1.42',
            'rssi': -52,
            'uptime_ms': 12345,
            'channels': [
              {'id': 0, 'name': 'Light', 'pin': 27, 'state': true},
              {'id': 1, 'name': 'Fan', 'pin': 26, 'state': false},
            ],
          }),
          200,
        );
      });

      final client = Esp32Client(httpClient: mockHttp, maxRetries: 0);
      final status = await client.fetchStatus('http://zaplite.local/');

      expect(status.hostname, 'zaplite');
      expect(status.ip, '192.168.1.42');
      expect(status.channelState(0), isTrue);
      expect(status.channelState(1), isFalse);
      expect(status.channelState(99), isNull);
    });

    test('sendRelayCommand sends X-API-Key header and parses updated state', () async {
      final mockHttp = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), 'http://zaplite.local/relay/1/on');
        expect(request.headers['X-API-Key'], 'secret-123');
        return http.Response(
          jsonEncode({'id': 1, 'name': 'Fan', 'state': true}),
          200,
        );
      });

      final client = Esp32Client(httpClient: mockHttp, maxRetries: 0);
      final state = await client.sendRelayCommand(
        baseUrl: 'http://zaplite.local',
        channelId: 1,
        action: 'on',
        apiKey: 'secret-123',
      );
      expect(state, isTrue);
    });

    test('sendRelayCommand throws clear error on 401 unauthorized', () async {
      final mockHttp = MockClient((_) async => http.Response('{"error":"bad key"}', 401));
      final client = Esp32Client(httpClient: mockHttp, maxRetries: 0);

      expect(
        () => client.sendRelayCommand(
          baseUrl: 'http://zaplite.local',
          channelId: 0,
          action: 'on',
          apiKey: 'wrong',
        ),
        throwsA(isA<Esp32ClientException>()),
      );
    });
  });
}
