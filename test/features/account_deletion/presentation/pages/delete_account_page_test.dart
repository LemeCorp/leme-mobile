import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/account_deletion/domain/usecases/generate_account_deletion_token_usecase.dart';
import 'package:finance_app_mobile/features/account_deletion/presentation/controllers/account_deletion_controller.dart';
import 'package:finance_app_mobile/features/account_deletion/presentation/pages/delete_account_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../account_deletion_fakes.dart';

void main() {
  late FakeAccountDeletionRepository repository;

  setUp(() {
    repository = FakeAccountDeletionRepository();
    GetIt.instance.registerFactory<AccountDeletionController>(
      () => AccountDeletionController(
        GenerateAccountDeletionTokenUseCase(repository),
      ),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpPage(WidgetTester tester, {double height = 900}) async {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const DeleteAccountPage()),
    );
  }

  testWidgets('explica o processo e avisa que a exclusão é permanente',
      (tester) async {
    await pumpPage(tester);

    expect(find.text('Excluir conta'), findsOneWidget);
    expect(find.textContaining('A exclusão é permanente'), findsOneWidget);
    expect(find.text('Como funciona'), findsOneWidget);
    expect(find.text('Gerar token'), findsOneWidget);
    expect(find.text('Seu token'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mostra o token agrupado e o tempo restante', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Gerar token'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Seu token'), findsOneWidget);
    expect(find.text('K7QM X2PD'), findsOneWidget);
    expect(find.text('Expira em 2:00'), findsOneWidget);
    expect(find.text('Gerar novo token'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Expira em 1:55'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('copia o token sem espaço e sem hífen', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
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
    // Tela pequena de propósito: o token tem que estar à vista sem rolar.
    await pumpPage(tester, height: 640);
    await tester.tap(find.text('Gerar token'));
    await tester.pump();
    await tester.pump();

    final button = tester.getCenter(find.text('Copiar token'));
    expect(button.dy, lessThan(640), reason: 'botão fora da tela');
    await tester.tap(find.text('Copiar token'));
    await tester.pump();

    expect(copied, 'K7QMX2PD');
  });

  testWidgets('avisa quando o token expira e oferece gerar outro',
      (tester) async {
    repository.validity = const Duration(seconds: 2);
    await pumpPage(tester);
    await tester.tap(find.text('Gerar token'));
    await tester.pump();
    await tester.pump();
    expect(find.text('K7QM X2PD'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));

    expect(find.text('K7QM X2PD'), findsNothing);
    expect(find.textContaining('O token expirou'), findsOneWidget);
    expect(find.text('Gerar token'), findsOneWidget);
  });

  testWidgets('mostra o erro quando não consegue gerar', (tester) async {
    repository.failure = const ApiFailure('Sem conexão.');
    await pumpPage(tester);

    await tester.tap(find.text('Gerar token'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Sem conexão.'), findsWidgets);
    expect(find.text('Seu token'), findsNothing);
  });
}
