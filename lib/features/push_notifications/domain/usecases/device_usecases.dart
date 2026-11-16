import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../repositories/device_repository.dart';

class RegisterDeviceUseCase {
  final DeviceRepository _repository;

  RegisterDeviceUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute(String token, String platform) =>
      _repository.register(token, platform);
}

class UnregisterDeviceUseCase {
  final DeviceRepository _repository;

  UnregisterDeviceUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> execute(String token) =>
      _repository.unregister(token);
}
