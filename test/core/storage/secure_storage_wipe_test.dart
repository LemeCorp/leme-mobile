import 'package:finance_app_mobile/core/storage/secure_storage_wipe.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/auth/auth_session_fakes.dart';

void main() {
  test('apaga a sessão e mantém o id da instalação', () async {
    final storage = MemoryStorage({
      'access_token': 'jwt',
      'user_email': 'a@b.com',
      'biometric_password': 'segredo',
      KeptStorageKeys.telemetryAnonymousId: 'install-0001',
    });

    await wipeSecureStorage(storage);

    expect(storage.data, {KeptStorageKeys.telemetryAnonymousId: 'install-0001'});
  });

  test('sem id guardado, deixa o armazenamento vazio', () async {
    final storage = MemoryStorage({'access_token': 'jwt'});

    await wipeSecureStorage(storage);

    expect(storage.data, isEmpty);
  });
}
