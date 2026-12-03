import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/account_deletion/domain/entities/account_deletion_token.dart';
import 'package:finance_app_mobile/features/account_deletion/domain/repositories/account_deletion_repository.dart';
import 'package:fpdart/fpdart.dart';

class FakeAccountDeletionRepository implements AccountDeletionRepository {
  int generated = 0;
  ApiFailure? failure;
  String token = 'K7QMX2PD';
  Duration validity = const Duration(seconds: 120);

  @override
  Future<Either<ApiFailure, AccountDeletionToken>> generateToken() async {
    final error = failure;
    if (error != null) return Left(error);
    generated++;
    return Right(AccountDeletionToken(value: token, validity: validity));
  }
}
