import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_glass.dart';

/// Título grande das abas principais (Despesas fixas, Relatórios…).
class LemePageHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;

  const LemePageHeader({super.key, required this.title, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.pageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          actions[i],
        ],
      ],
    );
  }
}

/// Cabeçalho de seção ("Gastos do mês") com ação opcional à direita.
class LemeSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;

  const LemeSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.sectionTitle),
          ),
        ),
        ?trailing,
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Rótulo pequeno acima de um grupo de linhas ("Finanças", "Conta").
class LemeGroupLabel extends StatelessWidget {
  final String text;

  const LemeGroupLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.cinza,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Botão de ícone 44×44 com contorno (adicionar, filtrar, notificações).
class LemeOutlineIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool showBadge;
  final String? badgeLabel;

  const LemeOutlineIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.showBadge = false,
    this.badgeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlass.enabled;
    Widget button = IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        minimumSize: const Size(44, 44),
        foregroundColor: AppColors.marfim,
        shape: glass
            ? const CircleBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.linha),
              ),
      ),
    );

    // No iOS: botão circular de vidro (o contorno vem da borda especular).
    if (glass) {
      button = LemeGlass(
        shape: const CircleBorder(),
        style: LemeGlassStyle.chrome,
        child: button,
      );
    }

    if (!showBadge) return button;

    return Badge(
      isLabelVisible: true,
      label: badgeLabel == null ? null : Text(badgeLabel!),
      smallSize: 8,
      backgroundColor: AppColors.lataoClaro,
      textColor: AppColors.background,
      offset: badgeLabel == null ? const Offset(-8, 8) : const Offset(-2, 2),
      child: button,
    );
  }
}
