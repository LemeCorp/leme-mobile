import 'package:finance_app_mobile/features/home/domain/entities/expense.dart';
import 'package:flutter_test/flutter_test.dart';

Expense _expense({
  String id = '1',
  String type = 'EXPENSE',
  String source = 'MANUAL',
}) => Expense(
  id: id,
  description: 'Gasto',
  value: 10,
  category: 'OTHERS',
  paymentMethod: 'PIX',
  date: '2026-12-01',
  type: type,
  source: source,
);

void main() {
  group('Expense.kind', () {
    test('lançamento manual é avulso', () {
      expect(_expense().kind, ExpenseKind.manual);
    });

    test('id prefixado com fixed_ é despesa fixa', () {
      final expense = _expense(id: 'fixed_abc');
      expect(expense.isFixed, isTrue);
      expect(expense.kind, ExpenseKind.fixed);
    });

    test('parcela de empréstimo', () {
      expect(_expense(type: 'LOAN_INSTALLMENT').kind, ExpenseKind.loan);
    });

    test('sincronizado do Open Finance', () {
      expect(_expense(source: 'OPEN_FINANCE').kind, ExpenseKind.openFinance);
    });

    test('segue a prioridade da etiqueta: fixa > empréstimo > Open Finance', () {
      expect(
        _expense(id: 'fixed_1', type: 'LOAN_INSTALLMENT').kind,
        ExpenseKind.fixed,
      );
      expect(
        _expense(type: 'LOAN_INSTALLMENT', source: 'OPEN_FINANCE').kind,
        ExpenseKind.loan,
      );
    });
  });
}
