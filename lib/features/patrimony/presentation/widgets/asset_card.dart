import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_type.dart';

/// Cor de cada tipo de ativo nos gráficos e ícones.
Color assetTypeColor(AssetType type) {
  switch (type) {
    case AssetType.fixedIncome:
      return AppColors.lataoClaro;
    case AssetType.piggyBank:
      return AppColors.azul;
    case AssetType.variableIncome:
      return AppColors.textoSuave;
  }
}

IconData assetTypeIcon(AssetType type) {
  switch (type) {
    case AssetType.piggyBank:
      return Icons.savings_outlined;
    case AssetType.fixedIncome:
      return Icons.account_balance_outlined;
    case AssetType.variableIncome:
      return Icons.show_chart_rounded;
  }
}

class AssetCard extends StatelessWidget {
  final Asset asset;
  final VoidCallback? onTap;
  final VoidCallback? onOptions;

  const AssetCard({
    super.key,
    required this.asset,
    this.onTap,
    this.onOptions,
  });

  @override
  Widget build(BuildContext context) {
    final isProfit = asset.profit >= 0;
    final details = [
      asset.type.displayName,
      if (asset.institution != null && asset.institution!.isNotEmpty) asset.institution!,
      if (asset.ticker != null && asset.ticker!.isNotEmpty) asset.ticker!,
    ].join(' · ');

    return LemeCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 6, 16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LemeIconBox(
                icon: assetTypeIcon(asset.type),
                color: assetTypeColor(asset.type),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.rowTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              if (onOptions != null)
                IconButton(
                  tooltip: 'Opções do ativo',
                  onPressed: onOptions,
                  icon: const Icon(Icons.more_vert_rounded, color: AppColors.cinza, size: 20),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Row(
              children: [
                Expanded(
                  child: LemeStat(
                    label: 'Atual',
                    value: formatMoney(asset.value),
                    valueSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LemeStat(
                    label: 'Investido',
                    value: formatMoney(asset.investedValue),
                    valueSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LemeStat(
                    label: 'Rendimento',
                    value: formatSignedMoney(asset.profit),
                    valueSize: 14,
                    valueColor: isProfit ? AppColors.success : AppColors.error,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
