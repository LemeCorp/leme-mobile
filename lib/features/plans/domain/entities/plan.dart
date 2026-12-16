import 'package:equatable/equatable.dart';

import 'plan_feature.dart';
import 'plan_gate.dart';

enum PlanType {
  free('FREE'),
  plus('PLUS'),
  pro('PRO'),
  unknown('UNKNOWN');

  final String value;
  const PlanType(this.value);

  static PlanType fromString(String type) {
    return PlanType.values.firstWhere(
      (e) => e.value.toUpperCase() == type.toUpperCase(),
      orElse: () => PlanType.unknown,
    );
  }
}

class Plan extends Equatable {
  final String id;
  final String type;
  final String name;
  final String? description;
  final double price;
  final String billingPeriod;
  final bool active;

  /// Produto da assinatura na App Store (`null` = plano sem compra pela
  /// Apple). No iOS o preço vem do StoreKit, nunca de [price].
  final String? appleProductId;
  final List<PlanFeature> features;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Plan({
    required this.id,
    required this.type,
    required this.name,
    this.description,
    required this.price,
    required this.billingPeriod,
    required this.active,
    this.appleProductId,
    this.features = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  PlanType get planType => PlanType.fromString(type);

  bool get isFree => planType == PlanType.free;
  bool get isPlus => planType == PlanType.plus;
  bool get isPro => planType == PlanType.pro;

  String get formattedPrice {
    if (price == 0) return 'R\$ 0,00';
    return 'R\$ ${price.toStringAsFixed(2).replaceAll('.', ',')}/mês';
  }

  PlanFeature? getFeature(PlanFeatureCode code) {
    try {
      return features.firstWhere((f) => f.featureCode == code);
    } catch (_) {
      return null;
    }
  }

  /// A feature está ligada ao plano e marcada como incluída.
  bool includes(PlanFeatureCode code) => getFeature(code)?.included ?? false;

  bool unlocks(PlanGate gate) => gate.unlockedBy.any(includes);

  /// Limite de uma feature de quantidade (MAX_CARDS); `null` = ilimitado.
  /// Mesma regra do backend: sem a feature ligada ou sem `limit` não há
  /// limite, e `included` não conta.
  int? limitOf(PlanFeatureCode code) => getFeature(code)?.limit;

  @override
  List<Object?> get props => [
        id,
        type,
        name,
        description,
        price,
        billingPeriod,
        active,
        appleProductId,
        features,
        createdAt,
        updatedAt,
      ];
}
