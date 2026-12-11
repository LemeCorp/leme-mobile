import 'package:dio/dio.dart';

import '../models/telemetry_event_model.dart';

class TelemetryRemoteDataSource {
  final Dio _dio;

  TelemetryRemoteDataSource(this._dio);

  /// O Dio do app já manda a chave da API e, havendo sessão, o token: o
  /// backend liga os eventos ao usuário só por ele, nunca pelo corpo.
  Future<void> send(TelemetryBatchModel batch) async {
    await _dio.post<void>(
      '/events',
      data: batch.toJson(),
      options: Options(
        sendTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
      ),
    );
  }
}
