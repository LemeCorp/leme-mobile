import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/telemetry/data/datasources/telemetry_local_datasource.dart';
import 'package:finance_app_mobile/features/telemetry/data/datasources/telemetry_remote_datasource.dart';
import 'package:finance_app_mobile/features/telemetry/data/repositories/telemetry_repository_impl.dart';
import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_context.dart';
import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_delivery.dart';
import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_event.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_session_fakes.dart';

/// Responde com um status fixo (ou como se não houvesse rede) e guarda o corpo.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status);

  /// `null` simula aparelho sem rede.
  final int? status;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    final code = status;
    if (code == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'sem rede',
      );
    }
    return ResponseBody.fromString(
      jsonEncode({'accepted': 1, 'rejected': 0}),
      code,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const context = TelemetryContext(
    anonymousId: 'anon-0000-0001',
    platform: 'IOS',
    appVersion: '1.0.0+4',
  );
  final events = [
    TelemetryEvent(
      id: 'evt-00000001',
      name: 'screen_view',
      sessionId: 'sess-0000001',
      occurredAt: DateTime.utc(2026, 12, 11, 12),
      properties: const {'screen': '/plans'},
    ),
  ];

  late _StubAdapter adapter;

  TelemetryRepositoryImpl build(int? status) {
    adapter = _StubAdapter(status);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    return TelemetryRepositoryImpl(
      TelemetryRemoteDataSource(dio),
      TelemetryLocalDataSource(MemoryStorage()),
    );
  }

  Future<dynamic> send(TelemetryRepositoryImpl repository) =>
      repository.send(context: context, sessionId: 'sess-0000001', events: events);

  test('202 sai da fila e o corpo segue o contrato do backend', () async {
    final repository = build(202);

    final result = await send(repository);

    expect(result.getOrElse((_) => TelemetryDelivery.dropped), TelemetryDelivery.delivered);
    expect(adapter.last!.path, '/events');
    expect(adapter.last!.method, 'POST');
    expect(adapter.last!.data, {
      'anonymousId': 'anon-0000-0001',
      'sessionId': 'sess-0000001',
      'platform': 'IOS',
      'appVersion': '1.0.0+4',
      'events': [
        {
          'id': 'evt-00000001',
          'name': 'screen_view',
          'props': {'screen': '/plans'},
          'occurredAt': '2026-12-11T12:00:00.000Z',
        },
      ],
    });
  });

  group('o app sai antes do backend e vice-versa', () {
    for (final status in [404, 400, 403]) {
      test('$status não melhora reenviando: o lote é descartado', () async {
        final result = await send(build(status));

        expect(result.isRight(), isTrue);
        expect(
          result.getOrElse((_) => TelemetryDelivery.delivered),
          TelemetryDelivery.dropped,
        );
      });
    }

    for (final status in [500, 502, 503, 408, 429]) {
      test('$status volta para a fila e tenta de novo depois', () async {
        final result = await send(build(status));

        expect(result.isLeft(), isTrue);
      });
    }

    test('sem rede volta para a fila', () async {
      final result = await send(build(null));

      expect(result.isLeft(), isTrue);
    });
  });
}
