import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/account_deletion_token.dart';
import '../repositories/account_deletion_repository.dart';

class GenerateAccountDeletionTokenUseCase {
  final AccountDeletionRepository _repository;

  GenerateAccountDeletionTokenUseCase(this._repository);

  Future<Either<ApiFailure, AccountDeletionToken>> execute() {
    return _repository.generateToken();
  }
}
