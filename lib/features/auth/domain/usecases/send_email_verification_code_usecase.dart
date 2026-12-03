import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../repositories/auth_repository.dart';

class SendEmailVerificationCodeUseCase {
  final AuthRepository _repository;

  SendEmailVerificationCodeUseCase(this._repository);

  /// Envia (ou reenvia) o código de validação do email do cadastro.
  Future<Either<ApiFailure, Unit>> execute({required String email}) {
    return _repository.sendEmailVerificationCode(email: email);
  }
}
