import 'package:flutter/material.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/billing_customer.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/plan_change.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/usecases/billing_usecases.dart';
import '../../domain/usecases/subscription_usecases.dart';

/// Contratação de um plano novo ou upgrade com cobrança proporcional.
enum CheckoutMode { subscribe, upgrade }

enum CheckoutStatus { idle, processing, success, refused, pending, error }

/// Fluxo que termina numa cobrança (telas 02 a 08 e o upgrade da tela 10).
///
/// O plano só é considerado ativo pelo que o servidor responde: quando a
/// cobrança fica em análise, a assinatura é consultada até sair do PENDING.
class CheckoutController extends ChangeNotifier {
  final GetBillingCustomerUseCase _getBillingCustomerUseCase;
  final SaveBillingCustomerUseCase _saveBillingCustomerUseCase;
  final SubscribeUseCase _subscribeUseCase;
  final ChangePlanUseCase _changePlanUseCase;
  final GetSubscriptionUseCase _getSubscriptionUseCase;
  final Future<void> Function(Duration) _wait;
  final int pollAttempts;
  final Duration pollInterval;

  CheckoutController(
    this._getBillingCustomerUseCase,
    this._saveBillingCustomerUseCase,
    this._subscribeUseCase,
    this._changePlanUseCase,
    this._getSubscriptionUseCase, {
    Future<void> Function(Duration)? wait,
    this.pollAttempts = 10,
    this.pollInterval = const Duration(seconds: 3),
  }) : _wait = wait ?? Future<void>.delayed;

  CheckoutMode _mode = CheckoutMode.subscribe;
  CheckoutStatus _status = CheckoutStatus.idle;
  Plan? _plan;
  Plan? _fromPlan;
  PlanChangePreview? _preview;
  BillingCustomer? _customer;
  PaymentMethod? _paymentMethod;
  Subscription? _subscription;
  ApiFailure? _failure;
  bool _loadingCustomer = false;
  bool _savingCustomer = false;
  bool _newCardRequested = false;

  CheckoutMode get mode => _mode;
  CheckoutStatus get status => _status;
  Plan? get plan => _plan;
  Plan? get fromPlan => _fromPlan;
  PlanChangePreview? get preview => _preview;
  BillingCustomer? get customer => _customer;
  PaymentMethod? get paymentMethod => _paymentMethod;
  Subscription? get subscription => _subscription;
  ApiFailure? get failure => _failure;
  bool get isLoadingCustomer => _loadingCustomer;
  bool get isSavingCustomer => _savingCustomer;
  bool get isUpgrade => _mode == CheckoutMode.upgrade;

  /// Valor cobrado hoje: a mensalidade ou o proporcional do upgrade.
  double get chargedToday =>
      isUpgrade ? (_preview?.proration ?? 0) : (_plan?.price ?? 0);

  /// Começa a contratação de [plan] a partir de [currentPlan] (o Free).
  void startSubscribe(Plan plan, {Plan? currentPlan}) {
    _mode = CheckoutMode.subscribe;
    _plan = plan;
    _fromPlan = currentPlan;
    _preview = null;
    _paymentMethod = null;
    _reset();
  }

  /// Upgrade cobrado no cartão da assinatura.
  void startUpgrade(PlanChangePreview preview, {PaymentMethod? card}) {
    _mode = CheckoutMode.upgrade;
    _plan = preview.toPlan;
    _fromPlan = preview.fromPlan;
    _preview = preview;
    _paymentMethod = card;
    _reset();
  }

  void _reset() {
    _status = CheckoutStatus.idle;
    _subscription = null;
    _failure = null;
    notifyListeners();
  }

  Future<void> loadCustomer() async {
    _loadingCustomer = true;
    notifyListeners();
    final result = await _getBillingCustomerUseCase();
    result.fold((_) {}, (customer) => _customer = customer);
    _loadingCustomer = false;
    notifyListeners();
  }

  Future<bool> saveCustomer(BillingCustomer customer) async {
    _savingCustomer = true;
    _failure = null;
    notifyListeners();

    final result = await _saveBillingCustomerUseCase(customer);
    final success = result.fold(
      (failure) {
        _failure = failure;
        return false;
      },
      (saved) {
        _customer = saved;
        return true;
      },
    );

    _savingCustomer = false;
    notifyListeners();
    return success;
  }

  /// Pede que a etapa do cartão abra direto no formulário (após uma recusa).
  void requestNewCard() => _newCardRequested = true;

  /// Lê e limpa o pedido de [requestNewCard].
  bool consumeNewCardRequest() {
    final requested = _newCardRequested;
    _newCardRequested = false;
    return requested;
  }

  void selectPaymentMethod(PaymentMethod method) {
    _paymentMethod = method;
    notifyListeners();
  }

  /// Faz a cobrança e define o resultado em [status].
  Future<void> confirm() async {
    final plan = _plan;
    if (plan == null) return;

    _status = CheckoutStatus.processing;
    _failure = null;
    notifyListeners();

    if (isUpgrade) {
      final result = await _changePlanUseCase(plan.id);
      await result.fold(_onFailure, (change) async {
        _subscription = change.subscription;
        if (change.applied) {
          _status = CheckoutStatus.success;
        } else {
          await _poll();
        }
      });
    } else {
      final result = await _subscribeUseCase(
        planId: plan.id,
        paymentMethodId: _paymentMethod?.id,
      );
      await result.fold(_onFailure, (subscription) async {
        _subscription = subscription;
        if (subscription.hasAccess) {
          _status = CheckoutStatus.success;
        } else if (subscription.firstPaymentRefused) {
          _refused(subscription.openPayment?.failureReason);
        } else {
          await _poll();
        }
      });
    }
    notifyListeners();
  }

  Future<void> _onFailure(ApiFailure failure) async {
    _failure = failure;
    switch (failure.code) {
      case 'PAYMENT_REFUSED':
        _status = CheckoutStatus.refused;
      // A cobrança pode ter sido feita: o resultado vem da consulta
      case 'PAYMENT_PROCESSING' || ApiFailure.networkTimeout:
        await _poll();
      default:
        _status = CheckoutStatus.error;
    }
  }

  void _refused(String? reason) {
    _status = CheckoutStatus.refused;
    if (reason != null) _failure = ApiFailure(reason, code: 'PAYMENT_REFUSED');
  }

  Future<void> _poll() async {
    for (var attempt = 0; attempt < pollAttempts; attempt++) {
      await _wait(pollInterval);
      final result = await _getSubscriptionUseCase();
      final subscription = result.getOrElse((_) => null);
      if (subscription == null) continue;
      _subscription = subscription;

      if (isUpgrade) {
        if (subscription.plan.id == _plan?.id) {
          _status = CheckoutStatus.success;
          return;
        }
      } else if (subscription.hasAccess) {
        _status = CheckoutStatus.success;
        return;
      } else if (subscription.firstPaymentRefused) {
        _refused(subscription.openPayment?.failureReason);
        return;
      }
    }
    _status = CheckoutStatus.pending;
  }
}
