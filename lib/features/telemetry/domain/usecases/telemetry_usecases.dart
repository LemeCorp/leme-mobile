import 'package:fpdart/fpdart.dart';

import '../entities/telemetry_context.dart';
import '../entities/telemetry_delivery.dart';
import '../entities/telemetry_event.dart';
import '../repositories/telemetry_repository.dart';

class GetTelemetryContextUseCase {
  final TelemetryRepository _repository;

  GetTelemetryContextUseCase(this._repository);

  Future<Either<String, TelemetryContext>> execute() => _repository.context();
}

class SendTelemetryEventsUseCase {
  final TelemetryRepository _repository;

  SendTelemetryEventsUseCase(this._repository);

  Future<Either<String, TelemetryDelivery>> execute({
    required TelemetryContext context,
    required String sessionId,
    required List<TelemetryEvent> events,
  }) {
    return _repository.send(
      context: context,
      sessionId: sessionId,
      events: events,
    );
  }
}
