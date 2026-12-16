import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_webhook_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_webhook_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_webhook_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../auth/auth_session_fakes.dart';
import '../../webhook_fakes.dart';

final _token = 'd' * 64;
final _fingerprint = OpenFinanceWebhookLocalDataSource.fingerprintOf(_token);

void main() {
  late FakeOpenFinanceWebhookRepository repository;
  late OpenFinanceWebhookController controller;
  late List<String> clipboard;

  Future<void> pumpSheet(
    WidgetTester tester, {
    FakeBiometrics? biometrics,
  }) async {
    tester.view
      ..physicalSize = const Size(420, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    controller = OpenFinanceWebhookController(
      repository,
      biometrics ?? FakeBiometrics(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () =>
                    showOpenFinanceWebhookSheet(context, controller),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  void useCredentials() {
    repository.localToken = _token;
    repository.info = fakeWebhookInfo(
      hasCredentials: true,
      fingerprint: _fingerprint,
    );
  }

  setUp(() {
    repository = FakeOpenFinanceWebhookRepository();
    clipboard = [];
  });

  void mockClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  testWidgets('sem credenciais oferece "Gerar credenciais"', (tester) async {
    await pumpSheet(tester);

    expect(find.text('Credenciais do webhook'), findsOneWidget);
    expect(find.text('Gerar credenciais'), findsOneWidget);
    expect(find.text('Visualizar credenciais'), findsNothing);
  });

  testWidgets('gerar mostra URL, header, evento e o token escondido', (
    tester,
  ) async {
    await pumpSheet(tester);

    await tester.tap(find.text('Gerar credenciais'));
    await tester.pumpAndSettle();

    expect(repository.generated, 1);
    expect(find.text(fakeWebhookUrl), findsOneWidget);
    expect(find.text('X-Leme-Webhook-Token'), findsWidgets);
    expect(find.text('transactions/created'), findsWidgets);
    expect(find.text(repository.nextToken), findsNothing);
    expect(find.text('Como configurar no Pluggy'), findsOneWidget);
    expect(find.textContaining('dashboard.pluggy.ai'), findsOneWidget);

    await tester.tap(find.byTooltip('Mostrar token'));
    await tester.pump();
    expect(find.text(repository.nextToken), findsOneWidget);

    await tester.tap(find.byTooltip('Ocultar token'));
    await tester.pump();
    expect(find.text(repository.nextToken), findsNothing);
  });

  testWidgets('copiar o token funciona com ele escondido', (tester) async {
    mockClipboard(tester);
    await pumpSheet(tester);
    await tester.tap(find.text('Gerar credenciais'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Token'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(clipboard, [repository.nextToken]);
    expect(find.text('Token copiado'), findsOneWidget);
  });

  testWidgets('sem URL pública, avisa e esconde a URL', (tester) async {
    repository.info = fakeWebhookInfo(webhookUrl: null);
    await pumpSheet(tester);

    await tester.tap(find.text('Gerar credenciais'));
    await tester.pumpAndSettle();

    expect(find.text('Endereço público da API indisponível'), findsOneWidget);
    expect(find.text('URL do webhook'), findsNothing);
  });

  testWidgets('com credenciais neste aparelho oferece ver e gerar novas', (
    tester,
  ) async {
    useCredentials();
    await pumpSheet(tester);

    expect(find.text('Visualizar credenciais'), findsOneWidget);
    expect(find.text('Gerar novas credenciais'), findsOneWidget);
    expect(find.text(_token), findsNothing);
  });

  testWidgets('visualizar passa pela biometria e mostra as credenciais', (
    tester,
  ) async {
    useCredentials();
    final biometrics = FakeBiometrics();
    await pumpSheet(tester, biometrics: biometrics);

    await tester.tap(find.text('Visualizar credenciais'));
    await tester.pumpAndSettle();

    expect(biometrics.prompts, 1);
    expect(find.text(fakeWebhookUrl), findsOneWidget);
    expect(find.text('Concluir'), findsOneWidget);
  });

  testWidgets('biometria cancelada não mostra nada', (tester) async {
    useCredentials();
    await pumpSheet(tester, biometrics: FakeBiometrics(confirms: false));

    await tester.tap(find.text('Visualizar credenciais'));
    await tester.pumpAndSettle();

    expect(find.text(fakeWebhookUrl), findsNothing);
    expect(find.text('Visualizar credenciais'), findsOneWidget);
  });

  testWidgets(
    'sem biometria pede a senha: errada mostra o erro, certa libera',
    (tester) async {
      useCredentials();
      await pumpSheet(tester, biometrics: FakeBiometrics(available: false));

      await tester.tap(find.text('Visualizar credenciais'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Confirme sua senha'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'errada');
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Senha incorreta.'), findsOneWidget);
      expect(find.text(fakeWebhookUrl), findsNothing);

      repository.tooManyAttempts = true;
      await tester.enterText(find.byType(TextFormField), 'outra');
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.text('Muitas tentativas. Tente de novo em instantes.'),
        findsOneWidget,
      );

      repository.tooManyAttempts = false;
      await tester.enterText(find.byType(TextFormField), 'senha-certa');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Confirme sua senha'), findsNothing);
      expect(find.text(fakeWebhookUrl), findsOneWidget);
    },
  );

  testWidgets('token de outro aparelho avisa e só deixa gerar novas', (
    tester,
  ) async {
    repository.info = fakeWebhookInfo(
      hasCredentials: true,
      fingerprint: _fingerprint,
    );
    await pumpSheet(tester);

    expect(
      find.textContaining('foram geradas em outro aparelho'),
      findsOneWidget,
    );
    expect(find.text('Visualizar credenciais'), findsNothing);
    expect(find.text('Gerar novas credenciais'), findsOneWidget);
  });

  testWidgets('gerar novas pede confirmação e só então troca o token', (
    tester,
  ) async {
    useCredentials();
    await pumpSheet(tester);

    await tester.tap(find.text('Gerar novas credenciais'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('O token atual deixa de funcionar'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.generated, 0);

    await tester.tap(find.text('Gerar novas credenciais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gerar novas'));
    await tester.pumpAndSettle();

    expect(repository.generated, 1);
    expect(repository.localToken, repository.nextToken);
    expect(find.text('Concluir'), findsOneWidget);
  });

  testWidgets('sem login no Open Finance mostra a mensagem da API', (
    tester,
  ) async {
    repository.infoFailure = const ApiFailure(
      'Entre no Open Finance antes de gerar as credenciais do webhook.',
      statusCode: 409,
    );
    await pumpSheet(tester);

    expect(
      find.text(
        'Entre no Open Finance antes de gerar as credenciais do webhook.',
      ),
      findsOneWidget,
    );
    expect(find.text('Gerar credenciais'), findsNothing);
  });

  testWidgets('erro de rede permite tentar de novo', (tester) async {
    repository.infoFailure = const ApiFailure(
      'Sem conexão. Verifique sua internet e tente de novo.',
      code: ApiFailure.networkError,
    );
    await pumpSheet(tester);
    expect(find.text('Tentar novamente'), findsOneWidget);

    repository.infoFailure = null;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Gerar credenciais'), findsOneWidget);
  });

  group('botão "?"', () {
    const help = 'Para que servem as credenciais';

    Future<void> openHelp(WidgetTester tester) async {
      await tester.tap(find.byTooltip(help));
      await tester.pumpAndSettle();
    }

    testWidgets('explica que o Pluggy avisa de cada transação nova', (
      tester,
    ) async {
      await pumpSheet(tester);

      await openHelp(tester);

      expect(find.text(help), findsOneWidget);
      expect(
        find.textContaining('avisa o Leme assim que chega uma transação nova'),
        findsOneWidget,
      );
      expect(find.text('Aviso na hora'), findsOneWidget);
      expect(find.text('URL do webhook'), findsOneWidget);
      expect(find.text('Nome do header e token'), findsOneWidget);
      expect(find.textContaining('"transactions/created"'), findsOneWidget);
      expect(find.text('Entendi'), findsOneWidget);
    });

    testWidgets('"Entendi" volta às credenciais sem gerar nada', (
      tester,
    ) async {
      await pumpSheet(tester);
      await openHelp(tester);

      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();

      expect(find.text('Entendi'), findsNothing);
      expect(find.text('Gerar credenciais'), findsOneWidget);
      expect(repository.generated, 0);
    });

    testWidgets('com credenciais guardadas não pede biometria nem mostra o '
        'token', (tester) async {
      useCredentials();
      final biometrics = FakeBiometrics();
      await pumpSheet(tester, biometrics: biometrics);

      await openHelp(tester);

      expect(find.text('Entendi'), findsOneWidget);
      expect(biometrics.prompts, 0);
      expect(find.text(_token), findsNothing);
    });

    testWidgets('também aparece com o token à mostra e não o expõe', (
      tester,
    ) async {
      await pumpSheet(tester);
      await tester.tap(find.text('Gerar credenciais'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mostrar token'));
      await tester.pump();
      expect(find.text(repository.nextToken), findsOneWidget);

      await openHelp(tester);

      expect(find.text('Entendi'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet).last,
          matching: find.text(repository.nextToken),
        ),
        findsNothing,
      );

      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('Concluir'), findsOneWidget);
    });

    testWidgets('está no topo do aviso de credenciais de outro aparelho', (
      tester,
    ) async {
      repository.info = fakeWebhookInfo(
        hasCredentials: true,
        fingerprint: _fingerprint,
      );
      await pumpSheet(tester);
      expect(find.byTooltip(help), findsOneWidget);
      expect(find.byTooltip('Fechar'), findsOneWidget);
    });

    testWidgets('está presente quando a API recusa (409) e em erro de rede', (
      tester,
    ) async {
      repository.infoFailure = const ApiFailure(
        'Entre no Open Finance antes de gerar as credenciais do webhook.',
        statusCode: 409,
      );
      await pumpSheet(tester);
      expect(find.byTooltip(help), findsOneWidget);

      await openHelp(tester);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();

      repository.infoFailure = const ApiFailure(
        'Sem conexão. Verifique sua internet e tente de novo.',
        code: ApiFailure.networkError,
      );
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.byTooltip(help), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
    });
  });
}
