import 'package:fpdart/fpdart.dart';

import '../entities/telemetry_context.dart';
import '../entities/telemetry_delivery.dart';
import '../entities/telemetry_event.dart';

abstract class TelemetryRepository {
  /// Instalação, plataforma e versão. `Left` quando a telemetria não vale para
  /// este aparelho (só Android e iOS).
  Future<Either<String, TelemetryContext>> context();

  /// Envia um lote de uma única sessão. `Left` quando vale tentar de novo mais
  /// tarde (sem rede, servidor fora do ar); `Right` quando o lote saiu da fila,
  /// aceito ou recusado de vez.
  Future<Either<String, TelemetryDelivery>> send({
    required TelemetryContext context,
    required String sessionId,
    required List<TelemetryEvent> events,
  });
}
