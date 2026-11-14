import '../../domain/usecases/sync_open_finance_expenses_usecase.dart';

/// Sincronização automática dos gastos, chamada ao abrir a Home e ao voltar
/// para ela. Roda no máximo a cada [interval] e nunca duas ao mesmo tempo;
/// erros ficam calados (a tela da conta mostra o motivo ao sincronizar lá).
class OpenFinanceAutoSync {
  static const interval = Duration(minutes: 15);

  final SyncOpenFinanceExpensesUseCase _sync;
  final DateTime Function() _now;

  DateTime? _lastRun;
  Future<int>? _running;

  OpenFinanceAutoSync(this._sync, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Quantas despesas entraram.
  Future<int> run() {
    final running = _running;
    if (running != null) return running;

    final last = _lastRun;
    if (last != null && _now().difference(last) < interval) {
      return Future.value(0);
    }
    _lastRun = _now();
    return _running = _runOnce().whenComplete(() => _running = null);
  }

  Future<int> _runOnce() async {
    final result = await _sync.execute();
    return result.fold((_) => 0, (report) => report.imported);
  }
}
