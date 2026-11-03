import 'package:equatable/equatable.dart';

import 'rate_type.dart';

class ProjectedValue extends Equatable {
  final int month;

  /// Primeiro dia do mês de referência.
  final DateTime date;
  final double value;

  const ProjectedValue({required this.month, required this.date, required this.value});

  @override
  List<Object?> get props => [month, date, value];
}

class AssetProjection extends Equatable {
  final String assetId;
  final String assetName;
  final double currentValue;
  final double? rate;
  final RateType? rateType;
  final double? indexRate;
  final double? effectiveAnnualRate;
  final DateTime? maturityDate;
  final bool endsAtMaturity;
  final List<ProjectedValue> projectedValues;

  const AssetProjection({
    required this.assetId,
    required this.assetName,
    required this.currentValue,
    this.rate,
    this.rateType,
    this.indexRate,
    this.effectiveAnnualRate,
    this.maturityDate,
    this.endsAtMaturity = false,
    required this.projectedValues,
  });

  @override
  List<Object?> get props => [
        assetId,
        assetName,
        currentValue,
        rate,
        rateType,
        indexRate,
        effectiveAnnualRate,
        maturityDate,
        endsAtMaturity,
        projectedValues,
      ];
}
