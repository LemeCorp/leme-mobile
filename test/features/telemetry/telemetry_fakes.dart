import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_context.dart';
import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_delivery.dart';
import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_event.dart';
import 'package:finance_app_mobile/features/telemetry/domain/repositories/telemetry_repository.dart';
import 'package:fpdart/fpdart.dart';

class SentBatch {
  SentBatch(this.context, this.sessionId, this.events);

  final TelemetryContext context;
  final String sessionId;
  final List<TelemetryEvent> events;

  List<String> get names => [for (final event in events) event.name];
}

/// Repositório em memória: guarda o que foi enviado e responde na ordem de
/// [results] (depois de esgotados, `delivered`).
class FakeTelemetryRepository implements TelemetryRepository {
  FakeTelemetryRepository({
    this.contextResult = const Right(
      TelemetryContext(
        anonymousId: 'anon-0000-0001',
        platform: 'ANDROID',
        appVersion: '1.0.0+4',
      ),
    ),
    List<Either<String, TelemetryDelivery>>? results,
  }) : results = [...?results];

  Either<String, TelemetryContext> contextResult;
  final List<Either<String, TelemetryDelivery>> results;
  final List<SentBatch> sent = [];

  @override
  Future<Either<String, TelemetryContext>> context() async => contextResult;

  @override
  Future<Either<String, TelemetryDelivery>> send({
    required TelemetryContext context,
    required String sessionId,
    required List<TelemetryEvent> events,
  }) async {
    sent.add(SentBatch(context, sessionId, [...events]));
    if (results.isEmpty) return const Right(TelemetryDelivery.delivered);
    return results.removeAt(0);
  }
}
