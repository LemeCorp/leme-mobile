import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/account_deletion_token.dart';
import '../../domain/repositories/account_deletion_repository.dart';
import '../datasources/account_deletion_remote_datasource.dart';

class AccountDeletionRepositoryImpl implements AccountDeletionRepository {
  final AccountDeletionRemoteDataSource _remoteDataSource;

  AccountDeletionRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<ApiFailure, AccountDeletionToken>> generateToken() async {
    try {
      final model = await _remoteDataSource.generateToken();
      return Right(model.toEntity());
    } catch (e) {
      return Left(
        ApiFailure.from(e, fallback: 'Não foi possível gerar o token.'),
      );
    }
  }
}
