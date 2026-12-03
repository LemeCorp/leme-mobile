import 'package:finance_app_mobile/features/auth/domain/constants/auth_storage_keys.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:finance_app_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../auth_session_fakes.dart';

void main() {
  late MemoryStorage storage;
  late AuthController controller;

  setUp(() {
    storage = MemoryStorage();
    controller = AuthController(LoginUseCase(FakeLoginRepository()), storage);
  });

  test('login grava o token e nunca guarda a senha com a biometria desligada',
      () async {
    await controller.login(login: 'a@b.com', password: '123456');

    expect(controller.status, AuthStatus.success);
    expect(storage.data[AuthStorageKeys.accessToken], 'new-jwt');
    expect(storage.data.containsKey(AuthStorageKeys.biometricEnabled), isFalse);
    expect(storage.data.containsKey(AuthStorageKeys.biometricLogin), isFalse);
    expect(storage.data.containsKey(AuthStorageKeys.biometricPassword), isFalse);
  });

  test('com a biometria ligada, um novo login atualiza as credenciais',
      () async {
    storage.data
      ..[AuthStorageKeys.biometricEnabled] = 'true'
      ..[AuthStorageKeys.biometricLogin] = 'velho@b.com'
      ..[AuthStorageKeys.biometricPassword] = 'senha-antiga';

    await controller.login(login: 'a@b.com', password: '123456');

    expect(storage.data[AuthStorageKeys.biometricEnabled], 'true');
    expect(storage.data[AuthStorageKeys.biometricLogin], 'a@b.com');
    expect(storage.data[AuthStorageKeys.biometricPassword], '123456');
  });

  test('login recusado não grava nada', () async {
    await controller.login(login: 'a@b.com', password: 'errada');

    expect(controller.status, AuthStatus.error);
    expect(storage.data, isEmpty);
  });
}
