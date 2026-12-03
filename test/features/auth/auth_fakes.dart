import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/user.dart';
import 'package:finance_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:fpdart/fpdart.dart';

/// Repositório em memória do cadastro: registra o que foi chamado e permite
/// forçar falhas por método.
class FakeRegisterRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  final sentCodes = <String>[];
  final verifiedCodes = <String>[];
  final registered = <Map<String, String>>[];

  ApiFailure? sendFailure;
  ApiFailure? verifyFailure;
  ApiFailure? registerFailure;

  @override
  Future<Either<ApiFailure, Unit>> sendEmailVerificationCode({
    required String email,
  }) async {
    final failure = sendFailure;
    if (failure != null) return Left(failure);
    sentCodes.add(email);
    return const Right(unit);
  }

  @override
  Future<Either<ApiFailure, String>> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final failure = verifyFailure;
    if (failure != null) return Left(failure);
    verifiedCodes.add(code);
    return Right('token-$email');
  }

  @override
  Future<Either<ApiFailure, User>> register({
    required String name,
    required String lastName,
    required String email,
    required String phone,
    required String cpf,
    required String password,
    required String verificationToken,
  }) async {
    final failure = registerFailure;
    if (failure != null) return Left(failure);
    registered.add({'email': email, 'verificationToken': verificationToken});
    return Right(User(id: '1', name: name, lastName: lastName, email: email));
  }
}
