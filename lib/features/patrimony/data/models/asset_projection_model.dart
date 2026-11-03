import 'package:equatable/equatable.dart';

import '../../domain/entities/asset_projection.dart';
import '../../domain/entities/rate_type.dart';

class ProjectedValueModel extends Equatable {
  final int month;
  final DateTime date;
  final double value;

  const ProjectedValueModel({required this.month, required this.date, required this.value});

  /// [startMonth] cobre respostas antigas da API, que não mandavam `date`.
  factory ProjectedValueModel.fromJson(Map<String, dynamic> json, DateTime startMonth) {
    final month = json['month'] as int;
    final date = json['date'] as String?;
    return ProjectedValueModel(
      month: month,
      date: date != null
          ? DateTime.parse('$date-01')
          : DateTime(startMonth.year, startMonth.month + month - 1),
      value: (json['value'] as num).toDouble(),
    );
  }

  ProjectedValue toEntity() => ProjectedValue(month: month, date: date, value: value);

  @override
  List<Object?> get props => [month, date, value];
}

class AssetProjectionModel extends Equatable {
  final String assetId;
  final String assetName;
  final double currentValue;
  final double? rate;
  final String? rateType;
  final double? indexRate;
  final double? effectiveAnnualRate;
  final DateTime? maturityDate;
  final bool endsAtMaturity;
  final List<ProjectedValueModel> projectedValues;

  const AssetProjectionModel({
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

  factory AssetProjectionModel.fromJson(Map<String, dynamic> json) {
    final startMonth = json['startMonth'] as String?;
    final now = DateTime.now();
    final start = startMonth != null
        ? DateTime.parse('$startMonth-01')
        : DateTime(now.year, now.month + 1);
    final maturity = json['maturityDate'] as String?;

    return AssetProjectionModel(
      assetId: json['assetId'] as String,
      assetName: json['assetName'] as String,
      currentValue: (json['currentValue'] as num).toDouble(),
      rate: (json['rate'] as num?)?.toDouble(),
      rateType: json['rateType'] as String?,
      indexRate: (json['indexRate'] as num?)?.toDouble(),
      effectiveAnnualRate: (json['effectiveAnnualRate'] as num?)?.toDouble(),
      maturityDate: maturity != null ? DateTime.parse(maturity).toLocal() : null,
      endsAtMaturity: json['endsAtMaturity'] as bool? ?? false,
      projectedValues: (json['projectedValues'] as List)
          .map((e) =>
              ProjectedValueModel.fromJson(e as Map<String, dynamic>, start))
          .toList(),
    );
  }

  AssetProjection toEntity() {
    return AssetProjection(
      assetId: assetId,
      assetName: assetName,
      currentValue: currentValue,
      rate: rate,
      rateType: RateType.fromJson(rateType),
      indexRate: indexRate,
      effectiveAnnualRate: effectiveAnnualRate,
      maturityDate: maturityDate,
      endsAtMaturity: endsAtMaturity,
      projectedValues: projectedValues.map((e) => e.toEntity()).toList(),
    );
  }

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
