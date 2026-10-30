import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../repositories/auth_repository.dart';

class ResetPasswordUseCase {
  final AuthRepository _repository;

  ResetPasswordUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute({
    required String resetToken,
    required String password,
  }) {
    return _repository.resetPassword(
      resetToken: resetToken,
      password: password,
    );
  }
}
