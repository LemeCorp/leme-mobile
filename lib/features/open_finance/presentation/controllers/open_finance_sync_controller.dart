import 'package:flutter/material.dart';

import '../../../budget/presentation/controllers/safe_notifier.dart';
import '../../domain/entities/open_finance_sync.dart';
import '../../domain/usecases/open_finance_usecases.dart';
import '../../domain/usecases/sync_open_finance_expenses_usecase.dart';

enum OpenFinanceSyncStatus { loading, idle, syncing }

/// Configurações de uma conta: liga e desliga a sincronização de gastos e
/// sincroniza na hora.
class OpenFinanceSyncController extends ChangeNotifier with SafeNotifier {
  final GetOpenFinanceSyncSettingsUseCase _getSettings;
  final SaveOpenFinanceSyncSettingsUseCase _saveSettings;
  final SyncOpenFinanceExpensesUseCase _sync;

  late String _accountId;
  OpenFinanceSyncStatus _status = OpenFinanceSyncStatus.loading;
  OpenFinanceSyncSettings _settings = const OpenFinanceSyncSettings();
  String? _errorMessage;

  OpenFinanceSyncController(this._getSettings, this._saveSettings, this._sync);

  OpenFinanceSyncStatus get status => _status;
  OpenFinanceSyncSettings get settings => _settings;

  /// Motivo da última sincronização que falhou.
  String? get errorMessage => _errorMessage;

  bool get isSyncing => _status == OpenFinanceSyncStatus.syncing;

  Future<void> load(String accountId) async {
    _accountId = accountId;
    _status = OpenFinanceSyncStatus.loading;
    notifyListeners();

    _settings = await _getSettings.execute(accountId);
    _status = OpenFinanceSyncStatus.idle;
    notifyListeners();
  }

  /// Ao ligar, já sincroniza; ao desligar, as despesas que entraram ficam.
  /// Devolve o resultado da sincronização, quando ela roda.
  Future<OpenFinanceAccountSync?> setEnabled(bool enabled) async {
    final previous = _settings;
    _settings = _settings.copyWith(enabled: enabled);
    _errorMessage = null;
    notifyListeners();

    final saved = await _saveSettings.execute(_accountId, _settings);
    if (saved.isLeft()) {
      _settings = previous;
      _errorMessage = saved.getLeft().toNullable()!.message;
      notifyListeners();
      return OpenFinanceAccountSync(
        accountId: _accountId,
        error: _errorMessage,
      );
    }
    return enabled ? syncNow() : null;
  }

  Future<OpenFinanceAccountSync> syncNow() async {
    _status = OpenFinanceSyncStatus.syncing;
    _errorMessage = null;
    notifyListeners();

    final result = await _sync.execute(accountId: _accountId);
    final outcome = result.fold(
      (failure) =>
          OpenFinanceAccountSync(accountId: _accountId, error: failure.message),
      (report) =>
          report.of(_accountId) ??
          OpenFinanceAccountSync(accountId: _accountId),
    );
    _errorMessage = outcome.error;
    _settings = await _getSettings.execute(_accountId);
    _status = OpenFinanceSyncStatus.idle;
    notifyListeners();
    return outcome;
  }
}
