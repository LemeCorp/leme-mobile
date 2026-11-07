import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../../expenses/presentation/widgets/expense_form_sheet.dart';
import '../../../plans/domain/entities/plan_gate.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../domain/entities/fixed_expense.dart';
import '../controllers/fixed_expenses_controller.dart';

/// Aba "Fixas": total mensal comprometido e vencimentos do ciclo.
class FixedExpensesPage extends StatefulWidget {
  /// Renda mensal, para mostrar quanto as fixas comprometem.
  final double? monthlyIncome;

  /// Chamado depois de cadastrar, editar ou excluir uma fixa (a Home recarrega
  /// o resumo).
  final VoidCallback? onChanged;

  const FixedExpensesPage({super.key, this.monthlyIncome, this.onChanged});

  @override
  State<FixedExpensesPage> createState() => _FixedExpensesPageState();
}

class _FixedExpensesPageState extends State<FixedExpensesPage> {
  final _controller = GetIt.instance<FixedExpensesController>();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    if (_controller.fixedExpenses.isEmpty) {
      _controller.loadFixedExpenses();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _onAdd() async {
    if (!await ensurePlanAccess(context, PlanGate.manualExpenses)) return;
    if (!mounted) return;
    final saved = await showLemeSheet<bool>(
      context,
      builder: (_) => const ExpenseFormSheet(initialFixed: true),
    );
    if (saved == true) widget.onChanged?.call();
  }

  Future<void> _onEdit(FixedExpense expense) async {
    final saved = await showLemeSheet<bool>(
      context,
      builder: (_) => ExpenseFormSheet(fixedExpense: expense),
    );
    if (saved == true) widget.onChanged?.call();
  }

  Future<void> _onDelete(FixedExpense expense) async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Excluir despesa fixa?',
      message: '"${expense.description}" deixará de ser descontada do seu '
          'orçamento nos próximos meses.',
      confirmLabel: 'Excluir',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.deleteFixedExpense(expense.id);

    showLemeSnackBarOn(
      messenger,
      success ? 'Despesa fixa excluída' : 'Erro ao excluir despesa fixa',
      error: !success,
    );

    if (success) widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: LemePageHeader(
                title: 'Despesas fixas',
                actions: [
                  LemeOutlineIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Adicionar despesa fixa',
                    onPressed: _onAdd,
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final items = _controller.fixedExpenses;

    if (_controller.status == FixedExpensesStatus.loading && items.isEmpty) {
      return const ShimmerLoading(
        child: SkeletonCardList(headerHeight: 134, itemHeight: 320, count: 1),
      );
    }

    if (_controller.status == FixedExpensesStatus.error && items.isEmpty) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro ao carregar despesas fixas',
          onRetry: _controller.loadFixedExpenses,
        ),
      );
    }

    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Nenhuma conta fixa ainda',
            message:
                'Aluguel, internet, academia… Cadastre o que se repete todo mês e o Leme já desconta do seu orçamento.',
            actionLabel: 'Adicionar despesa fixa',
            onAction: _onAdd,
          ),
        ),
      );
    }

    final active = items.where((e) => e.active).toList();
    final total = active.fold<double>(0, (sum, e) => sum + e.value);
    final today = DateTime.now();
    final ordered = [...items]..sort((a, b) => _order(a, today).compareTo(_order(b, today)));

    return LemeRefreshIndicator(
      onRefresh: _controller.loadFixedExpenses,
      child: ListView(
        // Inclui a navegação flutuante de vidro (iOS).
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          _TotalCard(
            total: total,
            count: active.length,
            monthlyIncome: widget.monthlyIncome,
          ),
          const SizedBox(height: 24),
          const LemeSectionHeader(title: 'Vencimentos do ciclo'),
          const SizedBox(height: 10),
          LemeGroup(
            children: [
              for (final expense in ordered)
                _FixedExpenseTile(
                  expense: expense,
                  today: today,
                  onEdit: () => _onEdit(expense),
                  onDelete: () => _onDelete(expense),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Próximos vencimentos primeiro; os que já passaram no fim; inativas por último.
  static int _order(FixedExpense e, DateTime today) {
    if (!e.active) return 1000 + e.dueDay;
    final day = _effectiveDay(e.dueDay, today);
    return day >= today.day ? day : 100 + day;
  }
}

/// Dia de vencimento ajustado ao último dia do mês (ex.: 31 em fevereiro).
int _effectiveDay(int dueDay, DateTime today) {
  final lastDay = DateTime(today.year, today.month + 1, 0).day;
  return dueDay.clamp(1, lastDay);
}

class _TotalCard extends StatelessWidget {
  final double total;
  final int count;
  final double? monthlyIncome;

  const _TotalCard({
    required this.total,
    required this.count,
    required this.monthlyIncome,
  });

  @override
  Widget build(BuildContext context) {
    final income = monthlyIncome ?? 0;
    final share = income > 0 ? total / income : null;

    return LemeCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total por mês',
                        style: TextStyle(color: AppColors.textoSuave, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(formatMoney(total), style: AppTextStyles.amount),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  count == 1 ? '1 conta' : '$count contas',
                  style: const TextStyle(color: AppColors.cinza, fontSize: 13),
                ),
              ),
            ],
          ),
          if (share != null) ...[
            const SizedBox(height: 14),
            LemeProgressBar(value: share),
            const SizedBox(height: 14),
            Text(
              'Comprometem ${formatPercent(share * 100)} da sua renda de ${formatMoney(income)}',
              style: const TextStyle(color: AppColors.cinza, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// Toque abre as ações; deslizar para a direita edita e para a esquerda exclui.
class _FixedExpenseTile extends StatelessWidget {
  final FixedExpense expense;
  final DateTime today;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _FixedExpenseTile({
    required this.expense,
    required this.today,
    required this.onEdit,
    required this.onDelete,
  });

  void _showActions(BuildContext context) {
    final dayLabel = expense.dueDay.toString().padLeft(2, '0');
    showLemeActions(
      context,
      title: expense.description,
      subtitle: '${formatMoney(expense.value)} · todo dia $dayLabel',
      actions: [
        LemeSheetAction(
          icon: Icons.edit_outlined,
          label: 'Editar despesa fixa',
          onTap: onEdit,
        ),
        LemeSheetAction(
          icon: Icons.delete_outline_rounded,
          label: 'Excluir despesa fixa',
          destructive: true,
          onTap: onDelete,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = categoryOption(expense.category);
    final payment = paymentOption(expense.paymentMethod);
    final day = _effectiveDay(expense.dueDay, today);
    final daysLeft = day - today.day;
    final passed = expense.active && daysLeft < 0;
    final soon = expense.active && daysLeft >= 0 && daysLeft <= 3;
    final dayLabel = expense.dueDay.toString().padLeft(2, '0');

    final String subtitle;
    if (!expense.active) {
      subtitle = 'Inativa · ${category.label}';
    } else if (passed) {
      subtitle = 'Venceu dia $dayLabel · ${category.label}';
    } else if (daysLeft == 0) {
      subtitle = 'Vence hoje';
    } else if (soon) {
      subtitle = daysLeft == 1 ? 'Vence amanhã' : 'Vence em $daysLeft dias';
    } else {
      subtitle = '${category.label} · ${payment.label}';
    }

    final muted = passed || !expense.active;

    final row = Semantics(
      label: '${expense.description}, ${formatMoney(expense.value)}, '
          'vencimento dia $dayLabel. $subtitle',
      hint: 'Toque para editar ou excluir',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            if (passed)
              LemeIconBox(
                icon: Icons.check_rounded,
                size: 44,
                color: AppColors.success,
                background: AppColors.success.withValues(alpha: 0.12),
              )
            else
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: LiquidGlass.adapt(AppColors.elevado),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'DIA',
                      style: TextStyle(
                        color: AppColors.cinza,
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dayLabel,
                      style: TextStyle(
                        color: soon ? AppColors.lataoClaro : AppColors.marfim,
                        fontSize: 17,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.rowTitle.copyWith(
                      color: muted ? AppColors.textoSuave : AppColors.marfim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: soon ? AppColors.lataoClaro : AppColors.cinza,
                      fontWeight: soon ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              formatMoney(expense.value),
              style: AppTextStyles.rowValue.copyWith(
                color: muted ? AppColors.cinza : AppColors.marfim,
              ),
            ),
          ],
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('fixed_expense_${expense.id}'),
      direction: DismissDirection.horizontal,
      background: const LemeSwipeBackground(
        color: AppColors.elevado,
        icon: Icons.edit_outlined,
        iconColor: AppColors.lataoClaro,
        label: 'Editar',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: LemeSwipeBackground(
        color: AppColors.error.withValues(alpha: 0.18),
        icon: Icons.delete_outline_rounded,
        iconColor: AppColors.error,
        label: 'Excluir',
        alignment: Alignment.centerRight,
      ),
      // A ação roda e a linha volta ao lugar; quem remove da lista é o controller.
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit();
        } else {
          onDelete();
        }
        return false;
      },
      child: InkWell(onTap: () => _showActions(context), child: row),
    );
  }
}
