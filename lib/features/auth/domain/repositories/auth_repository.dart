import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/login_result.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<Either<String, LoginResult>> login({
    required String login,
    required String password,
  });

  /// Cria a conta. O [verificationToken] vem de [verifyEmailCode] e precisa ser
  /// do mesmo email.
  Future<Either<ApiFailure, User>> register({
    required String name,
    required String lastName,
    required String email,
    required String phone,
    required String cpf,
    required String password,
    required String verificationToken,
  });

  /// Envia o código de 6 dígitos (válido por 10 min) para validar o email do cadastro.
  Future<Either<ApiFailure, Unit>> sendEmailVerificationCode({
    required String email,
  });

  /// Valida o código e devolve o `verificationToken` exigido no cadastro.
  Future<Either<ApiFailure, String>> verifyEmailCode({
    required String email,
    required String code,
  });

  /// [clearAvatar] apaga o avatar na API (volta para a inicial do nome).
  Future<Either<String, User>> updateUser({
    required String id,
    String? name,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? password,
    String? avatar,
    bool clearAvatar = false,
  });

  Future<Either<String, User>> getUser(String id);

  /// Verifica se o email existe e envia um código de 6 dígitos (válido por 1 min).
  Future<Either<ApiFailure, Unit>> forgotPassword({required String email});

  /// Valida o código recebido e devolve o `resetToken` usado na troca de senha.
  Future<Either<ApiFailure, String>> verifyResetCode({
    required String email,
    required String code,
  });

  Future<Either<ApiFailure, Unit>> resetPassword({
    required String resetToken,
    required String password,
  });
}
