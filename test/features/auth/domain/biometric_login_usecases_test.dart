import 'package:finance_app_mobile/features/auth/domain/constants/auth_storage_keys.dart';
import 'package:finance_app_mobile/features/auth/domain/services/auth_session_store.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/biometric_login_usecases.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth_session_fakes.dart';

void main() {
  late MemoryStorage storage;
  late FakeLoginRepository repository;

  EnableBiometricLoginUseCase enable(FakeBiometrics biometrics) =>
      EnableBiometricLoginUseCase(storage, biometrics, LoginUseCase(repository));

  setUp(() {
    repository = FakeLoginRepository();
    storage = MemoryStorage({
      'user_email': 'a@b.com',
      AuthStorageKeys.accessToken: 'old-jwt',
    });
  });

  test('senha correta + biometria confirmada liga e guarda as credenciais',
      () async {
    final result = await enable(FakeBiometrics()).execute(password: '123456');

    expect(result.isRight(), isTrue);
    expect(storage.data[AuthStorageKeys.biometricEnabled], 'true');
    expect(storage.data[AuthStorageKeys.biometricLogin], 'a@b.com');
    expect(storage.data[AuthStorageKeys.biometricPassword], '123456');
    expect(storage.data[AuthStorageKeys.accessToken], 'new-jwt');
  });

  test('senha incorreta não liga nada', () async {
    final result = await enable(FakeBiometrics()).execute(password: 'errada');

    expect(result.isLeft(), isTrue);
    expect(storage.data.containsKey(AuthStorageKeys.biometricEnabled), isFalse);
    expect(storage.data.containsKey(AuthStorageKeys.biometricPassword), isFalse);
    expect(storage.data[AuthStorageKeys.accessToken], 'old-jwt');
  });

  test('biometria não confirmada não liga nada', () async {
    final result = await enable(
      FakeBiometrics(confirms: false),
    ).execute(password: '123456');

    expect(result.isLeft(), isTrue);
    expect(storage.data.containsKey(AuthStorageKeys.biometricEnabled), isFalse);
    expect(storage.data.containsKey(AuthStorageKeys.biometricPassword), isFalse);
  });

  test('aparelho sem biometria/bloqueio avisa e não chama a API', () async {
    final result = await enable(
      FakeBiometrics(available: false),
    ).execute(password: '123456');

    expect(result.isLeft(), isTrue);
    expect(repository.calls, isEmpty);
    expect(storage.data.containsKey(AuthStorageKeys.biometricEnabled), isFalse);
  });

  test('desligar apaga o flag e as credenciais', () async {
    await enable(FakeBiometrics()).execute(password: '123456');

    await DisableBiometricLoginUseCase(storage).execute();

    expect(storage.data.containsKey(AuthStorageKeys.biometricEnabled), isFalse);
    expect(storage.data.containsKey(AuthStorageKeys.biometricLogin), isFalse);
    expect(storage.data.containsKey(AuthStorageKeys.biometricPassword), isFalse);
  });

  test('trocar a senha atualiza a guardada só com a biometria ligada',
      () async {
    final store = AuthSessionStore(storage);

    await store.updateStoredPassword('nova');
    expect(storage.data.containsKey(AuthStorageKeys.biometricPassword), isFalse);

    await enable(FakeBiometrics()).execute(password: '123456');
    await store.updateStoredPassword('nova');
    expect(storage.data[AuthStorageKeys.biometricPassword], 'nova');
  });
}
