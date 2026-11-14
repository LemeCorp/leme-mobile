import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_sync_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ({DateTime from, DateTime to}) window(
    DateTime today, {
    int? closingDay = 5,
    DateTime? lastSyncAt,
  }) => OpenFinanceSyncWindow.of(
    today: today,
    closingDay: closingDay,
    lastSyncAt: lastSyncAt,
  );

  test('fechamento 5, dia 14/11: de 05/11 a 05/12', () {
    expect(window(DateTime(2026, 11, 14, 15)), (
      from: DateTime(2026, 11, 5),
      to: DateTime(2026, 12, 5),
    ));
  });

  test('no dia do fechamento ainda vale o período que termina nele', () {
    expect(window(DateTime(2026, 12, 5)), (
      from: DateTime(2026, 11, 5),
      to: DateTime(2026, 12, 5),
    ));
  });

  test('no dia seguinte ao fechamento vira sozinho', () {
    expect(window(DateTime(2026, 12, 6)), (
      from: DateTime(2026, 12, 5),
      to: DateTime(2027, 1, 5),
    ));
  });

  test('antes do fechamento: o período que começou no mês anterior', () {
    expect(window(DateTime(2027, 1, 2)), (
      from: DateTime(2026, 12, 5),
      to: DateTime(2027, 1, 5),
    ));
  });

  test('fechamento 31 em mês curto vira o último dia', () {
    expect(window(DateTime(2027, 2, 10), closingDay: 31), (
      from: DateTime(2027, 1, 31),
      to: DateTime(2027, 2, 28),
    ));
    expect(window(DateTime(2027, 3, 1), closingDay: 31), (
      from: DateTime(2027, 2, 28),
      to: DateTime(2027, 3, 31),
    ));
  });

  test('sem fechamento configurado, o mês inteiro', () {
    expect(window(DateTime(2026, 11, 14), closingDay: null), (
      from: DateTime(2026, 11),
      to: DateTime(2026, 11, 30),
    ));
  });

  test('última sincronização antes do período: começa nela, para não '
      'perder as compras da virada', () {
    expect(
      window(DateTime(2026, 12, 10), lastSyncAt: DateTime(2026, 12, 1, 9)),
      (from: DateTime(2026, 12, 1), to: DateTime(2027, 1, 5)),
    );
  });

  test('mas no máximo um ciclo para trás', () {
    expect(window(DateTime(2026, 12, 10), lastSyncAt: DateTime(2026, 9, 20)), (
      from: DateTime(2026, 11, 5),
      to: DateTime(2027, 1, 5),
    ));
  });

  test('sincronizou dentro do período: nada muda', () {
    expect(window(DateTime(2026, 11, 14), lastSyncAt: DateTime(2026, 11, 10)), (
      from: DateTime(2026, 11, 5),
      to: DateTime(2026, 12, 5),
    ));
  });
}
