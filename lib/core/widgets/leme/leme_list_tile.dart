import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Chevron discreto usado à direita de linhas navegáveis.
class LemeChevron extends StatelessWidget {
  const LemeChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.chevron_right_rounded, size: 22, color: AppColors.seta);
  }
}

/// Linha de lista do Leme: ícone, título, subtítulo e um acessório à direita.
class LemeListTile extends StatelessWidget {
  final IconData? icon;
  final Color iconColor;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Color titleColor;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const LemeListTile({
    super.key,
    this.icon,
    this.iconColor = AppColors.lataoClaro,
    this.leading,
    required this.title,
    this.subtitle,
    this.titleColor = AppColors.marfim,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  @override
  Widget build(BuildContext context) {
    final lead = leading ??
        (icon == null ? null : Icon(icon, size: 22, color: iconColor));

    final row = Padding(
      padding: padding,
      child: Row(
        children: [
          if (lead != null) ...[lead, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTextStyles.rowTitle.copyWith(color: titleColor),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          if (showChevron && onTap != null) ...[
            const SizedBox(width: 6),
            const LemeChevron(),
          ],
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// Fundo revelado ao deslizar uma linha (ex.: editar à esquerda, excluir à direita).
class LemeSwipeBackground extends StatelessWidget {
  final Color color;
  final IconData icon;
  final Color iconColor;
  final String label;
  final Alignment alignment;

  const LemeSwipeBackground({
    super.key,
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.alignment,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: LiquidGlass.adapt(color),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: iconColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
