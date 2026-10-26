import 'plan.dart';
import 'plan_feature.dart';

bool _offers(Plan plan, PlanFeature feature) =>
    plan.features.any((f) => f.code == feature.code && f.included);

int? _cardLimit(Plan plan) {
  final feature = plan.getFeature(PlanFeatureCode.maxCards);
  if (feature == null || !feature.included) return 0;
  return feature.limit;
}

/// Recursos que [to] libera em relação a [from] ("Liberado agora").
List<String> planGains(Plan from, Plan to) {
  final gains = <String>[];
  for (final feature in to.features.where((f) => f.included)) {
    if (feature.isMaxCards) {
      final before = _cardLimit(from);
      final after = feature.limit;
      final unlocked = before != null && (after == null || after > before);
      if (unlocked) gains.add(feature.name);
    } else if (!_offers(from, feature)) {
      gains.add(feature.name);
    }
  }
  return gains;
}

/// O que deixa de existir ao ir de [from] para [to] ("Você vai perder").
List<String> planLosses(Plan from, Plan to) {
  final losses = <String>[];
  for (final feature in from.features.where((f) => f.included)) {
    if (feature.isMaxCards) {
      final before = feature.limit;
      final after = _cardLimit(to);
      if (after != null && (before == null || before > after)) {
        losses.add('${feature.name} (o ${to.name} permite até $after)');
      }
    } else if (!_offers(to, feature)) {
      losses.add(feature.name);
    }
  }
  return losses;
}

/// Como fica a conta no plano gratuito, a partir do plano atual ("No Free").
List<String> freePlanRestrictions(Plan current, Plan free) {
  final lines = <String>[];
  for (final feature in current.features.where((f) => f.included)) {
    if (feature.isMaxCards) {
      final after = _cardLimit(free);
      final before = feature.limit;
      if (after != null && (before == null || before > after)) {
        lines.add('Até $after cartões de crédito');
      }
    } else if (!_offers(free, feature)) {
      final name = feature.name;
      lines.add('Sem ${name[0].toLowerCase()}${name.substring(1)}');
    }
  }
  return lines;
}
