import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/plan_change.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_payment.dart';
import '../../domain/usecases/subscription_usecases.dart';

enum SubscriptionLoadStatus { initial, loading, success, error }

/// Gestão da assinatura (telas 09 a 15).
class SubscriptionController extends ChangeNotifier {
  final GetSubscriptionUseCase _getSubscriptionUseCase;
  final GetPaymentHistoryUseCase _getPaymentHistoryUseCase;
  final PreviewPlanChangeUseCase _previewPlanChangeUseCase;
  final ChangePlanUseCase _changePlanUseCase;
  final CancelSubscriptionUseCase _cancelSubscriptionUseCase;
  final ReactivateSubscriptionUseCase _reactivateSubscriptionUseCase;
  final RetryPaymentUseCase _retryPaymentUseCase;

  SubscriptionController(
    this._getSubscriptionUseCase,
    this._getPaymentHistoryUseCase,
    this._previewPlanChangeUseCase,
    this._changePlanUseCase,
    this._cancelSubscriptionUseCase,
    this._reactivateSubscriptionUseCase,
    this._retryPaymentUseCase,
  );

  SubscriptionLoadStatus _status = SubscriptionLoadStatus.initial;
  SubscriptionLoadStatus _paymentsStatus = SubscriptionLoadStatus.initial;
  SubscriptionLoadStatus _previewStatus = SubscriptionLoadStatus.initial;
  Subscription? _subscription;
  List<SubscriptionPayment> _payments = [];
  PlanChangePreview? _preview;
  ApiFailure? _failure;
  bool _busy = false;

  SubscriptionLoadStatus get status => _status;
  SubscriptionLoadStatus get paymentsStatus => _paymentsStatus;
  SubscriptionLoadStatus get previewStatus => _previewStatus;
  Subscription? get subscription => _subscription;
  List<SubscriptionPayment> get payments => _payments;
  PlanChangePreview? get preview => _preview;
  ApiFailure? get failure => _failure;
  String? get errorMessage => _failure?.message;
  bool get isBusy => _busy;

  Future<void> load() async {
    _status = SubscriptionLoadStatus.loading;
    _failure = null;
    notifyListeners();

    final result = await _getSubscriptionUseCase();
    result.fold(
      (failure) {
        _failure = failure;
        _status = SubscriptionLoadStatus.error;
      },
      (subscription) {
        _subscription = subscription;
        _status = SubscriptionLoadStatus.success;
      },
    );
    notifyListeners();
  }

  Future<void> loadPayments() async {
    _paymentsStatus = SubscriptionLoadStatus.loading;
    _failure = null;
    notifyListeners();

    final result = await _getPaymentHistoryUseCase();
    result.fold(
      (failure) {
        _failure = failure;
        _paymentsStatus = SubscriptionLoadStatus.error;
      },
      (payments) {
        _payments = payments;
        _paymentsStatus = SubscriptionLoadStatus.success;
      },
    );
    notifyListeners();
  }

  Future<void> loadPreview(String planId) async {
    _previewStatus = SubscriptionLoadStatus.loading;
    _preview = null;
    _failure = null;
    notifyListeners();

    final result = await _previewPlanChangeUseCase(planId);
    result.fold(
      (failure) {
        _failure = failure;
        _previewStatus = SubscriptionLoadStatus.error;
      },
      (preview) {
        _preview = preview;
        _previewStatus = SubscriptionLoadStatus.success;
      },
    );
    notifyListeners();
  }

  /// Agenda o downgrade para o fim do período (sem cobrança).
  Future<bool> scheduleDowngrade(String planId) => _act(() async {
    final result = await _changePlanUseCase(planId);
    return result.map((change) => change.subscription);
  });

  Future<bool> cancel({String? reason}) =>
      _act(() => _cancelSubscriptionUseCase(reason: reason));

  /// Desfaz um cancelamento ou downgrade agendado.
  Future<bool> reactivate() => _act(_reactivateSubscriptionUseCase.call);

  /// Cobra de novo a mensalidade em aberto no cartão da assinatura.
  Future<bool> retryPayment() async {
    final success = await _act(() => _retryPaymentUseCase());
    final subscription = _subscription;
    if (success && subscription != null && !subscription.isActive) {
      _failure = ApiFailure(
        subscription.openPayment?.failureReason ??
            'O pagamento ainda não foi aprovado.',
        code: 'PAYMENT_REFUSED',
      );
      notifyListeners();
      return false;
    }
    return success;
  }

  Future<bool> _act(
    Future<Either<ApiFailure, Subscription?>> Function() action,
  ) async {
    _busy = true;
    _failure = null;
    notifyListeners();

    final result = await action();
    final success = result.fold(
      (failure) {
        _failure = failure;
        return false;
      },
      (subscription) {
        _subscription = subscription;
        return true;
      },
    );

    _busy = false;
    notifyListeners();
    return success;
  }
}
