import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/login_result.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<Either<String, LoginResult>> login({
    required String login,
    required String password,
  });

  Future<Either<String, User>> register({
    required String name,
    required String lastName,
    required String email,
    required String phone,
    required String cpf,
    required String password,
  });

  Future<Either<String, User>> updateUser({
    required String id,
    String? name,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? password,
  });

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
