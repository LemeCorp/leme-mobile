import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_statement.dart';
import '../../domain/services/open_finance_expense_rules.dart';
import '../../domain/services/open_finance_statement_diagnostics.dart';
import '../controllers/open_finance_statement_controller.dart';

/// "Itens da fatura do mês": cada compra, crédito e tarifa da fatura que
/// fecha neste mês, de qual cartão veio (inclusive os virtuais) e o total,
/// comparado à fatura atual que o banco informa.
class OpenFinanceBillItemsSection extends StatefulWidget {
  final OpenFinanceAccount account;
  final Color accent;

  const OpenFinanceBillItemsSection({
    super.key,
    required this.account,
    required this.accent,
  });

  @override
  State<OpenFinanceBillItemsSection> createState() =>
      _OpenFinanceBillItemsSectionState();
}

class _OpenFinanceBillItemsSectionState
    extends State<OpenFinanceBillItemsSection> {
  static const _collapsedCount = 8;

  final _controller = injector<OpenFinanceStatementController>();
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _controller.load(widget.account);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final statement = _controller.statement;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            LemeSectionHeader(
              title: 'Itens da fatura do mês',
              trailing: statement == null
                  ? null
                  : Text(
                      '${formatDayMonth(statement.from)} a '
                      '${formatDayMonth(statement.to)}',
                      style: AppTextStyles.label,
                    ),
            ),
            const SizedBox(height: 10),
            ...switch (_controller.status) {
              OpenFinanceStatementStatus.loading => [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: LemeLoader(size: 28)),
                ),
              ],
              OpenFinanceStatementStatus.error => [
                LemeCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _controller.errorMessage!,
                          style: AppTextStyles.body,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _controller.load(widget.account),
                        child: const Text('Tentar de novo'),
                      ),
                    ],
                  ),
                ),
              ],
              OpenFinanceStatementStatus.success => _items(statement!),
            },
          ],
        );
      },
    );
  }

  List<Widget> _items(OpenFinanceStatement statement) {
    if (statement.items.isEmpty) {
      return [
        LemeCard(
          child: Text('Nenhum item neste período.', style: AppTextStyles.body),
        ),
        const SizedBox(height: 12),
        _Diagnostics(statement: statement),
      ];
    }
    final visible = _expanded
        ? statement.items
        : statement.items.take(_collapsedCount).toList();
    final hidden = statement.items.length - visible.length;

    return [
      LemeGroup(
        children: [
          for (final item in visible)
            _ItemRow(item: item, accent: widget.accent),
          if (hidden > 0)
            LemeListTile(
              title: 'Ver todos os ${statement.items.length} itens',
              icon: Icons.expand_more_rounded,
              showChevron: false,
              onTap: () => setState(() => _expanded = true),
            ),
        ],
      ),
      const SizedBox(height: 12),
      _Totals(
        statement: statement,
        // O total oficial da fatura; sem ele, o saldo (a fatura atual).
        currentBill: statement.billTotal ?? widget.account.balance,
      ),
      const SizedBox(height: 12),
      _Diagnostics(statement: statement),
    ];
  }
}

/// O que foi buscado no Pluggy e o que ficou de fora, com um botão para
/// copiar as transações cruas: é o que permite descobrir por que uma
/// parcela da fatura não apareceu.
class _Diagnostics extends StatelessWidget {
  final OpenFinanceStatement statement;

  const _Diagnostics({required this.statement});

  Future<void> _copyCsv(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: OpenFinanceStatementDiagnostics.billCsv(statement)),
    );
    if (!context.mounted) return;
    showLemeSnackBar(context, 'Fatura copiada em CSV');
  }

  Future<void> _copy(BuildContext context) async {
    final json = const JsonEncoder.withIndent(
      '  ',
    ).convert(OpenFinanceStatementDiagnostics.build(statement));
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    showLemeSnackBar(context, 'Transações copiadas');
  }

  @override
  Widget build(BuildContext context) {
    final leftOut = statement.leftOutInstallments.length;
    final summary = [
      '${statement.fetched.length} transações buscadas desde '
          '${formatDate(statement.fetchedFrom)}',
      '${statement.items.length} no período',
      switch (leftOut) {
        0 => 'nenhuma parcela fora dele',
        1 => '1 parcela fora dele',
        final count => '$count parcelas fora dele',
      },
    ].join(' · ');

    return LemeGroup(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(summary, style: AppTextStyles.caption),
        ),
        LemeListTile(
          icon: Icons.bug_report_outlined,
          title: 'Copiar transações para diagnóstico',
          subtitle: 'As parcelas e algumas compras, como o Pluggy mandou',
          showChevron: false,
          onTap: () => _copy(context),
        ),
        LemeListTile(
          icon: Icons.table_rows_outlined,
          title: 'Copiar fatura em CSV',
          subtitle: 'No formato do CSV do Nubank, para comparar linha a linha',
          showChevron: false,
          onTap: () => _copyCsv(context),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final OpenFinanceStatementItem item;
  final Color accent;

  const _ItemRow({required this.item, required this.accent});

  @override
  Widget build(BuildContext context) {
    final details = [
      formatDayMonth(item.transaction.date),
      if (item.cardDigits.isNotEmpty)
        item.isVirtualCard
            ? 'virtual •••• ${item.cardDigits}'
            : '•••• ${item.cardDigits}',
      switch (item.kind) {
        OpenFinanceCardItemKind.purchase => null,
        OpenFinanceCardItemKind.refund => 'estorno',
        OpenFinanceCardItemKind.payment => 'pagamento da fatura anterior',
        OpenFinanceCardItemKind.earlyPayment => 'pagamento antecipado',
        OpenFinanceCardItemKind.fee =>
          item.billValue < 0
              ? 'tarifa devolvida, não vira despesa'
              : 'tarifa, não vira despesa',
      },
    ].nonNulls.join(' · ');

    final (icon, color) = switch (item.kind) {
      OpenFinanceCardItemKind.purchase => (Icons.shopping_bag_outlined, accent),
      OpenFinanceCardItemKind.refund => (
        Icons.south_west_rounded,
        AppColors.success,
      ),
      OpenFinanceCardItemKind.payment => (
        Icons.check_circle_outline_rounded,
        AppColors.cinza,
      ),
      OpenFinanceCardItemKind.earlyPayment => (
        Icons.check_circle_outline_rounded,
        AppColors.success,
      ),
      OpenFinanceCardItemKind.fee => (
        Icons.receipt_long_outlined,
        AppColors.cinza,
      ),
    };
    // Como na fatura do banco: o que abate leva o sinal de menos; o
    // pagamento da fatura anterior aparece pelo valor dele.
    final value = item.kind == OpenFinanceCardItemKind.payment
        ? formatMoney(-item.value)
        : formatMoney(item.billValue);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          LemeIconBox(icon: icon, size: 34, iconSize: 17, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.rowTitle.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(details, style: AppTextStyles.caption),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: AppTextStyles.rowValue.copyWith(
              fontSize: 14,
              color: item.kind == OpenFinanceCardItemKind.purchase
                  ? AppColors.marfim
                  : color,
            ),
          ),
        ],
      ),
    );
  }
}

/// A fatura atual como no app do banco: compras e tarifas, menos estornos
/// e pagamentos antecipados; o que vai para os gastos do mês
/// e a diferença para o total que o banco informa, quando há.
class _Totals extends StatelessWidget {
  final OpenFinanceStatement statement;
  final double currentBill;

  const _Totals({required this.statement, required this.currentBill});

  @override
  Widget build(BuildContext context) {
    final difference = (statement.total - currentBill).abs();
    Widget row(String label, String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong ? AppTextStyles.rowTitle : AppTextStyles.label,
            ),
          ),
          Text(
            value,
            style: strong
                ? AppTextStyles.rowValue
                : AppTextStyles.rowValue.copyWith(fontSize: 14),
          ),
        ],
      ),
    );

    return LemeCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row('Compras', formatMoney(statement.purchases)),
          if (statement.fees != 0)
            row('Tarifas e encargos', formatMoney(statement.fees)),
          if (statement.refunds > 0)
            row('Estornos e créditos', formatMoney(-statement.refunds)),
          if (statement.earlyPayments > 0)
            row(
              'Pagamentos antecipados',
              formatMoney(-statement.earlyPayments),
            ),
          const Divider(height: 18),
          row(
            'Fatura atual (soma dos itens)',
            formatMoney(statement.total),
            strong: true,
          ),
          if ((statement.expensesTotal - statement.total).abs() >= 0.01) ...[
            const SizedBox(height: 6),
            Text(
              '${formatMoney(statement.expensesTotal)} vão para os gastos do '
              'mês: compras, menos estornos e pagamentos antecipados. '
              'Tarifas e encargos ficam de fora.',
              style: AppTextStyles.caption,
            ),
          ],
          if (statement.payments > 0) ...[
            const SizedBox(height: 6),
            Text(
              'Pagamento da fatura anterior no período: '
              '${formatMoney(statement.payments)}. Ele quita a fatura '
              'anterior e não entra no total.',
              style: AppTextStyles.caption,
            ),
          ],
          if (difference >= 0.01) ...[
            const SizedBox(height: 6),
            Text(
              'O banco informa ${formatMoney(currentBill)}: diferença de '
              '${formatMoney(difference)} para a soma dos itens.',
              style: AppTextStyles.caption,
            ),
          ],
        ],
      ),
    );
  }
}
