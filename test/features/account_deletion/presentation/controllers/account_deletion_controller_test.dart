import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/account_deletion/domain/usecases/generate_account_deletion_token_usecase.dart';
import 'package:finance_app_mobile/features/account_deletion/presentation/controllers/account_deletion_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../account_deletion_fakes.dart';

void main() {
  late FakeAccountDeletionRepository repository;
  late AccountDeletionController controller;
  var disposed = false;

  // A tela descarta o controller uma vez só; o ChangeNotifier não aceita duas.
  void disposeController() {
    if (disposed) return;
    disposed = true;
    controller.dispose();
  }

  setUp(() {
    disposed = false;
    repository = FakeAccountDeletionRepository();
    controller = AccountDeletionController(
      GenerateAccountDeletionTokenUseCase(repository),
    );
  });

  tearDown(disposeController);

  test('começa sem token e sem erro', () {
    expect(controller.status, AccountDeletionStatus.initial);
    expect(controller.token, isNull);
    expect(controller.hasActiveToken, isFalse);
    expect(controller.expired, isFalse);
  });

  test('gera o token e começa a contar o tempo que o servidor informou',
      () async {
    final ok = await controller.generate();

    expect(ok, isTrue);
    expect(controller.status, AccountDeletionStatus.ready);
    expect(controller.token, 'K7QMX2PD');
    expect(controller.secondsLeft, 120);
    expect(controller.countdownLabel, '2:00');
    expect(controller.progress, 1);
  });

  test('mostra o carregamento enquanto gera', () async {
    final states = <AccountDeletionStatus>[];
    controller.addListener(() => states.add(controller.status));

    await controller.generate();

    expect(states.first, AccountDeletionStatus.loading);
    expect(states.last, AccountDeletionStatus.ready);
  });

  testWidgets('conta os segundos e descarta o token quando o tempo acaba',
      (tester) async {
    repository.validity = const Duration(seconds: 3);
    await controller.generate();

    await tester.pump(const Duration(seconds: 1));
    expect(controller.secondsLeft, 2);
    expect(controller.countdownLabel, '0:02');
    expect(controller.token, 'K7QMX2PD');

    await tester.pump(const Duration(seconds: 2));
    expect(controller.secondsLeft, 0);
    expect(controller.token, isNull, reason: 'token expirado não fica em memória');
    expect(controller.hasActiveToken, isFalse);
    expect(controller.expired, isTrue);
  });

  testWidgets('gerar outro token zera a contagem e invalida o anterior',
      (tester) async {
    await controller.generate();
    await tester.pump(const Duration(seconds: 30));
    expect(controller.secondsLeft, 90);

    repository.token = 'ZZZZ2222';
    await controller.generate();

    expect(controller.token, 'ZZZZ2222');
    expect(controller.secondsLeft, 120);
    expect(repository.generated, 2);
    disposeController(); // encerra o timer: o tearDown só roda depois da checagem
  });

  test('guarda a mensagem do servidor quando falha e não deixa token', () async {
    repository.failure = const ApiFailure('Usuário não encontrado');

    final ok = await controller.generate();

    expect(ok, isFalse);
    expect(controller.status, AccountDeletionStatus.error);
    expect(controller.errorMessage, 'Usuário não encontrado');
    expect(controller.token, isNull);
    expect(controller.expired, isFalse);
  });

  test('uma falha apaga o token que estava na tela', () async {
    await controller.generate();
    repository.failure = const ApiFailure('Sem conexão.');

    await controller.generate();

    expect(controller.token, isNull);
    expect(controller.hasActiveToken, isFalse);
  });

  test('não notifica nem quebra se a tela fechar durante a requisição',
      () async {
    final pending = controller.generate();
    disposeController();

    expect(await pending, isFalse);
  });
}
