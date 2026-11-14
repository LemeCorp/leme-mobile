import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/open_finance_bank.dart';
import 'open_finance_style.dart';

/// Resumo de todos os bancos vinculados: saldo somado, quanto cada banco
/// guarda (na cor da marca) e o total das faturas.
class OpenFinanceOverviewCard extends StatelessWidget {
  final List<OpenFinanceBank> banks;

  const OpenFinanceOverviewCard({super.key, required this.banks});

  @override
  Widget build(BuildContext context) {
    final balance = banks.fold<double>(
      0,
      (sum, bank) => sum + bank.accountsBalance,
    );
    final invoices = banks.fold<double>(
      0,
      (sum, bank) => sum + bank.creditCardsBalance,
    );
    final accounts = banks.fold<int>(
      0,
      (sum, bank) => sum + bank.accounts.length,
    );
    final showShares =
        banks.length > 1 && banks.any((bank) => bank.accountsBalance > 0);

    return LemeCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Saldo em contas',
            style: TextStyle(
              color: AppColors.textoSuave,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(formatMoney(balance), style: AppTextStyles.amount),
          ),
          if (showShares) ...[
            const SizedBox(height: 16),
            LemeSegmentBar(
              height: 8,
              segments: [
                for (final bank in banks)
                  LemeBarSegment(bank.accountsBalance, bank.accent),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LemeStat(
                  label: 'Faturas abertas',
                  value: formatMoney(invoices),
                ),
              ),
              Expanded(
                child: LemeStat(
                  label: 'Bancos',
                  value: '${banks.length}',
                  alignment: CrossAxisAlignment.center,
                ),
              ),
              Expanded(
                child: LemeStat(
                  label: 'Contas',
                  value: '$accounts',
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
