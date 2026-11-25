import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../widgets/open_finance_style.dart';

/// Um banco vinculado com todas as contas dele (ex.: conta corrente e
/// cartão). Cada conta abre o detalhe. Fecha com `true` quando o usuário
/// pede para remover o banco.
class OpenFinanceBankPage extends StatelessWidget {
  final OpenFinanceBank bank;

  const OpenFinanceBankPage({super.key, required this.bank});

  Future<void> _confirmRemove(BuildContext context) async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Remover ${bank.name}?',
      message: bank.accounts.length == 1
          ? 'A conta desse banco sai da lista. Para ver de novo, adicione o '
                'ID outra vez.'
          : 'As ${bank.accounts.length} contas desse banco saem da lista. '
                'Para ver de novo, adicione o ID outra vez.',
      confirmLabel: 'Remover',
      destructive: true,
    );
    if (confirmed && context.mounted) Navigator.pop(context, true);
  }

  void _openAccount(BuildContext context, OpenFinanceAccount account) {
    Navigator.pushNamed(
      context,
      AppRoutes.openFinanceAccountDetail,
      arguments: (bank, account),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(bank.name),
        actions: [
          IconButton(
            tooltip: 'Remover banco vinculado',
            onPressed: () => _confirmRemove(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              LemeEntrance(child: _BankHero(bank: bank)),
              const SizedBox(height: 24),
              LemeSectionHeader(title: bank.accountsCountLabel.capitalized),
              const SizedBox(height: 10),
              for (final account in bank.accounts) ...[
                _AccountCard(
                  account: account,
                  accent: bank.accent,
                  onTap: () => _openAccount(context, account),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

extension on String {
  String get capitalized =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

/// A marca, por onde o banco chega e quanto ele guarda e deve.
class _BankHero extends StatelessWidget {
  final OpenFinanceBank bank;

  const _BankHero({required this.bank});

  @override
  Widget build(BuildContext context) {
    final sync = formatSyncLabel(bank.lastUpdatedAt);
    final hasCards = bank.accounts.any((account) => account.isCreditCard);
    final hasAccounts = bank.accounts.any((account) => !account.isCreditCard);

    return LemeCard(
      radius: 24,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: OpenFinanceGlow(color: bank.accent, strength: 0.3),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    OpenFinanceBankMark(bank: bank, size: 56),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bank.name,
                            style: AppTextStyles.pageTitle.copyWith(
                              fontSize: 22,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bank.isViaAggregator
                                ? 'via ${bank.connectorName} · $sync'
                                : sync,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    if (!bank.isUpToDate)
                      LemePill(
                        label: bank.statusLabel,
                        tone: bank.statusTone,
                        height: 22,
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    if (hasAccounts)
                      Expanded(
                        child: LemeStat(
                          label: 'Saldo em contas',
                          value: formatMoney(bank.accountsBalance),
                          valueSize: 20,
                        ),
                      ),
                    if (hasCards)
                      Expanded(
                        child: LemeStat(
                          label: 'Faturas abertas',
                          value: formatMoney(bank.creditCardsBalance),
                          valueSize: 20,
                          alignment: hasAccounts
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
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

/// Uma conta do banco: o que é, quanto tem (ou deve) e, no cartão, quanto
/// do limite está em uso.
class _AccountCard extends StatelessWidget {
  final OpenFinanceAccount account;
  final Color accent;
  final VoidCallback onTap;

  const _AccountCard({
    required this.account,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final credit = account.creditData;
    final limit = credit?.creditLimit;
    final used = credit?.usedCreditLimit;
    final showLimit =
        account.isCreditCard && limit != null && limit > 0 && used != null;

    return LemeCard(
      radius: 22,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              account.isCreditCard
                  ? _CardThumbnail(accent: accent)
                  : LemeIconBox(
                      icon: account.type.icon,
                      size: 40,
                      iconSize: 20,
                      color: accent,
                    ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.rowTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const LemeChevron(),
            ],
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: LemeStat(
                    label: account.balanceLabel,
                    value: formatMoney(account.balance),
                    valueSize: 24,
                  ),
                ),
                if (showLimit)
                  Text(
                    '${formatPercent(used / limit * 100)} do limite',
                    style: AppTextStyles.caption,
                  ),
              ],
            ),
          ),
          if (showLimit) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: LemeProgressBar(
                value: used / limit,
                height: 6,
                color: accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Miniatura de cartão na cor do banco, com o chip.
class _CardThumbnail extends StatelessWidget {
  final Color accent;

  const _CardThumbnail({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      child: Container(
        width: 40,
        height: 27,
        padding: const EdgeInsets.only(left: 6, top: 7),
        alignment: Alignment.topLeft,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent, Color.lerp(accent, AppColors.background, 0.6)!],
          ),
        ),
        child: Container(
          width: 9,
          height: 7,
          decoration: BoxDecoration(
            color: AppColors.lataoClaro,
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
    );
  }
}
