import 'package:flutter/material.dart';

import '../../domain/entities/budget_overview.dart';
import '../../domain/usecases/get_budget_overview_usecase.dart';
import 'safe_notifier.dart';

enum BudgetPageStatus { initial, loading, success, incomeRequired, error }

/// Resumo do ciclo e planejamento salvo.
class BudgetController extends ChangeNotifier with SafeNotifier {
  static const incomeRequiredCode = 'INCOME_REQUIRED';

  final GetBudgetOverviewUseCase _getBudgetOverviewUseCase;

  BudgetPageStatus _status = BudgetPageStatus.initial;
  BudgetOverview? _overview;
  String? _errorMessage;

  BudgetController(this._getBudgetOverviewUseCase);

  BudgetPageStatus get status => _status;
  BudgetOverview? get overview => _overview;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _status = BudgetPageStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _getBudgetOverviewUseCase.execute();
    result.fold(
      (failure) {
        _errorMessage = failure.message;
        if (failure.code == incomeRequiredCode) {
          _overview = null;
          _status = BudgetPageStatus.incomeRequired;
        } else {
          _status = BudgetPageStatus.error;
        }
      },
      (overview) {
        _overview = overview;
        _status = BudgetPageStatus.success;
      },
    );
    notifyListeners();
  }

  /// Usa o resumo devolvido ao salvar, sem buscar de novo.
  void applySaved(BudgetOverview overview) {
    _overview = overview;
    _status = BudgetPageStatus.success;
    _errorMessage = null;
    notifyListeners();
  }
}
