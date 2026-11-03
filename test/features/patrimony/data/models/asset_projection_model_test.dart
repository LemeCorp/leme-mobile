import 'package:finance_app_mobile/features/patrimony/data/models/asset_projection_model.dart';
import 'package:finance_app_mobile/features/patrimony/domain/entities/rate_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('usa o mês de referência enviado pela API', () {
    final projection = AssetProjectionModel.fromJson({
      'assetId': '1',
      'assetName': 'CDB',
      'currentValue': 1000,
      'rate': 110,
      'rateType': 'CDI',
      'indexRate': 14.9,
      'effectiveAnnualRate': 16.39,
      'startMonth': '2026-04',
      'maturityDate': '2026-08-20T12:00:00.000Z',
      'endsAtMaturity': true,
      'projectedValues': [
        {'month': 1, 'date': '2026-04', 'value': 1012.73},
        {'month': 2, 'date': '2026-05', 'value': 1025.62},
      ],
    }).toEntity();

    expect(projection.rateType, RateType.cdi);
    expect(projection.endsAtMaturity, isTrue);
    expect(projection.projectedValues.first.date, DateTime(2026, 4));
    expect(projection.projectedValues.last.date, DateTime(2026, 5));
  });

  test('resposta antiga sem date conta a partir do startMonth', () {
    final projection = AssetProjectionModel.fromJson({
      'assetId': '1',
      'assetName': 'CDB',
      'currentValue': 1000,
      'startMonth': '2026-11',
      'projectedValues': [
        {'month': 1, 'value': 1010},
        {'month': 3, 'value': 1030},
      ],
    }).toEntity();

    expect(projection.projectedValues.first.date, DateTime(2026, 11));
    expect(projection.projectedValues.last.date, DateTime(2027, 1));
  });

  test('converte indexadores antigos do app', () {
    expect(RateType.fromJson('PRÉ-FIXADO'), RateType.prefixado);
    expect(RateType.fromJson('IPCA+'), RateType.ipca);
    expect(RateType.fromJson('POUPANÇA'), RateType.poupanca);
    expect(RateType.fromJson('CDB'), RateType.cdi);
    expect(RateType.fromJson(null), isNull);
    expect(RateType.ipca.describe(6), 'IPCA + 6% a.a.');
  });
}
