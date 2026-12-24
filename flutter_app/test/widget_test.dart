import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaplite_smart_home/main.dart';
import 'package:zaplite_smart_home/services/esp32_client.dart';

void main() {
  testWidgets('Home -> Room -> Device Control shows live state and toggles relay',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'zaplite_base_url_v1': 'http://zaplite.local',
      'zaplite_api_key_v1': 'demo-key',
    });

    bool lightState = false;
    final mockHttp = MockClient((request) async {
      if (request.url.path == '/status') {
        return http.Response(
          jsonEncode({
            'hostname': 'zaplite',
            'ip': '192.168.1.50',
            'rssi': -48,
            'uptime_ms': 5000,
            'channels': [
              {'id': 0, 'name': 'Light', 'pin': 27, 'state': lightState},
              {'id': 1, 'name': 'Fan', 'pin': 26, 'state': false},
              {'id': 2, 'name': 'Socket', 'pin': 25, 'state': false},
            ],
          }),
          200,
        );
      }
      if (request.url.path == '/relay/0/on') {
        lightState = true;
        return http.Response(
          jsonEncode({'id': 0, 'name': 'Light', 'state': true}),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    await tester.pumpWidget(
      ZapliteApp(client: Esp32Client(httpClient: mockHttp, maxRetries: 0)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Zaplite Smart Home'), findsOneWidget);
    expect(find.text('Living Room'), findsOneWidget);

    await tester.tap(find.text('Living Room'));
    await tester.pumpAndSettle();
    expect(find.text('Ceiling Light'), findsOneWidget);

    await tester.tap(find.text('Ceiling Light'));
    await tester.pumpAndSettle();
    expect(find.text('OFF'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Turn ON'));
    await tester.pumpAndSettle();
    expect(find.text('ON'), findsOneWidget);
  });
}
