import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/plan.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/usecases/get_plans_usecase.dart';
import '../../domain/usecases/get_user_plan_usecase.dart';
import '../../domain/usecases/subscription_usecases.dart';

enum PlansStatus { initial, loading, success, error }

/// Catálogo de planos (tela 02) com o plano efetivo e a assinatura atual.
class PlansController extends ChangeNotifier {
  final GetPlansUseCase _getPlansUseCase;
  final GetUserPlanUseCase _getUserPlanUseCase;
  final GetSubscriptionUseCase _getSubscriptionUseCase;

  PlansController(
    this._getPlansUseCase,
    this._getUserPlanUseCase,
    this._getSubscriptionUseCase,
  );

  PlansStatus _status = PlansStatus.initial;
  String? _errorMessage;
  List<Plan> _plans = [];
  Plan? _currentPlan;
  Subscription? _subscription;

  PlansStatus get status => _status;
  bool get isLoading => _status == PlansStatus.loading;
  String? get errorMessage => _errorMessage;
  List<Plan> get plans => _plans;
  Plan? get currentPlan => _currentPlan;
  Subscription? get subscription => _subscription;

  Plan? get freePlan {
    for (final plan in _plans) {
      if (plan.isFree) return plan;
    }
    return null;
  }

  bool isCurrent(Plan plan) => _currentPlan?.id == plan.id;

  Future<void> loadPlans() async {
    _status = PlansStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final (plansResult, userPlanResult, subscriptionResult) = await (
      _getPlansUseCase(),
      _getUserPlanUseCase(),
      _getSubscriptionUseCase(),
    ).wait;

    plansResult.fold(
      (error) => _errorMessage = error,
      (plans) => _plans = plans,
    );
    userPlanResult.fold((_) {}, (plan) => _currentPlan = plan);
    subscriptionResult.fold((_) {}, (sub) => _subscription = sub);
    _currentPlan ??= freePlan;

    _status = _errorMessage == null ? PlansStatus.success : PlansStatus.error;
    notifyListeners();
  }
}
