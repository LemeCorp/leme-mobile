import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/budget_overview.dart';
import '../../domain/entities/budget_plan.dart';
import '../controllers/budget_controller.dart';
import '../widgets/budget_breakdown_card.dart';
import '../widgets/budget_category_card.dart';
import '../widgets/budget_division_card.dart';
import '../widgets/budget_free_value_card.dart';
import '../widgets/budget_plan_summary_card.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  final _controller = injector<BudgetController>();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _openFinanceConfig() async {
    await Navigator.pushNamed(context, AppRoutes.financeConfig);
    await _controller.load();
  }

  Future<void> _openEditor(BudgetOverview overview) async {
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.budgetEditor,
      arguments: overview,
    );
    if (saved is! BudgetOverview || !mounted) return;
    _controller.applySaved(saved);
    showLemeSnackBar(context, 'Planejamento salvo');
  }

  Future<void> _refresh() async {
    await _controller.load();
    if (!mounted || _controller.status != BudgetPageStatus.error) return;
    showLemeSnackBar(context, _controller.errorMessage!, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Planejamento financeiro')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final overview = _controller.overview;
    if (overview != null) return _buildOverview(overview);

    return switch (_controller.status) {
      BudgetPageStatus.incomeRequired => _buildIncomeRequired(),
      BudgetPageStatus.error => Center(
        child: SingleChildScrollView(
          child: LemeErrorState(
            message: _controller.errorMessage!,
            onRetry: _controller.load,
          ),
        ),
      ),
      _ => const ShimmerLoading(child: SkeletonCardList(headerHeight: 180)),
    };
  }

  Widget _buildIncomeRequired() {
    return Center(
      child: SingleChildScrollView(
        child: LemeEmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Informe seu salário',
          message:
              'O planejamento parte do seu salário e da sua meta de economia. '
              'Preencha em Renda e metas para começar.',
          actionLabel: 'Ir para Renda e metas',
          actionIcon: Icons.arrow_forward_rounded,
          onAction: _openFinanceConfig,
        ),
      ),
    );
  }

  Widget _buildOverview(BudgetOverview overview) {
    final plan = overview.budget;
    return LemeRefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: plan == null
            ? _buildFirstStep(overview)
            : _buildPlan(overview, plan),
      ),
    );
  }

  List<Widget> _buildFirstStep(BudgetOverview overview) {
    return [
      BudgetFreeValueCard(
        overview: overview,
        onDistribute: () => _openEditor(overview),
        onAdjustGoals: _openFinanceConfig,
      ),
      const SizedBox(height: 24),
      const LemeSectionHeader(title: 'De onde vem esse valor'),
      const SizedBox(height: 10),
      BudgetBreakdownCard(overview: overview),
    ];
  }

  List<Widget> _buildPlan(BudgetOverview overview, BudgetPlan plan) {
    final shares = budgetShares(plan.plannedByCategory);
    return [
      BudgetPlanSummaryCard(cycle: overview.cycle, plan: plan),
      // Com uma categoria só não há divisão para mostrar.
      if (shares.length > 1) ...[
        const SizedBox(height: 12),
        BudgetDivisionCard(title: 'Divisão do planejamento', shares: shares),
      ],
      const SizedBox(height: 24),
      LemeSectionHeader(
        title: 'Por categoria',
        actionLabel: overview.canDistribute ? 'Editar' : null,
        onAction: () => _openEditor(overview),
      ),
      const SizedBox(height: 10),
      for (final item in plan.items) ...[
        BudgetCategoryCard(item: item),
        const SizedBox(height: 10),
      ],
      if (!overview.canDistribute) ...[
        const SizedBox(height: 6),
        const Text(
          'Não sobra valor livre neste ciclo para redistribuir.',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption,
        ),
      ],
    ];
  }
}
