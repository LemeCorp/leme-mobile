import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';

import '../../domain/entities/telemetry_context.dart';
import '../../domain/entities/telemetry_delivery.dart';
import '../../domain/entities/telemetry_event.dart';
import '../../domain/repositories/telemetry_repository.dart';
import '../datasources/telemetry_local_datasource.dart';
import '../datasources/telemetry_remote_datasource.dart';
import '../models/telemetry_event_model.dart';

class TelemetryRepositoryImpl implements TelemetryRepository {
  final TelemetryRemoteDataSource _remote;
  final TelemetryLocalDataSource _local;

  TelemetryRepositoryImpl(this._remote, this._local);

  @override
  Future<Either<String, TelemetryContext>> context() async {
    try {
      final platform = _local.platform();
      if (platform == null) {
        return const Left('Telemetria só em Android e iOS');
      }
      return Right(
        TelemetryContext(
          anonymousId: await _local.anonymousId(),
          platform: platform,
          appVersion: await _local.appVersion(),
        ),
      );
    } catch (e) {
      return Left('Erro: $e');
    }
  }

  @override
  Future<Either<String, TelemetryDelivery>> send({
    required TelemetryContext context,
    required String sessionId,
    required List<TelemetryEvent> events,
  }) async {
    final batch = TelemetryBatchModel(
      context: context,
      sessionId: sessionId,
      events: events,
    );
    try {
      await _remote.send(batch);
      return const Right(TelemetryDelivery.delivered);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // Sem resposta, servidor fora do ar, tempo esgotado ou limite de uso:
      // tentar de novo depois pode dar certo. O resto (404 de um backend
      // ainda sem a rota, 400, 403) não melhora reenviando o mesmo lote.
      final retry =
          status == null || status >= 500 || status == 408 || status == 429;
      if (retry) return Left('Erro: ${e.message}');
      return const Right(TelemetryDelivery.dropped);
    } catch (_) {
      return const Right(TelemetryDelivery.dropped);
    }
  }
}
