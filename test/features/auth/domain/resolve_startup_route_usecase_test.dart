import 'package:finance_app_mobile/features/auth/domain/constants/auth_storage_keys.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/check_auth_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/resolve_startup_route_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth_session_fakes.dart';

void main() {
  late MemoryStorage storage;
  late FakeLoginRepository repository;

  Future<StartupDestination> run(FakeBiometrics biometrics) {
    return ResolveStartupRouteUseCase(
      storage,
      CheckAuthUseCase(storage),
      biometrics,
      LoginUseCase(repository),
    ).execute();
  }

  /// Sessão de quem ligou "Entrar com biometria".
  Map<String, String> remembered({required Duration expiresIn}) => {
    AuthStorageKeys.accessToken: fakeJwt(expiresIn: expiresIn),
    AuthStorageKeys.biometricEnabled: 'true',
    AuthStorageKeys.biometricLogin: 'a@b.com',
    AuthStorageKeys.biometricPassword: '123456',
    'user_name': 'Ana',
  };

  setUp(() {
    repository = FakeLoginRepository();
  });

  test('biometria confirmada + token válido abre a Home sem chamar a API',
      () async {
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: 1)));
    final biometrics = FakeBiometrics();

    expect(await run(biometrics), StartupDestination.home);
    expect(biometrics.prompts, 1);
    expect(repository.calls, isEmpty);
  });

  test('token vencido: renova o login em silêncio e abre a Home', () async {
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: -1)));
    final biometrics = FakeBiometrics();

    expect(await run(biometrics), StartupDestination.home);
    expect(biometrics.prompts, 1);
    expect(repository.calls.single, (login: 'a@b.com', password: '123456'));
    expect(storage.data[AuthStorageKeys.accessToken], 'new-jwt');
    // Continua lembrado para as próximas aberturas.
    expect(storage.data[AuthStorageKeys.biometricEnabled], 'true');
    expect(storage.data[AuthStorageKeys.biometricPassword], '123456');
  });

  test('token ausente também é renovado', () async {
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: 1)))
      ..data.remove(AuthStorageKeys.accessToken);

    expect(await run(FakeBiometrics()), StartupDestination.home);
    expect(storage.data[AuthStorageKeys.accessToken], 'new-jwt');
  });

  test('renovação recusada (senha trocada) apaga tudo e vai ao login',
      () async {
    repository = FakeLoginRepository(validPassword: 'outra-senha');
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: -1)));

    expect(await run(FakeBiometrics()), StartupDestination.login);
    expect(storage.data, isEmpty);
  });

  test('token vencido sem credenciais guardadas vai ao login', () async {
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: -1)))
      ..data.remove(AuthStorageKeys.biometricPassword);

    expect(await run(FakeBiometrics()), StartupDestination.login);
    expect(repository.calls, isEmpty);
    expect(storage.data, isEmpty);
  });

  test('biometria recusada vai ao login, sem tocar na API nem na sessão',
      () async {
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: -1)));
    final before = {...storage.data};

    expect(
      await run(FakeBiometrics(confirms: false)),
      StartupDestination.login,
    );
    expect(repository.calls, isEmpty);
    expect(storage.data, before);
  });

  test('sem remember me exige login e apaga a sessão, sem pedir biometria',
      () async {
    storage = MemoryStorage({
      ...remembered(expiresIn: const Duration(hours: 1)),
      AuthStorageKeys.biometricEnabled: 'false',
    });
    final biometrics = FakeBiometrics();

    expect(await run(biometrics), StartupDestination.login);
    expect(biometrics.prompts, 0);
    expect(storage.data, isEmpty);
  });

  test('flag ausente (instalação anterior) conta como não lembrado', () async {
    storage = MemoryStorage({
      AuthStorageKeys.accessToken: fakeJwt(expiresIn: const Duration(hours: 1)),
    });
    final biometrics = FakeBiometrics();

    expect(await run(biometrics), StartupDestination.login);
    expect(biometrics.prompts, 0);
    expect(storage.data, isEmpty);
  });

  test('aparelho sem bloqueio configurado cai no login com senha', () async {
    storage = MemoryStorage(remembered(expiresIn: const Duration(hours: 1)));
    final biometrics = FakeBiometrics(available: false);

    expect(await run(biometrics), StartupDestination.login);
    expect(biometrics.prompts, 0);
    expect(storage.data, isEmpty);
  });
}
