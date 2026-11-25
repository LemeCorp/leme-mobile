import 'package:flutter/material.dart';

import '../../../budget/presentation/controllers/safe_notifier.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_statement.dart';
import '../../domain/usecases/get_open_finance_statement_usecase.dart';

enum OpenFinanceStatementStatus { loading, success, error }

/// Itens da fatura do cartão, montados pela API a partir do Pluggy.
class OpenFinanceStatementController extends ChangeNotifier with SafeNotifier {
  final GetOpenFinanceStatementUseCase _getStatement;

  OpenFinanceStatementStatus _status = OpenFinanceStatementStatus.loading;
  OpenFinanceStatement? _statement;
  String? _errorMessage;

  OpenFinanceStatementController(this._getStatement);

  OpenFinanceStatementStatus get status => _status;
  OpenFinanceStatement? get statement => _statement;
  String? get errorMessage => _errorMessage;

  Future<void> load(OpenFinanceAccount account) async {
    _status = OpenFinanceStatementStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _getStatement.execute(account);
    result.fold(
      (failure) {
        _errorMessage = failure.message;
        _status = OpenFinanceStatementStatus.error;
      },
      (statement) {
        _statement = statement;
        _status = OpenFinanceStatementStatus.success;
      },
    );
    notifyListeners();
  }
}
