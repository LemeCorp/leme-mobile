import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Botão primário (marfim sobre carvão), 52 px, com estado de carregamento.
class LemePrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool expand;

  const LemePrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (loading) {
      child = const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.background,
        ),
      );
    } else if (icon != null) {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      );
    } else {
      child = Text(label, overflow: TextOverflow.ellipsis);
    }

    final button = ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: loading
          ? ElevatedButton.styleFrom(
              disabledBackgroundColor: AppColors.marfim,
              disabledForegroundColor: AppColors.background,
            )
          : null,
      child: Semantics(
        label: loading ? '$label, carregando' : null,
        excludeSemantics: loading,
        child: child,
      ),
    );

    return expand
        ? SizedBox(width: double.infinity, height: 52, child: button)
        : SizedBox(height: 52, child: button);
  }
}

/// Botão secundário com contorno.
class LemeSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? foregroundColor;

  const LemeSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: foregroundColor == null
            ? null
            : OutlinedButton.styleFrom(foregroundColor: foregroundColor),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}
