import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/budget/presentation/widgets/budget_division_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> labels(List<BudgetShare> shares) =>
      shares.map((share) => share.label).toList();

  Color colorOf(List<BudgetShare> shares, String label) =>
      shares.firstWhere((share) => share.label == label).color;

  test('ignora categorias sem valor', () {
    final shares = budgetShares({'FOOD': 100, 'HEALTH': 0, 'LEISURE': -5});

    expect(labels(shares), ['Alimentação']);
  });

  test('segue a ordem das categorias, não o tamanho', () {
    final shares = budgetShares({'LEISURE': 900, 'FOOD': 100, 'HOUSING': 500});

    expect(labels(shares), ['Alimentação', 'Moradia', 'Lazer']);
  });

  test('usa as cores na sequência validada, sem pular', () {
    final shares = budgetShares({'LEISURE': 1, 'TAXES': 1, 'FOOD': 1});

    expect(shares.map((share) => share.color), AppColors.series.take(3));
  });

  test('mudar um valor não troca as cores', () {
    final before = budgetShares({'FOOD': 100, 'HOUSING': 900, 'HEALTH': 500});
    final after = budgetShares({'FOOD': 5000, 'HOUSING': 1, 'HEALTH': 500});

    for (final label in ['Alimentação', 'Moradia', 'Saúde']) {
      expect(colorOf(after, label), colorOf(before, label));
    }
  });

  test('seis categorias cabem sem agrupar', () {
    final shares = budgetShares({
      'FOOD': 6,
      'HOUSING': 5,
      'TRANSPORT': 4,
      'HEALTH': 3,
      'EDUCATION': 2,
      'LEISURE': 1,
    });

    expect(shares, hasLength(6));
    expect(labels(shares), isNot(contains('Outros')));
  });

  test('acima de seis partes, as menores vão para Outros', () {
    final shares = budgetShares({
      'FOOD': 70,
      'HOUSING': 60,
      'TRANSPORT': 50,
      'HEALTH': 40,
      'EDUCATION': 30,
      'LEISURE': 20,
      'CLOTHING': 10,
    });

    expect(labels(shares), [
      'Alimentação',
      'Moradia',
      'Transporte',
      'Saúde',
      'Educação',
      'Outros',
    ]);
    expect(shares.last.amount, 30);
    expect(shares.last.color, AppColors.realce);
  });

  test('categoria grande continua visível, mesmo no fim da lista', () {
    final shares = budgetShares({
      'FOOD': 1,
      'HOUSING': 1,
      'TRANSPORT': 1,
      'HEALTH': 1,
      'EDUCATION': 1,
      'LEISURE': 1,
      'INVESTMENTS': 900,
    });

    expect(labels(shares), contains('Investimentos'));
  });

  test('a categoria Outros soma com as agrupadas e fica sempre no fim', () {
    final shares = budgetShares({
      'OTHERS': 5,
      'FOOD': 70,
      'HOUSING': 60,
      'TRANSPORT': 50,
      'HEALTH': 40,
      'EDUCATION': 30,
      'LEISURE': 20,
    });

    expect(shares, hasLength(6));
    expect(shares.last.label, 'Outros');
    expect(shares.last.amount, 25);
  });

  test('nunca passa das cores disponíveis, com as onze categorias', () {
    final shares = budgetShares({
      for (final category in [
        'FOOD',
        'HOUSING',
        'TRANSPORT',
        'HEALTH',
        'EDUCATION',
        'LEISURE',
        'CLOTHING',
        'SERVICES',
        'TAXES',
        'INVESTMENTS',
        'OTHERS',
      ])
        category: 10,
    });

    expect(shares, hasLength(6));
    expect(shares.map((share) => share.amount).reduce((a, b) => a + b), 110);
  });

  test('o que falta distribuir vem por último, sem cor de categoria', () {
    final shares = budgetShares({'FOOD': 100}, unallocated: 300);

    expect(labels(shares), ['Alimentação', 'A distribuir']);
    expect(shares.last.color, AppColors.grafite);
  });

  group('percentuais', () {
    List<BudgetShare> sharesOf(List<double> amounts) => [
      for (final amount in amounts) BudgetShare('x', amount, AppColors.realce),
    ];

    test('somam 100 quando o arredondamento comum daria 101', () {
      // 37, 30, 19 e 15 somariam 101.
      final percents = budgetPercents(sharesOf([1000, 800, 500, 400]));

      expect(percents, [37, 30, 18, 15]);
    });

    test('somam 100 quando o arredondamento comum daria 99', () {
      // 33, 33 e 33 somariam 99.
      final percents = budgetPercents(sharesOf([1, 1, 1]));

      expect(percents.reduce((a, b) => a + b), 100);
    });

    test('parte única é 100', () {
      expect(budgetPercents(sharesOf([250.5])), [100]);
    });

    test('parte minúscula pode ficar em zero, sem negativo', () {
      final percents = budgetPercents(sharesOf([0.01, 9999.99]));

      expect(percents, [0, 100]);
    });
  });

  test('saldo negativo não vira fatia', () {
    final shares = budgetShares({'FOOD': 100}, unallocated: -50);

    expect(labels(shares), ['Alimentação']);
  });
}
