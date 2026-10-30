import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../controllers/reports_controller.dart';
import '../widgets/ai_chat_sheet.dart';
import '../widgets/categories_card.dart';
import '../widgets/fixed_vs_variable_card.dart';
import '../widgets/monthly_trend_card.dart';
import '../widgets/payment_methods_card.dart';
import '../widgets/salary_cycle_history_card.dart';
import '../widgets/top_expenses_card.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _controller = GetIt.instance<ReportsController>();
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    _controller.loadData(year: _selectedYear);
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _changeYear(int delta) {
    setState(() => _selectedYear += delta);
    _controller.loadData(year: _selectedYear);
  }

  void _onOpenAi() {
    showLemeSheet<void>(context, builder: (_) => const AiChatSheet());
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
                title: 'Relatórios',
                actions: [
                  _buildYearSwitcher(),
                  LemeOutlineIconButton(
                    icon: Icons.auto_awesome_outlined,
                    tooltip: 'Timão, assistente financeiro',
                    onPressed: _onOpenAi,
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

  Widget _buildYearSwitcher() {
    final canGoForward = _selectedYear < DateTime.now().year;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Ano anterior',
          onPressed: () => _changeYear(-1),
          style: IconButton.styleFrom(minimumSize: const Size(40, 44)),
          icon: const Icon(Icons.chevron_left_rounded, color: AppColors.cinza),
        ),
        Semantics(
          label: 'Ano $_selectedYear',
          excludeSemantics: true,
          child: Text(
            '$_selectedYear',
            style: const TextStyle(
              color: AppColors.marfim,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Próximo ano',
          onPressed: canGoForward ? () => _changeYear(1) : null,
          style: IconButton.styleFrom(minimumSize: const Size(40, 44)),
          icon: Icon(
            Icons.chevron_right_rounded,
            color: canGoForward ? AppColors.cinza : AppColors.nevoa,
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_controller.status == ReportsStatus.loading) {
      return const ShimmerLoading(
        child: SkeletonCardList(headerHeight: 270, itemHeight: 130, count: 2),
      );
    }

    if (_controller.status == ReportsStatus.error) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro ao carregar relatórios',
          onRetry: () => _controller.loadData(year: _selectedYear),
        ),
      );
    }

    final monthLabel = monthName(DateTime.now().month);
    final trend = _controller.monthlyTrend ?? const [];
    final fixedVsVariable = _controller.fixedVsVariable;
    final hasFixedVsVariable = fixedVsVariable != null &&
        (fixedVsVariable.fixedTotal > 0 || fixedVsVariable.variableTotal > 0);
    final categories = _controller.categories ?? const [];
    final payments = _controller.paymentMethods ?? const [];
    final topExpenses = _controller.topExpenses ?? const [];
    final cycles = _controller.salaryCycleHistory ?? const [];

    final sections = <Widget>[
      if (trend.isNotEmpty)
        MonthlyTrendCard(
          data: trend,
          year: _selectedYear,
          highestMonth: _controller.highestMonth,
        ),
      if (hasFixedVsVariable)
        FixedVsVariableCard(data: fixedVsVariable, caption: monthLabel),
      if (categories.isNotEmpty) CategoriesCard(data: categories, caption: monthLabel),
      if (payments.isNotEmpty) PaymentMethodsCard(data: payments, caption: monthLabel),
      if (topExpenses.isNotEmpty) TopExpensesCard(data: topExpenses, caption: monthLabel),
      if (cycles.isNotEmpty) SalaryCycleHistoryCard(cycles: cycles),
    ];

    if (sections.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.pie_chart_outline_rounded,
            title: 'Ainda sem dados em $_selectedYear',
            message: 'Registre suas despesas e os relatórios aparecem aqui.',
          ),
        ),
      );
    }

    return LemeRefreshIndicator(
      onRefresh: () => _controller.loadData(year: _selectedYear),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (_, index) => sections[index],
      ),
    );
  }
}
