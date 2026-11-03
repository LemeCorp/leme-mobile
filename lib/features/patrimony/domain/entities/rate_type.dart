import '../../../../core/formatters/display_formatters.dart';

/// Indexador da rentabilidade. O que o campo "taxa" significa muda por tipo,
/// espelhando o `RateType` da API.
enum RateType {
  cdi,
  prefixado,
  ipca,
  selic,
  igpm,
  monthly,
  poupanca;

  String get displayName {
    switch (this) {
      case RateType.cdi:
        return '% do CDI';
      case RateType.prefixado:
        return 'Pré-fixado';
      case RateType.ipca:
        return 'IPCA +';
      case RateType.selic:
        return '% da Selic';
      case RateType.igpm:
        return 'IGP-M +';
      case RateType.monthly:
        return 'Taxa mensal';
      case RateType.poupanca:
        return 'Regra da poupança';
    }
  }

  String get jsonValue {
    switch (this) {
      case RateType.cdi:
        return 'CDI';
      case RateType.prefixado:
        return 'PREFIXADO';
      case RateType.ipca:
        return 'IPCA';
      case RateType.selic:
        return 'SELIC';
      case RateType.igpm:
        return 'IGPM';
      case RateType.monthly:
        return 'MONTHLY';
      case RateType.poupanca:
        return 'POUPANCA';
    }
  }

  /// Poupança segue a regra oficial e não pede taxa.
  bool get requiresRate => this != RateType.poupanca;

  String get rateLabel {
    switch (this) {
      case RateType.cdi:
        return 'Percentual do CDI';
      case RateType.selic:
        return 'Percentual da Selic';
      case RateType.ipca:
      case RateType.igpm:
        return 'Taxa acima do índice';
      case RateType.prefixado:
        return 'Taxa ao ano';
      case RateType.monthly:
        return 'Taxa ao mês';
      case RateType.poupanca:
        return 'Taxa';
    }
  }

  String get rateHint {
    switch (this) {
      case RateType.cdi:
        return '110';
      case RateType.selic:
        return '100';
      case RateType.ipca:
      case RateType.igpm:
        return '6,00';
      case RateType.prefixado:
        return '12,50';
      case RateType.monthly:
        return '1,00';
      case RateType.poupanca:
        return '';
    }
  }

  String get rateSuffix {
    switch (this) {
      case RateType.cdi:
      case RateType.selic:
        return '%';
      case RateType.monthly:
        return '% a.m.';
      default:
        return '% a.a.';
    }
  }

  /// "110% do CDI", "IPCA + 6% a.a.", "12,5% a.a."...
  String describe(double? rate) {
    if (rate == null || !requiresRate) return displayName;
    final pct = formatPercent(rate, decimals: rate % 1 == 0 ? 0 : 2);
    switch (this) {
      case RateType.cdi:
        return '$pct do CDI';
      case RateType.selic:
        return '$pct da Selic';
      case RateType.ipca:
        return 'IPCA + $pct a.a.';
      case RateType.igpm:
        return 'IGP-M + $pct a.a.';
      case RateType.prefixado:
        return '$pct a.a.';
      case RateType.monthly:
        return '$pct a.m.';
      case RateType.poupanca:
        return displayName;
    }
  }

  /// Aceita também os valores antigos que o app gravava ("PRÉ-FIXADO", "IPCA+"...).
  static RateType? fromJson(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'CDI':
      case 'CDB':
        return RateType.cdi;
      case 'PREFIXADO':
      case 'PRÉ-FIXADO':
      case 'PRE-FIXADO':
      case 'YEARLY':
      case 'OUTRO':
        return RateType.prefixado;
      case 'IPCA':
      case 'IPCA+':
        return RateType.ipca;
      case 'SELIC':
        return RateType.selic;
      case 'IGPM':
      case 'IGPM+':
        return RateType.igpm;
      case 'MONTHLY':
        return RateType.monthly;
      case 'POUPANCA':
      case 'POUPANÇA':
        return RateType.poupanca;
      default:
        return null;
    }
  }
}
