import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/register_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/send_email_verification_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/verify_email_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/presentation/controllers/register_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../auth_fakes.dart';

void main() {
  late FakeRegisterRepository repository;
  late RegisterController controller;

  setUp(() {
    repository = FakeRegisterRepository();
    controller = RegisterController(
      RegisterUseCase(repository),
      SendEmailVerificationCodeUseCase(repository),
      VerifyEmailCodeUseCase(repository),
    );
  });

  tearDown(() => controller.dispose());

  Future<bool> register({String email = 'ana@email.com'}) => controller.register(
    name: 'Ana',
    lastName: 'Souza',
    email: email,
    phone: '11999999999',
    cpf: '12345678901',
    password: '123456',
  );

  test('envia o código para o email normalizado e inicia o intervalo de reenvio',
      () async {
    final sent = await controller.sendEmailCode('  Ana@Email.com ');

    expect(sent, isTrue);
    expect(repository.sentCodes, ['ana@email.com']);
    expect(controller.resendSecondsLeft, 30);
    expect(controller.canResend, isFalse);
  });

  test('não reenvia o código ao voltar e avançar com o mesmo email', () async {
    await controller.sendEmailCode('ana@email.com');
    await controller.sendEmailCode('ANA@email.com');

    expect(repository.sentCodes, hasLength(1));
  });

  test('envia um novo código quando o email muda', () async {
    await controller.sendEmailCode('ana@email.com');
    await controller.sendEmailCode('outra@email.com');

    expect(repository.sentCodes, ['ana@email.com', 'outra@email.com']);
  });

  test('traduz o erro de email já cadastrado', () async {
    repository.sendFailure = const ApiFailure('x', code: 'EMAIL_IN_USE');

    final sent = await controller.sendEmailCode('ana@email.com');

    expect(sent, isFalse);
    expect(controller.status, RegisterStatus.error);
    expect(controller.errorMessage, contains('Já existe uma conta'));
  });

  test('valida o código e cria a conta com o token do mesmo email', () async {
    await controller.sendEmailCode('ana@email.com');
    final verified = await controller.verifyEmailCode(
      email: 'ana@email.com',
      code: '123456',
    );

    expect(verified, isTrue);
    expect(controller.isEmailVerified('Ana@Email.com'), isTrue);

    expect(await register(), isTrue);
    expect(repository.registered.single, {
      'email': 'ana@email.com',
      'verificationToken': 'token-ana@email.com',
    });
    expect(controller.status, RegisterStatus.success);
  });

  test('não cria a conta sem validar o email', () async {
    expect(await register(), isFalse);

    expect(repository.registered, isEmpty);
    expect(controller.errorMessage, 'Confirme seu e-mail antes de criar a conta.');
  });

  test('não cria a conta se o email mudou depois da validação', () async {
    await controller.verifyEmailCode(email: 'ana@email.com', code: '123456');

    expect(await register(email: 'outra@email.com'), isFalse);
    expect(repository.registered, isEmpty);
  });

  test('código incorreto mantém o email sem validação', () async {
    repository.verifyFailure = const ApiFailure('x', code: 'INVALID_CODE');

    final verified = await controller.verifyEmailCode(
      email: 'ana@email.com',
      code: '000000',
    );

    expect(verified, isFalse);
    expect(controller.isEmailVerified('ana@email.com'), isFalse);
    expect(controller.errorMessage, contains('Código incorreto'));
  });

  test('código expirado faz o próximo envio gerar um código novo', () async {
    await controller.sendEmailCode('ana@email.com');
    repository.verifyFailure = const ApiFailure('x', code: 'CODE_EXPIRED');
    await controller.verifyEmailCode(email: 'ana@email.com', code: '123456');

    await controller.sendEmailCode('ana@email.com');

    expect(repository.sentCodes, hasLength(2));
  });

  test('token de verificação expirado exige validar o email de novo', () async {
    await controller.verifyEmailCode(email: 'ana@email.com', code: '123456');
    repository.registerFailure = const ApiFailure(
      'x',
      code: 'INVALID_VERIFICATION_TOKEN',
    );

    expect(await register(), isFalse);

    expect(controller.isEmailVerified('ana@email.com'), isFalse);
    expect(controller.errorMessage, contains('confirmação do e-mail expirou'));
  });

  test('conflito de CPF mantém o email validado para corrigir e tentar de novo',
      () async {
    await controller.verifyEmailCode(email: 'ana@email.com', code: '123456');
    repository.registerFailure = const ApiFailure(
      'Email, CPF ou telefone já cadastrado',
      code: 'USER_ALREADY_EXISTS',
    );

    expect(await register(), isFalse);
    expect(controller.isEmailVerified('ana@email.com'), isTrue);
    expect(controller.errorMessage, 'Email, CPF ou telefone já cadastrado');

    repository.registerFailure = null;
    expect(await register(), isTrue);
  });
}
