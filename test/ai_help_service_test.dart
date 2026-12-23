import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reloop_mobile/config/api_config.dart';
import 'package:reloop_mobile/services/ai_help_service.dart';
import 'package:reloop_mobile/services/secure_preferences.dart';
import 'package:reloop_mobile/services/session.dart';

void main() {
  setUp(() {
    SecurePreferences.useMemoryStorageForTesting();
  });
  tearDown(() async {
    await Session.hapus();
    SecurePreferences.resetTestingStorage();
  });

  test(
    'sends the signed-in user token as a Bearer authorization header',
    () async {
      await Session.simpan('test-access-token', {'id': 42});
      final service = AiHelpService(
        client: MockClient((request) async {
          expect(request.url, Uri.parse(ApiConfig.aiHelpChat));
          expect(request.headers['authorization'], 'Bearer test-access-token');
          expect(jsonDecode(request.body), {
            'messages': [
              {'role': 'user', 'text': 'Saya kesulitan membuka pesanan.'},
            ],
          });
          return http.Response(
            jsonEncode({
              'data': {'reply': 'Coba buka menu Pesanan Saya.'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      await expectLater(
        service.sendMessage([
          {'role': 'user', 'text': 'Saya kesulitan membuka pesanan.'},
        ]),
        completion('Coba buka menu Pesanan Saya.'),
      );
    },
  );
}
