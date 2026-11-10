import 'package:flutter/material.dart';

import '../../../budget/presentation/controllers/safe_notifier.dart';
import '../../domain/entities/open_finance_account.dart';

/// Contas do Open Finance com dados mockados: toda conta adicionada volta
/// como Nubank depois de [latency].
class OpenFinanceAccountsController extends ChangeNotifier with SafeNotifier {
  final Duration latency;

  final List<OpenFinanceAccount> _accounts = [];

  OpenFinanceAccountsController({
    this.latency = const Duration(milliseconds: 800),
  });

  List<OpenFinanceAccount> get accounts => List.unmodifiable(_accounts);

  bool hasAccount(String accountId) {
    final id = accountId.trim();
    return _accounts.any((account) => account.id == id);
  }

  /// Coloca a conta no fim da lista; um ID repetido é ignorado.
  Future<void> addAccount(String accountId) async {
    final id = accountId.trim();
    if (id.isEmpty || hasAccount(id)) return;

    await Future<void>.delayed(latency);

    if (hasAccount(id)) return;
    _accounts.add(_mockAccount(id));
    notifyListeners();
  }

  /// Número e saldo saem do ID: cada conta mostra valores diferentes, e a
  /// mesma conta mostra sempre os mesmos.
  static OpenFinanceAccount _mockAccount(String id) {
    final seed = id.codeUnits.fold<int>(
      7,
      (acc, unit) => (acc * 31 + unit) % 100000000,
    );
    return OpenFinanceAccount(
      id: id,
      institutionName: 'Nubank',
      type: OpenFinanceAccountType.checking,
      branch: '0001',
      number: '${seed % 9000000 + 1000000}-${seed % 10}',
      balance: 250 + (seed % 1500000) / 100,
      updatedAt: DateTime.now(),
    );
  }
}
