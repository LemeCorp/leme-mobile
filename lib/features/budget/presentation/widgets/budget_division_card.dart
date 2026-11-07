import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Parte da divisão, com a cor da fatia e da legenda.
class BudgetShare extends Equatable {
  final String label;
  final double amount;
  final Color color;

  const BudgetShare(this.label, this.amount, this.color);

  @override
  List<Object?> get props => [label, amount, color];
}

/// Partes de uma pizza que ainda se lê de relance. Acima disso, as menores
/// categorias vão para "Outros".
const _maxParts = 6;

const _othersCategory = 'OTHERS';

int _positionOf(String category) =>
    expenseCategories.indexWhere((option) => option.value == category);

/// Monta a divisão a partir do valor de cada categoria (código da API).
///
/// As fatias seguem a ordem fixa das categorias, não o tamanho: mudar um valor
/// não troca as cores, e as cores vizinhas são sempre as da sequência validada
/// de [AppColors.series]. [unallocated], se positivo, é o que falta distribuir.
List<BudgetShare> budgetShares(
  Map<String, double> amounts, {
  double unallocated = 0,
}) {
  final filled = {
    for (final MapEntry(key: category, value: amount) in amounts.entries)
      if (amount > 0) category: amount,
  };
  var others = filled.remove(_othersCategory) ?? 0;
  var categories = filled.keys.toList();

  if (categories.length + (others > 0 ? 1 : 0) > _maxParts) {
    categories.sort((a, b) => filled[b]!.compareTo(filled[a]!));
    for (final category in categories.skip(_maxParts - 1)) {
      others += filled[category]!;
    }
    categories = categories.take(_maxParts - 1).toList();
  }
  categories.sort((a, b) => _positionOf(a).compareTo(_positionOf(b)));

  return [
    for (final (index, category) in categories.indexed)
      BudgetShare(
        categoryOption(category).label,
        filled[category]!,
        AppColors.series[index],
      ),
    if (others > 0) BudgetShare('Outros', others, AppColors.realce),
    if (unallocated > 0)
      BudgetShare('A distribuir', unallocated, AppColors.grafite),
  ];
}

/// Percentuais inteiros de cada parte, somando sempre 100: quem perdeu mais ao
/// arredondar para baixo recebe os pontos que faltam.
List<int> budgetPercents(List<BudgetShare> shares) {
  final total = shares.fold<double>(0, (sum, share) => sum + share.amount);
  final exact = [for (final share in shares) share.amount / total * 100];
  final percents = [for (final value in exact) value.floor()];

  final missing = 100 - percents.fold<int>(0, (sum, value) => sum + value);
  final byLoss = [for (var i = 0; i < exact.length; i++) i]
    ..sort((a, b) {
      return (exact[b] - percents[b]).compareTo(exact[a] - percents[a]);
    });
  for (final index in byLoss.take(missing)) {
    percents[index]++;
  }
  return percents;
}

/// Pizza com a legenda ao lado, na mesma ordem das fatias. O centro mostra o
/// total, ou o valor da fatia tocada.
class BudgetDivisionCard extends StatefulWidget {
  final String title;
  final List<BudgetShare> shares;

  const BudgetDivisionCard({
    super.key,
    required this.title,
    required this.shares,
  });

  @override
  State<BudgetDivisionCard> createState() => _BudgetDivisionCardState();
}

class _BudgetDivisionCardState extends State<BudgetDivisionCard> {
  /// Guardada pelo nome: as posições mudam enquanto os valores são preenchidos.
  String? _selectedLabel;

  void _select(int? index) {
    setState(() {
      _selectedLabel = index == null ? null : widget.shares[index].label;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shares = widget.shares;
    final percents = budgetPercents(shares);
    final total = shares.fold<double>(0, (sum, share) => sum + share.amount);
    final selectedIndex = shares.indexWhere((s) => s.label == _selectedLabel);
    final selected = selectedIndex < 0 ? null : shares[selectedIndex];

    return LemeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: AppTextStyles.cardTitle),
          const SizedBox(height: 14),
          Row(
            children: [
              ExcludeSemantics(
                child: LemePieChart(
                  selectedIndex: selected == null ? null : selectedIndex,
                  onSelected: _select,
                  center: _ChartCenter(
                    label: selected?.label ?? 'Total',
                    amount: selected?.amount ?? total,
                  ),
                  segments: [
                    for (final share in shares)
                      LemeBarSegment(share.amount, share.color),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (final (index, share) in shares.indexed)
                      _LegendRow(share: share, percent: percents[index]),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartCenter extends StatelessWidget {
  final String label;
  final double amount;

  const _ChartCenter({required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1, style: AppTextStyles.caption),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatMoney(amount),
            maxLines: 1,
            style: AppTextStyles.statValue,
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  final BudgetShare share;
  final int percent;

  const _LegendRow({required this.share, required this.percent});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: share.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                share.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textoSuave,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              percent == 0 ? '< 1%' : formatPercent(percent.toDouble()),
              style: const TextStyle(
                color: AppColors.marfim,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
