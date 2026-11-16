import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/repositories/device_repository.dart';
import '../datasources/device_remote_datasource.dart';

class DeviceRepositoryImpl implements DeviceRepository {
  final DeviceRemoteDataSource _remote;

  DeviceRepositoryImpl(this._remote);

  @override
  Future<Either<ApiFailure, Unit>> register(
    String token,
    String platform,
  ) async {
    try {
      await _remote.register(token, platform);
      return const Right(unit);
    } catch (e) {
      return Left(
        ApiFailure.from(e, fallback: 'Não foi possível ligar as notificações.'),
      );
    }
  }

  @override
  Future<Either<ApiFailure, Unit>> unregister(String token) async {
    try {
      await _remote.unregister(token);
      return const Right(unit);
    } catch (e) {
      return Left(
        ApiFailure.from(
          e,
          fallback: 'Não foi possível desligar as notificações.',
        ),
      );
    }
  }
}
