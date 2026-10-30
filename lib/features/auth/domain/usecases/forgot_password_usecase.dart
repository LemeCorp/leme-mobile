import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../repositories/auth_repository.dart';

class ForgotPasswordUseCase {
  final AuthRepository _repository;

  ForgotPasswordUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute({required String email}) {
    return _repository.forgotPassword(email: email);
  }
}
