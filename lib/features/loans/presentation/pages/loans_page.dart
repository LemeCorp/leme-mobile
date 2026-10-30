import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../domain/entities/loan.dart';
import '../controllers/loans_controller.dart';
import '../widgets/loan_form_sheet.dart';

class LoansPage extends StatefulWidget {
  const LoansPage({super.key});

  @override
  State<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends State<LoansPage> {
  final _controller = GetIt.instance<LoansController>();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    _controller.loadLoans();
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

  void _openForm([Loan? loan]) {
    showLemeSheet<bool>(context, builder: (_) => LoanFormSheet(loan: loan));
  }

  Future<void> _onToggleActive(Loan loan) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await _controller.updateLoan(id: loan.id, active: !loan.active);
    showLemeSnackBarOn(
      messenger,
      error ?? (loan.active ? 'Empréstimo finalizado' : 'Empréstimo reativado'),
      error: error != null,
    );
  }

  Future<void> _onDelete(Loan loan) async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Excluir empréstimo?',
      message: '"${loan.description}" e as parcelas futuras deixam de aparecer nos seus gastos.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.deleteLoan(loan.id);
    showLemeSnackBarOn(
      messenger,
      success ? 'Empréstimo excluído' : 'Erro ao excluir empréstimo',
      error: !success,
    );
  }

  void _showActions(Loan loan) {
    showLemeActions(
      context,
      title: loan.description,
      subtitle: '${loan.totalInstallments}x de ${formatMoney(loan.installmentValue)}',
      actions: [
        LemeSheetAction(
          icon: Icons.edit_outlined,
          label: 'Editar empréstimo',
          onTap: () => _openForm(loan),
        ),
        LemeSheetAction(
          icon: loan.active ? Icons.check_circle_outline_rounded : Icons.replay_rounded,
          label: loan.active ? 'Marcar como finalizado' : 'Reativar empréstimo',
          onTap: () => _onToggleActive(loan),
        ),
        LemeSheetAction(
          icon: Icons.delete_outline_rounded,
          label: 'Excluir empréstimo',
          destructive: true,
          onTap: () => _onDelete(loan),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasLoans = _controller.loans.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Empréstimos'),
        actions: [
          if (hasLoans)
            IconButton(
              tooltip: 'Adicionar empréstimo',
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final loans = _controller.loans;

    if (_controller.status == LoansStatus.loading && loans.isEmpty) {
      return const ShimmerLoading(child: SkeletonCardList(headerHeight: 120));
    }

    if (_controller.status == LoansStatus.error && loans.isEmpty) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro ao carregar empréstimos',
          onRetry: _controller.loadLoans,
        ),
      );
    }

    if (loans.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.account_balance_outlined,
            title: 'Nenhum empréstimo por aqui',
            message:
                'Registre o que você emprestou ou pegou emprestado para acompanhar parcelas, juros e quanto falta pagar.',
            actionLabel: 'Adicionar empréstimo',
            onAction: () => _openForm(),
          ),
        ),
      );
    }

    final active = _controller.activeLoans;
    final inactive = _controller.inactiveLoans;

    return LemeRefreshIndicator(
      onRefresh: _controller.loadLoans,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (active.isNotEmpty) ...[
            _SummaryCard(totalPending: _controller.totalPending, count: active.length),
            const SizedBox(height: 24),
            const LemeSectionHeader(title: 'Em andamento'),
            const SizedBox(height: 10),
            for (final loan in active) ...[
              _LoanCard(loan: loan, onOptions: () => _showActions(loan)),
              const SizedBox(height: 10),
            ],
          ],
          if (inactive.isNotEmpty) ...[
            const SizedBox(height: 14),
            const LemeSectionHeader(title: 'Finalizados'),
            const SizedBox(height: 10),
            for (final loan in inactive) ...[
              _LoanCard(loan: loan, onOptions: () => _showActions(loan)),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double totalPending;
  final int count;

  const _SummaryCard({required this.totalPending, required this.count});

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      radius: 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Falta pagar',
                    style: TextStyle(color: AppColors.textoSuave, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(formatMoney(totalPending), style: AppTextStyles.amount),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              count == 1 ? '1 em andamento' : '$count em andamento',
              style: const TextStyle(color: AppColors.cinza, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  final Loan loan;
  final VoidCallback onOptions;

  const _LoanCard({required this.loan, required this.onOptions});

  @override
  Widget build(BuildContext context) {
    final rate = loan.monthlyInterestRate;
    final terms = [
      '${loan.totalInstallments}x de ${formatMoney(loan.installmentValue)}',
      if (rate > 0) '${formatPercent(rate, decimals: 1)} a.m.' else 'sem juros',
    ].join(' · ');

    return LemeCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 6, 16),
      onTap: onOptions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LemeIconBox(
                icon: loan.active
                    ? Icons.account_balance_outlined
                    : Icons.check_rounded,
                color: loan.active ? AppColors.lataoClaro : AppColors.success,
                background: loan.active
                    ? AppColors.elevado
                    : AppColors.success.withValues(alpha: 0.12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.rowTitle.copyWith(
                        color: loan.active ? AppColors.marfim : AppColors.textoSuave,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      terms,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Opções do empréstimo',
                onPressed: onOptions,
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.cinza, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  label: '${loan.paidInstallments} de ${loan.totalInstallments} parcelas pagas',
                  excludeSemantics: true,
                  child: LemeProgressBar(
                    value: loan.progress,
                    height: 6,
                    color: loan.active ? AppColors.lataoClaro : AppColors.success,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${loan.paidInstallments} de ${loan.totalInstallments} parcelas pagas',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: LemeStat(
                        label: 'Pago',
                        value: formatMoney(loan.paidAmount),
                        valueSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LemeStat(
                        label: 'Total',
                        value: formatMoney(loan.totalWithInterest),
                        valueSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LemeStat(
                        label: 'Falta',
                        value: formatMoney(loan.remainingAmount.clamp(0, double.infinity)),
                        valueSize: 14,
                        valueColor: loan.active ? AppColors.marfim : AppColors.cinza,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
