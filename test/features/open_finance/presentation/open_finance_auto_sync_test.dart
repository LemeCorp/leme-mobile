import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/sync_open_finance_expenses_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_auto_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  late FakeOpenFinanceRepository repository;
  late DateTime now;
  late OpenFinanceAutoSync autoSync;

  setUp(() {
    now = DateTime(2026, 11, 14, 10);
    repository =
        FakeOpenFinanceRepository(
            pluggyItems: {
              'item': fakeBank(
                itemId: 'item',
                accounts: [fakeAccount(id: 'acc', itemId: 'item')],
              ),
            },
            linked: ['item'],
            latency: Duration.zero,
          )
          ..syncSettings['acc'] = const OpenFinanceSyncSettings(enabled: true)
          ..transactions['acc'] = [
            OpenFinanceTransaction(
              id: 'tx',
              accountId: 'acc',
              description: 'Pix',
              amount: -20,
              date: DateTime(2026, 11, 10),
            ),
          ];
    final sync = SyncOpenFinanceExpensesUseCase(
      repository,
      FakeCardRepository(),
      FakeExpensesRepository(),
      now: () => now,
    );
    autoSync = OpenFinanceAutoSync(sync, now: () => now);
  });

  test('devolve quantos gastos entraram', () async {
    expect(await autoSync.run(), 1);
  });

  test('não roda de novo antes do intervalo', () async {
    await autoSync.run();
    now = now.add(const Duration(minutes: 5));

    expect(await autoSync.run(), 0);
    expect(repository.loads, 1);
  });

  test('roda de novo depois do intervalo', () async {
    await autoSync.run();
    now = now.add(OpenFinanceAutoSync.interval);

    await autoSync.run();

    expect(repository.loads, 2);
  });

  test('chamadas ao mesmo tempo dividem uma rodada só', () async {
    final results = await Future.wait([autoSync.run(), autoSync.run()]);

    expect(results, [1, 1]);
    expect(repository.loads, 1);
  });

  test('erro fica calado: devolve zero', () async {
    repository.rejectSession = true;

    expect(await autoSync.run(), 0);
  });
}
