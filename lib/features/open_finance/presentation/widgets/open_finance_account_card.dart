import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/open_finance_account.dart';

extension OpenFinanceAccountTypeLabel on OpenFinanceAccountType {
  String get label {
    switch (this) {
      case OpenFinanceAccountType.checking:
        return 'Conta corrente';
      case OpenFinanceAccountType.savings:
        return 'Poupança';
      case OpenFinanceAccountType.payment:
        return 'Conta de pagamento';
    }
  }
}

/// Card de uma conta importada: instituição, agência e conta, saldo e ID.
class OpenFinanceAccountCard extends StatelessWidget {
  final OpenFinanceAccount account;

  const OpenFinanceAccountCard({super.key, required this.account});

  String get _updatedLabel {
    final at = account.updatedAt;
    final now = DateTime.now();
    final sameDay =
        at.year == now.year && at.month == now.month && at.day == now.day;
    if (!sameDay) return 'Atualizado em ${formatDate(at)}';
    final hour = at.hour.toString().padLeft(2, '0');
    final minute = at.minute.toString().padLeft(2, '0');
    return 'Atualizado às $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LemeAvatar(name: account.institutionName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.institutionName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ag. ${account.branch} · Conta ${account.number}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              LemePill(label: account.type.label, tone: LemeTone.neutral),
            ],
          ),
          const SizedBox(height: 18),
          LemeStat(
            label: 'Saldo disponível',
            value: formatMoney(account.balance),
            valueSize: 24,
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'ID ${account.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ),
              const SizedBox(width: 12),
              Text(_updatedLabel, style: AppTextStyles.caption),
            ],
          ),
        ],
      ),
    );
  }
}
