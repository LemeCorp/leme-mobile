import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/open_finance_bank.dart';
import 'open_finance_style.dart';

/// Card simples de um banco vinculado: a marca, o nome e quantas contas ele
/// tem. Abre a página do banco com as contas.
class OpenFinanceBankCard extends StatelessWidget {
  final OpenFinanceBank bank;
  final VoidCallback onTap;

  const OpenFinanceBankCard({
    super.key,
    required this.bank,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: [
        bank.name,
        bank.accountsCountLabel,
        if (!bank.isUpToDate) bank.statusLabel,
      ].join(', '),
      excludeSemantics: true,
      child: LemeCard(
        radius: 22,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(
              child: OpenFinanceGlow(color: bank.accent, strength: 0.16),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 12, 18),
              child: Row(
                children: [
                  OpenFinanceBankMark(bank: bank, size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bank.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(fontSize: 17),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${bank.accountsCountLabel} · '
                          '${formatSyncLabel(bank.lastUpdatedAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  if (!bank.isUpToDate) ...[
                    const SizedBox(width: 8),
                    LemePill(
                      label: bank.statusLabel,
                      tone: bank.statusTone,
                      height: 22,
                    ),
                  ],
                  const SizedBox(width: 4),
                  const LemeChevron(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
