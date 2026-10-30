import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../repositories/auth_repository.dart';

class VerifyResetCodeUseCase {
  final AuthRepository _repository;

  VerifyResetCodeUseCase(this._repository);

  /// Retorna o `resetToken` (válido por 10 minutos) para a troca de senha.
  Future<Either<ApiFailure, String>> execute({
    required String email,
    required String code,
  }) {
    return _repository.verifyResetCode(email: email, code: code);
  }
}
