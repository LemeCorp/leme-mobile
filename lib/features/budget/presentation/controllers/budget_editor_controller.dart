import 'package:flutter/material.dart';

import '../../domain/entities/budget_allocation.dart';
import '../../domain/entities/budget_overview.dart';
import '../../domain/entities/budget_plan.dart';
import '../../domain/entities/budget_suggestion.dart';
import '../../domain/usecases/save_budget_usecase.dart';
import '../../domain/usecases/suggest_budget_usecase.dart';
import 'safe_notifier.dart';

enum BudgetEditorStatus { editing, suggesting, saving }

/// Divisão do valor livre em andamento. Os valores ficam em centavos para a
/// soma bater com a conta do backend.
class BudgetEditorController extends ChangeNotifier with SafeNotifier {
  static const _aiLimitReachedCode = 'AI_LIMIT_REACHED';

  final SaveBudgetUseCase _saveBudgetUseCase;
  final SuggestBudgetUseCase _suggestBudgetUseCase;

  BudgetEditorStatus _status = BudgetEditorStatus.editing;
  final Map<String, int> _amounts = {};
  Map<String, double> _committed = const {};
  int _distributable = 0;
  BudgetSource _source = BudgetSource.manual;
  BudgetSuggestion? _suggestion;
  int? _suggestionsLeft;
  String? _errorMessage;

  BudgetEditorController(this._saveBudgetUseCase, this._suggestBudgetUseCase);

  BudgetEditorStatus get status => _status;
  BudgetSuggestion? get suggestion => _suggestion;
  int? get suggestionsLeft => _suggestionsLeft;
  String? get errorMessage => _errorMessage;

  bool get isSaving => _status == BudgetEditorStatus.saving;
  bool get isSuggesting => _status == BudgetEditorStatus.suggesting;
  bool get canSuggest => _suggestionsLeft != 0;

  double get distributable => _reais(_distributable);
  double get distributed => _reais(_total);

  /// Negativo: passou do valor livre.
  double get left => _reais(_distributable - _total);
  bool get isOverLimit => _total > _distributable;
  bool get canSave => _total > 0 && !isOverLimit && !isSaving;

  /// Como cada categoria fica ao salvar: o backend soma o que já está
  /// comprometido nela ao valor distribuído.
  Map<String, double> get plannedByCategory {
    final planned = {..._committed};
    _amounts.forEach((category, cents) {
      planned[category] = (planned[category] ?? 0) + _reais(cents);
    });
    return planned;
  }

  /// Categorias já preenchidas, para a sugestão partir delas.
  List<String> get filledCategories => _amounts.keys.toList();

  int get _total => _amounts.values.fold(0, (sum, cents) => sum + cents);

  double amountOf(String category) => _reais(_amounts[category] ?? 0);

  /// Abre a edição a partir do resumo. Ao salvar, o comprometido é recalculado
  /// e o valor livre encolhe a cada gasto, então cada categoria parte do que
  /// resta nela: assim o planejado continua o mesmo e a soma não passa do
  /// valor livre só por causa do que já foi gasto.
  void start(BudgetOverview overview) {
    _distributable = _cents(overview.distributable);
    _source = overview.budget?.source ?? BudgetSource.manual;
    _committed = overview.committedByCategory;
    _amounts.clear();
    for (final item in overview.budget?.items ?? const <BudgetCategory>[]) {
      if (item.remaining > 0) _amounts[item.category] = _cents(item.remaining);
    }
  }

  void setAmount(String category, double amount) {
    final cents = _cents(amount);
    if (cents > 0) {
      _amounts[category] = cents;
    } else {
      _amounts.remove(category);
    }
    notifyListeners();
  }

  void clearError() => _errorMessage = null;

  /// Pede a sugestão sem aplicá-la. Em caso de erro, devolve `null` e deixa o
  /// motivo em [errorMessage].
  Future<BudgetSuggestion?> requestSuggestion({
    required List<String> categories,
    String? priority,
  }) async {
    _status = BudgetEditorStatus.suggesting;
    _errorMessage = null;
    notifyListeners();

    final result = await _suggestBudgetUseCase.execute(
      categories: categories,
      priority: priority,
    );
    _status = BudgetEditorStatus.editing;

    final suggestion = result.fold(
      (failure) {
        _errorMessage = failure.message;
        if (failure.code == _aiLimitReachedCode) _suggestionsLeft = 0;
        return null;
      },
      (suggestion) {
        _suggestionsLeft = suggestion.suggestionsLeft;
        return suggestion;
      },
    );
    notifyListeners();
    return suggestion;
  }

  /// Troca os valores pelos da sugestão: ela reparte todo o valor livre.
  void applySuggestion(BudgetSuggestion suggestion) {
    _suggestion = suggestion;
    _source = suggestion.isFromAi ? BudgetSource.ai : BudgetSource.manual;
    _distributable = _cents(suggestion.distributable);
    _amounts
      ..clear()
      ..addEntries(
        suggestion.items
            .where((item) => item.amount > 0)
            .map((item) => MapEntry(item.category, _cents(item.amount))),
      );
    notifyListeners();
  }

  /// Salva e devolve o novo resumo. Em caso de erro, devolve `null` e deixa o
  /// motivo em [errorMessage].
  Future<BudgetOverview?> save() async {
    _status = BudgetEditorStatus.saving;
    _errorMessage = null;
    notifyListeners();

    final result = await _saveBudgetUseCase.execute(
      source: _source,
      items: [
        for (final MapEntry(key: category, value: cents) in _amounts.entries)
          BudgetAllocation(category: category, amount: _reais(cents)),
      ],
    );
    _status = BudgetEditorStatus.editing;

    final overview = result.fold((failure) {
      _errorMessage = failure.message;
      return null;
    }, (overview) => overview);
    notifyListeners();
    return overview;
  }

  static int _cents(double reais) => (reais * 100).round();
  static double _reais(int cents) => cents / 100;
}
