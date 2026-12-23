import 'package:flutter_test/flutter_test.dart';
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

  test('keeps the session on this device until explicit logout', () async {
    await Session.simpan('device-token', {'id': 42, 'active_mode': 'penjual'});

    expect(
      await SecurePreferences.getString('reloop_session_token'),
      'device-token',
    );
    expect(
      await SecurePreferences.getString('reloop_session_user'),
      contains('"active_mode":"penjual"'),
    );
    expect(Session.isAuthenticated.value, isTrue);

    await Session.hapus();

    expect(await SecurePreferences.getString('reloop_session_token'), isNull);
    expect(await SecurePreferences.getString('reloop_session_user'), isNull);
    expect(Session.isAuthenticated.value, isFalse);
  });
}
