import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';

/// Aparelhos que recebem push: a API guarda o token do Firebase de cada um.
abstract class DeviceRepository {
  /// [platform]: `ANDROID` ou `IOS`.
  Future<Either<ApiFailure, Unit>> register(String token, String platform);

  Future<Either<ApiFailure, Unit>> unregister(String token);
}
