import '../../domain/entities/telemetry_context.dart';
import '../../domain/entities/telemetry_event.dart';

/// Corpo de `POST /events`.
class TelemetryBatchModel {
  const TelemetryBatchModel({
    required this.context,
    required this.sessionId,
    required this.events,
  });

  final TelemetryContext context;
  final String sessionId;
  final List<TelemetryEvent> events;

  Map<String, dynamic> toJson() => {
    'anonymousId': context.anonymousId,
    'sessionId': sessionId,
    'platform': context.platform,
    'appVersion': context.appVersion,
    'events': [for (final event in events) _eventToJson(event)],
  };

  static Map<String, dynamic> _eventToJson(TelemetryEvent event) => {
    'id': event.id,
    'name': event.name,
    'props': event.properties,
    'occurredAt': event.occurredAt.toUtc().toIso8601String(),
  };
}
