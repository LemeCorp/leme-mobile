import 'package:flutter/material.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/card_input.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/usecases/billing_usecases.dart';

enum PaymentMethodsStatus { initial, loading, success, error }

/// Cartões de cobrança (telas 04 e 12).
class PaymentMethodsController extends ChangeNotifier {
  final GetPaymentMethodsUseCase _getPaymentMethodsUseCase;
  final AddPaymentMethodUseCase _addPaymentMethodUseCase;
  final SetDefaultPaymentMethodUseCase _setDefaultPaymentMethodUseCase;
  final RemovePaymentMethodUseCase _removePaymentMethodUseCase;

  PaymentMethodsController(
    this._getPaymentMethodsUseCase,
    this._addPaymentMethodUseCase,
    this._setDefaultPaymentMethodUseCase,
    this._removePaymentMethodUseCase,
  );

  PaymentMethodsStatus _status = PaymentMethodsStatus.initial;
  List<PaymentMethod> _methods = [];
  ApiFailure? _failure;
  bool _saving = false;
  String? _busyId;

  PaymentMethodsStatus get status => _status;
  List<PaymentMethod> get methods => _methods;
  ApiFailure? get failure => _failure;
  String? get errorMessage => _failure?.message;
  bool get isSaving => _saving;
  String? get busyId => _busyId;

  /// Cartões que ainda podem ser cobrados.
  List<PaymentMethod> get usableMethods =>
      _methods.where((m) => !m.expired).toList();

  PaymentMethod? get defaultMethod {
    for (final method in _methods) {
      if (method.isDefault) return method;
    }
    return null;
  }

  Future<void> load() async {
    _status = PaymentMethodsStatus.loading;
    _failure = null;
    notifyListeners();

    final result = await _getPaymentMethodsUseCase();
    result.fold(
      (failure) {
        _failure = failure;
        _status = PaymentMethodsStatus.error;
      },
      (methods) {
        _methods = methods;
        _status = PaymentMethodsStatus.success;
      },
    );
    notifyListeners();
  }

  /// Tokeniza e salva o cartão. Retorna o cartão criado ou `null` se falhou.
  Future<PaymentMethod?> add(CardInput card) async {
    _saving = true;
    _failure = null;
    notifyListeners();

    final result = await _addPaymentMethodUseCase(card);
    PaymentMethod? created;
    result.fold((failure) => _failure = failure, (method) {
      created = method;
      _methods = [
        method,
        for (final m in _methods)
          if (method.isDefault) _withoutDefault(m) else m,
      ];
    });

    _saving = false;
    notifyListeners();
    return created;
  }

  Future<bool> setDefault(String id) async {
    _busyId = id;
    _failure = null;
    notifyListeners();

    final result = await _setDefaultPaymentMethodUseCase(id);
    final success = result.fold(
      (failure) {
        _failure = failure;
        return false;
      },
      (methods) {
        _methods = methods;
        return true;
      },
    );

    _busyId = null;
    notifyListeners();
    return success;
  }

  Future<bool> remove(String id) async {
    _busyId = id;
    _failure = null;
    notifyListeners();

    final result = await _removePaymentMethodUseCase(id);
    final success = result.isRight();
    result.fold((failure) => _failure = failure, (_) {});

    _busyId = null;
    notifyListeners();
    if (success) await load();
    return success;
  }

  PaymentMethod _withoutDefault(PaymentMethod m) => PaymentMethod(
    id: m.id,
    brand: m.brand,
    last4: m.last4,
    expMonth: m.expMonth,
    expYear: m.expYear,
    holderName: m.holderName,
    isDefault: false,
    expired: m.expired,
  );
}
