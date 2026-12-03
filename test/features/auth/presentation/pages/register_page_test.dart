import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/register_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/send_email_verification_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/verify_email_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/presentation/controllers/register_controller.dart';
import 'package:finance_app_mobile/features/auth/presentation/pages/register_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../auth_fakes.dart';

void main() {
  late FakeRegisterRepository repository;

  setUp(() {
    repository = FakeRegisterRepository();
    GetIt.instance.registerFactory<RegisterController>(
      () => RegisterController(
        RegisterUseCase(repository),
        SendEmailVerificationCodeUseCase(repository),
        VerifyEmailCodeUseCase(repository),
      ),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpRegister(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        routes: {'/login': (_) => const Scaffold(body: Text('Login'))},
        home: const RegisterPage(),
      ),
    );
  }

  Future<void> fill(WidgetTester tester, String label, String value) async {
    final field = find.descendant(
      of: find.byWidgetPredicate((w) => w is LemeTextField && w.label == label),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(field, value);
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> completeFirstStep(WidgetTester tester) async {
    await fill(tester, 'Nome', 'Ana');
    await fill(tester, 'Sobrenome', 'Souza');
    await fill(tester, 'CPF', '12345678901');
    await fill(tester, 'Telefone', '11999999999');
    await tapButton(tester, 'Continuar');
  }

  Future<void> completeSecondStep(WidgetTester tester) async {
    await fill(tester, 'E-mail', 'Ana@Email.com');
    await fill(tester, 'Senha', '123456');
    await fill(tester, 'Confirmar senha', '123456');
    await tapButton(tester, 'Continuar');
  }

  testWidgets('tem três etapas e a terceira valida o email por código',
      (tester) async {
    await pumpRegister(tester);
    expect(find.text('Etapa 1 de 3 · Dados pessoais'), findsOneWidget);

    await completeFirstStep(tester);
    expect(find.text('Etapa 2 de 3 · Dados de acesso'), findsOneWidget);
    expect(repository.sentCodes, isEmpty);

    await completeSecondStep(tester);
    expect(find.text('Etapa 3 de 3 · Validação do e-mail'), findsOneWidget);
    expect(repository.sentCodes, ['ana@email.com']);
    expect(find.textContaining('Ana@Email.com'), findsOneWidget);

    await fill(tester, 'Código', '123456');
    await tester.pumpAndSettle();

    expect(repository.verifiedCodes, ['123456']);
    expect(repository.registered.single['email'], 'ana@email.com');
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('não avança da etapa 2 se o email já tem conta', (tester) async {
    repository.sendFailure = const ApiFailure('x', code: 'EMAIL_IN_USE');
    await pumpRegister(tester);

    await completeFirstStep(tester);
    await completeSecondStep(tester);

    expect(find.text('Etapa 2 de 3 · Dados de acesso'), findsOneWidget);
    expect(find.textContaining('Já existe uma conta'), findsOneWidget);
  });

  testWidgets('exige 6 dígitos e não cria a conta com código incorreto',
      (tester) async {
    await pumpRegister(tester);
    await completeFirstStep(tester);
    await completeSecondStep(tester);

    await tapButton(tester, 'Criar conta');
    expect(find.text('Digite o código recebido'), findsOneWidget);
    expect(repository.verifiedCodes, isEmpty);

    repository.verifyFailure = const ApiFailure('x', code: 'INVALID_CODE');
    await fill(tester, 'Código', '000000');
    await tester.pumpAndSettle();

    expect(find.textContaining('Código incorreto'), findsOneWidget);
    expect(repository.registered, isEmpty);
    expect(find.text('Etapa 3 de 3 · Validação do e-mail'), findsOneWidget);
  });

  testWidgets('voltar e avançar não reenvia o código', (tester) async {
    await pumpRegister(tester);
    await completeFirstStep(tester);
    await completeSecondStep(tester);

    await tapButton(tester, 'Voltar');
    expect(find.text('Etapa 2 de 3 · Dados de acesso'), findsOneWidget);

    await tapButton(tester, 'Continuar');
    expect(find.text('Etapa 3 de 3 · Validação do e-mail'), findsOneWidget);
    expect(repository.sentCodes, hasLength(1));
  });

  testWidgets('o reenvio fica bloqueado durante o intervalo', (tester) async {
    await pumpRegister(tester);
    await completeFirstStep(tester);
    await completeSecondStep(tester);

    expect(find.textContaining('Reenviar em 0:'), findsOneWidget);
    final resend = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Reenviar código'),
    );
    expect(resend.onPressed, isNull);

    await tester.pump(const Duration(seconds: 31));
    await tester.tap(find.text('Reenviar código'));
    await tester.pumpAndSettle();

    expect(repository.sentCodes, hasLength(2));
  });
}
