import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../../domain/services/open_finance_expense_rules.dart';
import '../widgets/open_finance_bill_items.dart';
import '../widgets/open_finance_credit_card.dart';
import '../widgets/open_finance_sync_settings.dart';
import '../widgets/open_finance_style.dart';

/// Tudo o que o Pluggy trouxe de uma conta: o destaque (cartão desenhado ou
/// saldo), limite e fatura, dados bancários, a ficha da conta, a conexão e
/// o JSON original.
class OpenFinanceAccountDetailPage extends StatelessWidget {
  final OpenFinanceBank bank;
  final OpenFinanceAccount account;

  const OpenFinanceAccountDetailPage({
    super.key,
    required this.bank,
    required this.account,
  });

  @override
  Widget build(BuildContext context) {
    final credit = account.isCreditCard ? account.creditData : null;
    final bankData = account.isCreditCard ? null : account.bankData;

    return Scaffold(
      appBar: AppBar(title: Text(account.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              LemeEntrance(
                child: account.isCreditCard
                    ? OpenFinanceCreditCard(bank: bank, account: account)
                    : _BalanceHero(bank: bank, account: account),
              ),
              if (account.isCreditCard) ...[
                const SizedBox(height: 22),
                _InvoiceCard(account: account, accent: bank.accent),
              ],
              if (credit?.creditLimit != null) ...[
                const SizedBox(height: 12),
                _CreditLimitCard(credit: credit!, accent: bank.accent),
              ],
              if (account.isCreditCard)
                OpenFinanceBillItemsSection(
                  account: account,
                  accent: bank.accent,
                ),
              if (OpenFinanceExpenseRules.canSync(account))
                OpenFinanceSyncSettingsSection(account: account),
              if (bankData != null) ..._bankDataSection(bankData),
              ..._section('Dados da conta', _accountRows()),
              ..._section('Conexão', [
                _InfoRow('Instituição', bank.name),
                if (bank.isViaAggregator)
                  _InfoRow('Conector', bank.connectorName),
                _InfoRow(
                  'Status',
                  bank.statusLabel,
                  trailing: LemePill(
                    label: bank.statusLabel,
                    tone: bank.statusTone,
                    showDot: true,
                    height: 22,
                  ),
                ),
                if (bank.lastUpdatedAt != null)
                  _InfoRow(
                    'Última sincronização',
                    formatOpenFinanceDateTime(bank.lastUpdatedAt!),
                  ),
                _InfoRow('ID do banco vinculado', bank.itemId, copyable: true),
              ]),
              const SizedBox(height: 24),
              _RawJsonCard(raw: account.raw),
            ],
          ),
        ),
      ),
    );
  }

  List<_InfoRow> _accountRows() {
    final credit = account.creditData;
    return [
      _InfoRow('Tipo', account.type.label),
      if (account.name.trim().isNotEmpty) _InfoRow('Nome', account.name),
      if (account.marketingName?.trim().isNotEmpty ?? false)
        _InfoRow('Nome comercial', account.marketingName!),
      if (account.number.isNotEmpty)
        _InfoRow('Número', account.number, copyable: true),
      if (credit?.brand != null) _InfoRow('Bandeira', credit!.brand!),
      if (credit?.level != null) _InfoRow('Nível', credit!.level!),
      if (credit?.status != null)
        _InfoRow('Situação do cartão', _cardStatus(credit!.status!)),
      if (credit?.holderType != null)
        _InfoRow('Titularidade', _holderType(credit!.holderType!)),
      if (account.owner?.trim().isNotEmpty ?? false)
        _InfoRow('Nome do titular', account.owner!),
      if (account.taxNumber?.trim().isNotEmpty ?? false)
        _InfoRow('CPF/CNPJ', account.taxNumber!),
      _InfoRow('Moeda', account.currencyCode),
      if (account.createdAt != null)
        _InfoRow('Criada em', formatOpenFinanceDateTime(account.createdAt!)),
      if (account.updatedAt != null)
        _InfoRow(
          'Atualizada em',
          formatOpenFinanceDateTime(account.updatedAt!),
        ),
      _InfoRow('ID da conta', account.id, copyable: true),
    ];
  }

  List<Widget> _bankDataSection(OpenFinanceBankData data) {
    String? money(double? value) => value == null ? null : formatMoney(value);
    final rows = [
      if (data.transferNumber != null)
        _InfoRow('Agência e conta', data.transferNumber!, copyable: true),
      for (final (label, value) in [
        ('Saldo de fechamento', money(data.closingBalance)),
        ('Investido automaticamente', money(data.automaticallyInvestedBalance)),
        ('Cheque especial contratado', money(data.overdraftContractedLimit)),
        ('Cheque especial usado', money(data.overdraftUsedLimit)),
        ('Uso sem limite contratado', money(data.unarrangedOverdraftAmount)),
      ])
        if (value != null) _InfoRow(label, value),
    ];
    return rows.isEmpty ? const [] : _section('Conta bancária', rows);
  }

  List<Widget> _section(String title, List<_InfoRow> rows) => [
    const SizedBox(height: 24),
    LemeSectionHeader(title: title),
    const SizedBox(height: 10),
    LemeGroup(children: rows),
  ];

  static String _cardStatus(String status) => switch (status) {
    'ACTIVE' => 'Ativo',
    'BLOCKED' => 'Bloqueado',
    'CANCELLED' => 'Cancelado',
    final other => other,
  };

  static String _holderType(String holderType) => switch (holderType) {
    'MAIN' => 'Titular',
    'ADDITIONAL' => 'Adicional',
    final other => other,
  };
}

/// Destaque das contas bancárias: o banco, o saldo e a agência/conta.
class _BalanceHero extends StatelessWidget {
  final OpenFinanceBank bank;
  final OpenFinanceAccount account;

  const _BalanceHero({required this.bank, required this.account});

  @override
  Widget build(BuildContext context) {
    final transfer = account.bankData?.transferNumber;
    return LemeCard(
      radius: 24,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: OpenFinanceGlow(color: bank.accent, strength: 0.3),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    OpenFinanceBankMark(bank: bank, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(bank.name, style: AppTextStyles.cardTitle),
                          const SizedBox(height: 2),
                          Text(
                            account.type.label,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text(
                  account.balanceLabel,
                  style: const TextStyle(
                    color: AppColors.textoSuave,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(account.balance),
                    style: AppTextStyles.display,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (transfer != null)
                      LemePill(
                        label: 'Ag./conta $transfer',
                        tone: LemeTone.neutral,
                      )
                    else if (account.number.isNotEmpty)
                      LemePill(
                        label: 'Conta ${account.number}',
                        tone: LemeTone.neutral,
                      ),
                    LemePill(
                      label: account.currencyCode,
                      tone: LemeTone.neutral,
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

/// Fatura atual, pagamento mínimo, fechamento e vencimento.
class _InvoiceCard extends StatelessWidget {
  final OpenFinanceAccount account;
  final Color accent;

  const _InvoiceCard({required this.account, required this.accent});

  @override
  Widget build(BuildContext context) {
    final credit = account.creditData;
    final close = credit?.balanceCloseDate;
    final due = credit?.balanceDueDate;
    final minimum = credit?.minimumPayment;
    final foreign = credit?.balanceForeignCurrency;

    return LemeCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemeStat(
            label: 'Fatura atual',
            value: formatMoney(account.balance),
            valueSize: 28,
          ),
          if (close != null || due != null) ...[
            const SizedBox(height: 18),
            _Timeline(close: close, due: due, accent: accent),
          ],
          if (minimum != null || foreign != null) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                if (minimum != null)
                  Expanded(
                    child: LemeStat(
                      label: 'Pagamento mínimo',
                      value: formatMoney(minimum),
                    ),
                  ),
                if (foreign != null)
                  Expanded(
                    child: LemeStat(
                      label: 'Em moeda estrangeira',
                      value: formatMoney(foreign),
                      alignment: minimum == null
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Fechamento → vencimento, ligados por uma linha na cor do banco.
class _Timeline extends StatelessWidget {
  final DateTime? close;
  final DateTime? due;
  final Color accent;

  const _Timeline({this.close, this.due, required this.accent});

  @override
  Widget build(BuildContext context) {
    Widget dot(bool filled) => Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? accent : AppColors.superficie,
        border: Border.all(color: accent, width: 2),
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            dot(true),
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, accent.withValues(alpha: 0.25)],
                  ),
                ),
              ),
            ),
            dot(false),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: LemeStat(
                label: 'Fechamento',
                value: close == null ? '—' : formatDate(close!),
              ),
            ),
            Expanded(
              child: LemeStat(
                label: 'Vencimento',
                value: due == null ? '—' : formatDate(due!),
                alignment: CrossAxisAlignment.end,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Uso do limite: barra na cor do banco, usado, disponível e total.
class _CreditLimitCard extends StatelessWidget {
  final OpenFinanceCreditData credit;
  final Color accent;

  const _CreditLimitCard({required this.credit, required this.accent});

  @override
  Widget build(BuildContext context) {
    final limit = credit.creditLimit!;
    final used = credit.usedCreditLimit;
    final available = credit.availableCreditLimit;

    return LemeCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Limite', style: AppTextStyles.sectionTitle),
              ),
              if (credit.isLimitFlexible ?? false)
                const LemePill(label: 'Limite flexível', height: 22),
              if (used != null && limit > 0) ...[
                const SizedBox(width: 8),
                Text(
                  '${formatPercent(used / limit * 100)} usado',
                  style: AppTextStyles.label,
                ),
              ],
            ],
          ),
          if (used != null) ...[
            const SizedBox(height: 14),
            LemeProgressBar(
              value: limit > 0 ? used / limit : 0,
              height: 10,
              color: accent,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (used != null)
                Expanded(
                  child: LemeStat(label: 'Usado', value: formatMoney(used)),
                ),
              if (available != null)
                Expanded(
                  child: LemeStat(
                    label: 'Disponível',
                    value: formatMoney(available),
                    alignment: used == null
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                  ),
                ),
              Expanded(
                child: LemeStat(
                  label: 'Total',
                  value: formatMoney(limit),
                  alignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Linha "rótulo — valor"; com [copyable], toca para copiar o valor.
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool copyable;
  final Widget? trailing;

  const _InfoRow(
    this.label,
    this.value, {
    this.copyable = false,
    this.trailing,
  });

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    showLemeSnackBar(context, '$label copiado');
  }

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: AppTextStyles.label)),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  trailing ??
                  Text(
                    value,
                    textAlign: TextAlign.end,
                    style: AppTextStyles.rowValue.copyWith(fontSize: 14),
                  ),
            ),
          ),
          if (copyable) ...[
            const SizedBox(width: 8),
            const Icon(Icons.copy_rounded, size: 16, color: AppColors.seta),
          ],
        ],
      ),
    );
    if (!copyable) return row;
    return Semantics(
      button: true,
      hint: 'Toque para copiar',
      child: InkWell(onTap: () => _copy(context), child: row),
    );
  }
}

/// A resposta da conta como veio do Pluggy, recolhida por padrão.
class _RawJsonCard extends StatefulWidget {
  final Map<String, Object?> raw;

  const _RawJsonCard({required this.raw});

  @override
  State<_RawJsonCard> createState() => _RawJsonCardState();
}

class _RawJsonCardState extends State<_RawJsonCard> {
  bool _expanded = false;

  late final _json = const JsonEncoder.withIndent('  ').convert(widget.raw);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _json));
    if (!mounted) return;
    showLemeSnackBar(context, 'JSON copiado');
  }

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      radius: 20,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.data_object_rounded,
                    size: 20,
                    color: AppColors.lataoClaro,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Resposta do Pluggy',
                      style: AppTextStyles.rowTitle,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copiar JSON',
                    onPressed: _copy,
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: AppColors.cinza,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.expand_more_rounded,
                      color: AppColors.seta,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: SelectableText(
                      _json,
                      style: const TextStyle(
                        color: AppColors.textoSuave,
                        fontSize: 12,
                        height: 1.45,
                        fontFamily: 'monospace',
                        fontFamilyFallback: ['Menlo', 'Courier'],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
