import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/plan.dart';
import '../../domain/entities/plan_feature.dart';
import '../../domain/entities/plan_gate.dart';
import '../../domain/usecases/get_plans_usecase.dart';
import '../../domain/usecases/get_user_plan_usecase.dart';

enum PlanAccessStatus { initial, loading, success, error }

/// Plano efetivo do usuário (`/users/:id/plan`) e catálogo (`/plans`), de onde
/// saem as travas do app. Singleton: as telas consultam sem buscar de novo.
class PlanAccessController extends ChangeNotifier {
  final GetUserPlanUseCase _getUserPlanUseCase;
  final GetPlansUseCase _getPlansUseCase;

  PlanAccessController(this._getUserPlanUseCase, this._getPlansUseCase);

  PlanAccessStatus _status = PlanAccessStatus.initial;
  String? _errorMessage;
  Plan? _currentPlan;
  List<Plan> _plans = [];
  Future<void>? _loading;

  PlanAccessStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Plan? get currentPlan => _currentPlan;
  List<Plan> get plans => _plans;
  bool get isLoaded => _currentPlan != null;

  /// Chamadas simultâneas aguardam a mesma busca.
  Future<void> load() =>
      _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    _status = PlanAccessStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final (userPlanResult, plansResult) = await (
      _getUserPlanUseCase(),
      _getPlansUseCase(),
    ).wait;

    plansResult.fold((_) {}, (plans) => _plans = plans);
    // Em erro fica o último plano conhecido
    userPlanResult.fold(
      (error) => _errorMessage = error,
      (plan) => _currentPlan = plan ?? _freePlan,
    );

    _status = _errorMessage == null
        ? PlanAccessStatus.success
        : PlanAccessStatus.error;
    notifyListeners();
  }

  Plan? get _freePlan {
    for (final plan in _plans) {
      if (plan.isFree) return plan;
    }
    return null;
  }

  /// Sem plano carregado (falha de rede) a trava fica aberta: quem paga não é
  /// barrado por instabilidade, e os recursos dependem da API de todo modo.
  bool canUse(PlanGate gate) => _currentPlan?.unlocks(gate) ?? true;

  /// Limite do plano atual para [code]; `null` = ilimitado ou plano desconhecido.
  int? limitOf(PlanFeatureCode code) => _currentPlan?.limitOf(code);

  /// Plano mais barato do catálogo que libera [gate], para o convite de assinatura.
  Plan? cheapestPlanUnlocking(PlanGate gate) {
    Plan? cheapest;
    for (final plan in _plans) {
      if (!plan.unlocks(gate)) continue;
      if (cheapest == null || plan.price < cheapest.price) cheapest = plan;
    }
    return cheapest;
  }
}
