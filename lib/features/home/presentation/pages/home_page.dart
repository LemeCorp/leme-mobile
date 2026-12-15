import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../../../main.dart';
import '../../../../routes/app_routes.dart';
import '../../../assistant/domain/services/assistant_entry_preference.dart';
import '../../../assistant/presentation/widgets/assistant_add_sheet.dart';
import '../../../assistant/presentation/widgets/assistant_widgets.dart';
import '../../../cards/presentation/pages/cards_page.dart';
import '../../../expenses/presentation/widgets/expense_form_sheet.dart';
import '../../../fixed_expenses/presentation/pages/fixed_expenses_page.dart';
import '../../../open_finance/presentation/controllers/open_finance_auto_sync.dart';
import '../../../plans/domain/entities/plan_gate.dart';
import '../../../push_notifications/domain/entities/push_notice.dart';
import '../../../push_notifications/presentation/controllers/push_notifications_controller.dart';
import '../../../plans/presentation/controllers/plan_access_controller.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../reports/presentation/pages/reports_page.dart';
import '../../../telemetry/domain/constants/telemetry_events.dart';
import '../../../telemetry/presentation/telemetry.dart';
import '../../domain/controllers/notification_badge_controller.dart';
import '../../domain/entities/expense.dart';
import '../controllers/home_controller.dart';
import '../widgets/budget_hero_card.dart';
import '../widgets/expense_tile.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/home_bottom_nav.dart';
import '../widgets/home_header.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RouteAware {
  final _controller = GetIt.instance<HomeController>();
  final _planAccess = GetIt.instance<PlanAccessController>();
  final _openFinanceSync = GetIt.instance<OpenFinanceAutoSync>();
  final _push = GetIt.instance<PushNotificationsController>();
  final _entryPreference = GetIt.instance<AssistantEntryPreference>();
  StreamSubscription<PushNotice>? _pushNotices;
  int _selectedIndex = 0;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  String? _selectedCategory;
  String? _selectedPaymentMethod;
  ExpenseKind? _selectedKind;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    _pushNotices = _push.notices.listen(_onPush);
    Telemetry.homeTab(TelemetryHomeTabs.inicio);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _planAccess.load();
      _reload();
      _syncOpenFinance();
      _push.start();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context) as PageRoute);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _controller.removeListener(_onStateChanged);
    _pushNotices?.cancel();
    super.dispose();
  }

  // Na volta de qualquer tela (inclusive do fluxo de assinatura) o plano pode ter mudado
  @override
  void didPopNext() {
    _planAccess.load();
    _reload();
    _syncOpenFinance();
  }

  /// Traz os gastos do mês das contas do Open Finance com a sincronização
  /// ligada; se algum entrar, recarrega a lista.
  Future<void> _syncOpenFinance() async {
    final imported = await _openFinanceSync.run();
    if (imported == 0 || !mounted) return;
    await _reload();
    if (!mounted) return;
    showLemeSnackBar(
      context,
      imported == 1
          ? '1 gasto do Open Finance entrou no mês'
          : '$imported gastos do Open Finance entraram no mês',
    );
  }

  /// Com o app aberto, o push de gastos novos do Open Finance (que a API já
  /// cadastrou) recarrega a lista e o contador de notificações.
  Future<void> _onPush(PushNotice notice) async {
    if (!notice.isOpenFinanceExpenses || !mounted) return;
    GetIt.instance<NotificationBadgeController>().loadUnreadCount();
    await _reload();
    if (!mounted) return;
    showLemeSnackBar(
      context,
      notice.count == 1
          ? '1 gasto do Open Finance entrou no mês'
          : '${notice.count} gastos do Open Finance entraram no mês',
    );
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _reload() =>
      _controller.loadData(month: _selectedMonth, year: _selectedYear);

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonth == now.month && _selectedYear == now.year;
  }

  bool get _hasFilters =>
      !_isCurrentMonth ||
      _selectedCategory != null ||
      _selectedPaymentMethod != null ||
      _selectedKind != null;

  Future<void> _openFilterSheet() async {
    final result = await showLemeSheet<FilterResult>(
      context,
      builder: (_) => FilterBottomSheet(
        selectedMonth: _selectedMonth,
        selectedYear: _selectedYear,
        selectedCategory: _selectedCategory,
        selectedPaymentMethod: _selectedPaymentMethod,
        selectedKind: _selectedKind,
      ),
    );
    if (result == null) return;
    setState(() {
      _selectedMonth = result.month;
      _selectedYear = result.year;
      _selectedCategory = result.category;
      _selectedPaymentMethod = result.paymentMethod;
      _selectedKind = result.kind;
    });
    _reload();
  }

  /// "+": abre a sheet de lançamento já na última escolha (Manual por padrão).
  /// A chave Manual | Timão no cabeçalho troca de tela sem fechar a sheet. Se o
  /// plano deixou de incluir o Timão, abre no Manual e o lado do Timão mostra
  /// um cadeado (tocar nele abre o convite do plano).
  Future<void> _onAddExpense() async {
    var mode = await _entryPreference.read() ?? AssistantEntryMode.manual;
    if (!mounted) return;
    if (!_planAccess.isLoaded) await _planAccess.load();
    if (!mounted) return;
    final locked = !_planAccess.canUse(PlanGate.aiAssistant);
    if (locked) mode = AssistantEntryMode.manual;

    if (!await _ensureModeAccess(mode)) return;
    if (!mounted) return;
    final saved = await showAssistantAddSheet(
      context,
      initialMode: mode,
      assistantLocked: locked,
      ensureAccess: _ensureModeAccess,
      onModeChanged: _entryPreference.save,
      onExpenseCreated: _reload,
    );
    if (saved == true) _reload();
  }

  /// Confere a trava da tela escolhida: lançamento manual (`manualExpenses`) ou
  /// Timão Agente (`aiAssistant`). Sem o recurso no plano, mostra o convite.
  Future<bool> _ensureModeAccess(AssistantEntryMode mode) {
    if (!mounted) return Future.value(false);
    return ensurePlanAccess(
      context,
      mode == AssistantEntryMode.assistant
          ? PlanGate.aiAssistant
          : PlanGate.manualExpenses,
    );
  }

  Future<void> _onEditExpense(Expense expense) async {
    final saved = await showLemeSheet<bool>(
      context,
      builder: (_) => ExpenseFormSheet(expense: expense),
    );
    if (saved == true) _reload();
  }

  Future<void> _onDeleteExpense(Expense expense) async {
    final installments = expense.installments ?? 1;
    final message = installments > 1
        ? '"${expense.description}" é parcelada em ${installments}x. '
              'Todas as parcelas serão excluídas.'
        : '"${expense.description}" será removida dos seus gastos.';

    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Excluir despesa?',
      message: message,
      confirmLabel: 'Excluir',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.deleteExpense(expense.id);

    showLemeSnackBarOn(
      messenger,
      success ? 'Despesa excluída' : 'Erro ao excluir despesa',
      error: !success,
    );

    if (success) _reload();
  }

  void _openSettings() => Navigator.pushNamed(context, AppRoutes.settings);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No iOS o conteúdo rola por trás da navegação de vidro.
      extendBody: LiquidGlass.enabled,
      body: SafeArea(
        bottom: false,
        child: Builder(
          builder: (bodyContext) =>
              _buildBody(MediaQuery.paddingOf(bodyContext).bottom),
        ),
      ),
      bottomNavigationBar: HomeBottomNav(
        selectedIndex: _selectedIndex,
        onItemTapped: _selectTab,
        onAddTapped: _onAddExpense,
      ),
    );
  }

  /// Abas da navegação (o 2 é o botão de adicionar, que não é aba).
  static const _tabNames = {
    0: TelemetryHomeTabs.inicio,
    1: TelemetryHomeTabs.cartoes,
    3: TelemetryHomeTabs.fixas,
    4: TelemetryHomeTabs.relatorios,
  };

  void _selectTab(int index) {
    final changed = index != _selectedIndex;
    setState(() => _selectedIndex = index);
    final name = _tabNames[index];
    if (changed && name != null) Telemetry.homeTab(name);
  }

  /// [bottomInset] é a altura da navegação flutuante (zero fora do iOS).
  Widget _buildBody(double bottomInset) {
    switch (_selectedIndex) {
      case 1:
        return const CardsPage();
      case 3:
        return FixedExpensesPage(
          monthlyIncome:
              _controller.salaryCycle?.monthlyIncome ??
              _controller.summary?.monthlyIncome,
          onChanged: _reload,
        );
      case 4:
        return const ReportsPage();
      default:
        return _buildHomeContent(bottomInset);
    }
  }

  Widget _buildHeader() {
    return HomeHeader(
      greeting: _getGreeting(),
      userName: _controller.userName ?? '',
      userAvatar: _controller.userAvatar,
      onOpenSettings: _openSettings,
    );
  }

  Widget _buildHomeContent(double bottomInset) {
    final hasData =
        _controller.summary != null || _controller.salaryCycle != null;

    if (_controller.status == HomeStatus.loading && !hasData) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: _buildHeader(),
          ),
          const Expanded(child: ShimmerLoading(child: SkeletonScreen())),
        ],
      );
    }

    if (_controller.status == HomeStatus.error && !hasData) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _buildHeader(),
          ),
          Expanded(
            child: Center(
              child: LemeErrorState(
                message: _controller.errorMessage ?? 'Erro ao carregar dados',
                onRetry: _reload,
              ),
            ),
          ),
        ],
      );
    }

    final expenses = _filteredExpenses;

    return LemeRefreshIndicator(
      onRefresh: _reload,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + bottomInset),
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              if (_controller.salaryCycle != null)
                BudgetHeroCard(cycle: _controller.salaryCycle!)
              else if (_controller.summary != null)
                MonthSummaryHeroCard(
                  summary: _controller.summary!,
                  monthLabel: monthName(_selectedMonth),
                ),
              const SizedBox(height: 24),
              LemeSectionHeader(
                title: _isCurrentMonth
                    ? 'Gastos do mês'
                    : 'Gastos de ${monthName(_selectedMonth)}'
                          '${_selectedYear == DateTime.now().year ? '' : ' de $_selectedYear'}',
                trailing: LemeOutlineIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: _hasFilters ? 'Filtros (ativos)' : 'Filtrar gastos',
                  showBadge: _hasFilters,
                  onPressed: _openFilterSheet,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                expenses.length == 1
                    ? '1 lançamento · ${formatMoney(_sum(expenses))}'
                    : '${expenses.length} lançamentos · ${formatMoney(_sum(expenses))}',
                style: AppTextStyles.caption,
              ),
              if (_synced(expenses) case final synced when synced.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    synced.length == 1
                        ? '1 sincronizado do Open Finance · '
                              '${formatMoney(_sum(synced))}'
                        : '${synced.length} sincronizados do Open Finance · '
                              '${formatMoney(_sum(synced))}',
                    style: AppTextStyles.caption,
                  ),
                ),
              const SizedBox(height: 12),
              if (expenses.isEmpty)
                LemeCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: LemeEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Nenhum gasto por aqui',
                    message: _hasFilters
                        ? 'Nada encontrado com esses filtros.'
                        : 'Toque em + para registrar sua primeira despesa do mês.',
                  ),
                )
              else
                LemeGroup(
                  children: [
                    for (final expense in expenses) _buildExpenseTile(expense),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseTile(Expense expense) {
    final isFixed = expense.isFixed;
    final isEditable = !isFixed && !expense.isLoanInstallment;
    // O formulário só aceita valor positivo; um crédito da fatura só sai.
    final isCredit = expense.value < 0;
    return ExpenseTile(
      key: ValueKey(expense.id),
      expense: expense,
      isFixed: isFixed,
      onEdit: isEditable && !isCredit ? () => _onEditExpense(expense) : null,
      onDelete: isEditable ? () => _onDeleteExpense(expense) : null,
    );
  }

  double _sum(List<Expense> expenses) =>
      expenses.fold<double>(0, (total, e) => total + e.value);

  List<Expense> _synced(List<Expense> expenses) =>
      expenses.where((e) => e.isFromOpenFinance).toList();

  List<Expense> get _filteredExpenses {
    var expenses = _controller.expenses;
    if (_selectedKind != null) {
      expenses = expenses.where((e) => e.kind == _selectedKind).toList();
    }
    if (_selectedCategory != null) {
      expenses = expenses
          .where((e) => e.category == _selectedCategory)
          .toList();
    }
    if (_selectedPaymentMethod != null) {
      expenses = expenses
          .where((e) => e.paymentMethod == _selectedPaymentMethod)
          .toList();
    }
    return expenses;
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bom dia';
    if (hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }
}
