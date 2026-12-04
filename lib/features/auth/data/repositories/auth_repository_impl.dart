import 'package:finance_app_mobile/core/error/dio_exception_custom.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/login_result.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<String, LoginResult>> login({
    required String login,
    required String password,
  }) async {
    try {
      final response = await _remoteDataSource.login(
        login: login,
        password: password,
      );
      return Right(LoginResult(
        token: response.token,
        user: response.user.toEntity(),
      ));
    } catch (e) {
      DioExceptionCustom exception = DioExceptionCustom.fromJson(e);
      return Left(exception.message);
    }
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
    try {
      final response = await _remoteDataSource.register(
        name: name,
        lastName: lastName,
        email: email,
        phone: phone,
        cpf: cpf,
        password: password,
        verificationToken: verificationToken,
      );
      return Right(response.toEntity());
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: 'Erro ao criar conta'));
    }
  }

  @override
  Future<Either<ApiFailure, Unit>> sendEmailVerificationCode({
    required String email,
  }) async {
    try {
      await _remoteDataSource.sendEmailVerificationCode(email: email);
      return const Right(unit);
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: 'Não foi possível enviar o código.'));
    }
  }

  @override
  Future<Either<ApiFailure, String>> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    try {
      final verificationToken = await _remoteDataSource.verifyEmailCode(
        email: email,
        code: code,
      );
      return Right(verificationToken);
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: 'Não foi possível validar o código.'));
    }
  }

  @override
  Future<Either<String, User>> updateUser({
    required String id,
    String? name,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? password,
    String? avatar,
    bool clearAvatar = false,
  }) async {
    try {
      final response = await _remoteDataSource.updateUser(
        id: id,
        name: name,
        lastName: lastName,
        email: email,
        phone: phone,
        currentPassword: currentPassword,
        password: password,
        avatar: avatar,
        clearAvatar: clearAvatar,
      );
      return Right(response.toEntity());
    } catch (e) {
      return Left('Erro ao atualizar perfil: $e');
    }
  }

  @override
  Future<Either<String, User>> getUser(String id) async {
    try {
      final response = await _remoteDataSource.getUser(id);
      return Right(response.toEntity());
    } catch (e) {
      return Left('Erro ao carregar o perfil: $e');
    }
  }

  @override
  Future<Either<ApiFailure, Unit>> forgotPassword({
    required String email,
  }) async {
    try {
      await _remoteDataSource.forgotPassword(email: email);
      return const Right(unit);
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: 'Não foi possível enviar o código.'));
    }
  }

  @override
  Future<Either<ApiFailure, String>> verifyResetCode({
    required String email,
    required String code,
  }) async {
    try {
      final resetToken = await _remoteDataSource.verifyResetCode(
        email: email,
        code: code,
      );
      return Right(resetToken);
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: 'Não foi possível validar o código.'));
    }
  }

  @override
  Future<Either<ApiFailure, Unit>> resetPassword({
    required String resetToken,
    required String password,
  }) async {
    try {
      await _remoteDataSource.resetPassword(
        resetToken: resetToken,
        password: password,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: 'Não foi possível alterar a senha.'));
    }
  }
}
