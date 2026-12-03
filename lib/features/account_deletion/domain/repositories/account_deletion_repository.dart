import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/account_deletion_token.dart';

abstract class AccountDeletionRepository {
  /// Gera o token de exclusão da conta. Um novo token invalida o anterior.
  Future<Either<ApiFailure, AccountDeletionToken>> generateToken();
}
