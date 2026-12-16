import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_webhook_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_webhook_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../auth/auth_session_fakes.dart';
import '../../webhook_fakes.dart';

final _token = 'b' * 64;
final _fingerprint = OpenFinanceWebhookLocalDataSource.fingerprintOf(_token);

void main() {
  late FakeOpenFinanceWebhookRepository repository;
  late FakeBiometrics biometrics;
  late OpenFinanceWebhookController controller;
  var passwordPrompts = 0;
  var passwordAnswer = true;

  Future<bool> askPassword() async {
    passwordPrompts++;
    return passwordAnswer;
  }

  void build({FakeBiometrics? biometric}) {
    biometrics = biometric ?? FakeBiometrics();
    controller = OpenFinanceWebhookController(repository, biometrics);
  }

  setUp(() {
    repository = FakeOpenFinanceWebhookRepository();
    passwordPrompts = 0;
    passwordAnswer = true;
    build();
  });

  tearDown(() => controller.dispose());

  group('ao abrir', () {
    test('sem credenciais na API apaga o token do aparelho', () async {
      repository.localToken = _token;

      await controller.load();

      expect(controller.status, OpenFinanceWebhookStatus.noCredentials);
      expect(repository.localToken, isNull);
      expect(repository.clears, 1);
    });

    test('com credenciais e o mesmo token no aparelho, dá para ver', () async {
      repository.localToken = _token;
      repository.info = fakeWebhookInfo(
        hasCredentials: true,
        fingerprint: _fingerprint,
      );

      await controller.load();

      expect(controller.status, OpenFinanceWebhookStatus.ready);
      expect(controller.reveal, isNull);
    });

    test('sem token no aparelho só dá para gerar novas', () async {
      repository.info = fakeWebhookInfo(
        hasCredentials: true,
        fingerprint: _fingerprint,
      );

      await controller.load();

      expect(controller.status, OpenFinanceWebhookStatus.lostToken);
    });

    test('token de outra geração (fingerprint diferente) expirou', () async {
      repository.localToken = 'c' * 64;
      repository.info = fakeWebhookInfo(
        hasCredentials: true,
        fingerprint: _fingerprint,
      );

      await controller.load();

      expect(controller.status, OpenFinanceWebhookStatus.lostToken);
      // O token antigo continua guardado até gerar um novo.
      expect(repository.clears, 0);
    });

    test('sem login no Open Finance (409) mostra a mensagem da API', () async {
      repository.infoFailure = const ApiFailure(
        'Entre no Open Finance antes de gerar as credenciais do webhook.',
        statusCode: 409,
      );

      await controller.load();

      expect(controller.status, OpenFinanceWebhookStatus.noLogin);
      expect(
        controller.message,
        'Entre no Open Finance antes de gerar as credenciais do webhook.',
      );
    });

    test('sem rede dá erro e permite tentar de novo', () async {
      repository.infoFailure = const ApiFailure(
        'Sem conexão. Verifique sua internet e tente de novo.',
        code: ApiFailure.networkError,
      );

      await controller.load();
      expect(controller.status, OpenFinanceWebhookStatus.error);

      repository.infoFailure = null;
      await controller.load();
      expect(controller.status, OpenFinanceWebhookStatus.noCredentials);
    });
  });

  group('gerar a primeira vez', () {
    test('mostra o token e guarda no aparelho, sem pedir trava', () async {
      await controller.load();

      final ok = await controller.generate();

      expect(ok, isTrue);
      expect(biometrics.prompts, 0);
      expect(passwordPrompts, 0);
      expect(controller.status, OpenFinanceWebhookStatus.ready);
      expect(controller.reveal?.token, repository.nextToken);
      expect(controller.reveal?.webhookUrl, fakeWebhookUrl);
      expect(controller.reveal?.headerName, 'X-Leme-Webhook-Token');
      expect(controller.reveal?.event, 'transactions/created');
      expect(repository.localToken, repository.nextToken);
    });

    test('se a API falha, não mostra nada e guarda o motivo', () async {
      await controller.load();
      repository.generateFailure = const ApiFailure(
        'Entre no Open Finance antes de gerar as credenciais do webhook.',
        statusCode: 409,
      );

      final ok = await controller.generate();

      expect(ok, isFalse);
      expect(controller.reveal, isNull);
      expect(controller.status, OpenFinanceWebhookStatus.noLogin);
      expect(controller.message, contains('Entre no Open Finance'));
    });
  });

  group('visualizar', () {
    setUp(() async {
      repository.localToken = _token;
      repository.info = fakeWebhookInfo(
        hasCredentials: true,
        fingerprint: _fingerprint,
      );
      await controller.load();
    });

    test('com a biometria confirmada, mostra o token do aparelho', () async {
      expect(await controller.view(askPassword), isTrue);

      expect(biometrics.prompts, 1);
      expect(passwordPrompts, 0);
      expect(controller.reveal?.token, _token);
    });

    test('biometria cancelada não mostra nada', () async {
      build(biometric: FakeBiometrics(confirms: false));
      await controller.load();

      expect(await controller.view(askPassword), isFalse);

      expect(controller.reveal, isNull);
      expect(controller.status, OpenFinanceWebhookStatus.ready);
    });

    test('sem biometria no aparelho, pede a senha da conta', () async {
      build(biometric: FakeBiometrics(available: false));
      await controller.load();

      expect(await controller.view(askPassword), isTrue);

      expect(passwordPrompts, 1);
      expect(controller.reveal?.token, _token);
    });

    test('senha não confirmada não mostra nada', () async {
      build(biometric: FakeBiometrics(available: false));
      await controller.load();
      passwordAnswer = false;

      expect(await controller.view(askPassword), isFalse);

      expect(controller.reveal, isNull);
    });

    test('se o token sumiu do aparelho, vira "gerar novas"', () async {
      repository.localToken = null;

      expect(await controller.view(askPassword), isFalse);

      expect(controller.status, OpenFinanceWebhookStatus.lostToken);
      expect(controller.reveal, isNull);
    });

    test('fechar as credenciais esconde o token de novo', () async {
      await controller.view(askPassword);

      controller.hideReveal();

      expect(controller.reveal, isNull);
      expect(controller.status, OpenFinanceWebhookStatus.ready);
    });
  });

  group('gerar novas credenciais', () {
    setUp(() async {
      repository.localToken = _token;
      repository.info = fakeWebhookInfo(
        hasCredentials: true,
        fingerprint: _fingerprint,
      );
      await controller.load();
    });

    test('passa pela trava e troca o token do aparelho', () async {
      expect(await controller.regenerate(askPassword), isTrue);

      expect(biometrics.prompts, 1);
      expect(repository.generated, 1);
      expect(controller.reveal?.token, repository.nextToken);
      expect(repository.localToken, repository.nextToken);
      expect(repository.localToken, isNot(_token));
    });

    test('trava cancelada não chama a API nem troca o token', () async {
      build(biometric: FakeBiometrics(confirms: false));
      await controller.load();

      expect(await controller.regenerate(askPassword), isFalse);

      expect(repository.generated, 0);
      expect(repository.localToken, _token);
      expect(controller.reveal, isNull);
    });

    test('de um aparelho sem o token, também troca', () async {
      repository.localToken = null;
      await controller.load();
      expect(controller.status, OpenFinanceWebhookStatus.lostToken);

      expect(await controller.regenerate(askPassword), isTrue);

      expect(controller.status, OpenFinanceWebhookStatus.ready);
      expect(controller.reveal?.token, repository.nextToken);
    });
  });

  group('senha da conta', () {
    test('confere: devolve null', () async {
      expect(await controller.verifyPassword('senha-certa'), isNull);
    });

    test('errada (403): "Senha incorreta."', () async {
      expect(await controller.verifyPassword('errada'), 'Senha incorreta.');
    });

    test('excesso de tentativas (429): pede para esperar', () async {
      repository.tooManyAttempts = true;

      expect(
        await controller.verifyPassword('qualquer'),
        'Muitas tentativas. Tente de novo em instantes.',
      );
    });
  });
}
