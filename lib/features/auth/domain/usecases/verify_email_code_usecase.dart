import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../repositories/auth_repository.dart';

class VerifyEmailCodeUseCase {
  final AuthRepository _repository;

  VerifyEmailCodeUseCase(this._repository);

  /// Retorna o `verificationToken` (válido por 30 minutos) exigido no cadastro.
  Future<Either<ApiFailure, String>> execute({
    required String email,
    required String code,
  }) {
    return _repository.verifyEmailCode(email: email, code: code);
  }
}
