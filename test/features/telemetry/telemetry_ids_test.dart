import 'package:finance_app_mobile/features/telemetry/domain/services/telemetry_ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o id tem 32 hexadecimais, dentro do que o backend aceita', () {
    final id = newTelemetryId();

    expect(id, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(id, matches(RegExp(r'^[A-Za-z0-9-]{8,64}$')));
  });

  test('ids sorteados não se repetem', () {
    final ids = {for (var i = 0; i < 1000; i++) newTelemetryId()};

    expect(ids, hasLength(1000));
  });
}
