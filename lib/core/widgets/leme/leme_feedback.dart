import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_buttons.dart';
import 'leme_glass.dart';

/// Estado vazio: ícone num quadrado, título, texto e ação opcional.
class LemeEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const LemeEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon = Icons.add_rounded,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: LiquidGlass.enabled
                ? const ShapeDecoration(
                    color: LiquidGlass.fill,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.all(Radius.circular(28)),
                      side: BorderSide(color: LiquidGlass.stroke, width: 0.8),
                    ),
                  )
                : BoxDecoration(
                    color: AppColors.superficie,
                    borderRadius: BorderRadius.circular(28),
                  ),
            alignment: Alignment.center,
            child: Icon(icon, size: 40, color: AppColors.lataoClaro),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.marfim,
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message!, textAlign: TextAlign.center, style: AppTextStyles.body),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            LemePrimaryButton(
              label: actionLabel!,
              icon: actionIcon,
              onPressed: onAction,
              expand: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Estado de erro com "Tentar novamente".
class LemeErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const LemeErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return LemeEmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Não foi possível carregar',
      message: message,
      actionLabel: 'Tentar novamente',
      actionIcon: Icons.refresh_rounded,
      onAction: onRetry,
    );
  }
}

/// Mensagem rápida no rodapé, com ícone de sucesso ou de erro.
void showLemeSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  showLemeSnackBarOn(ScaffoldMessenger.of(context), message, error: error);
}

/// Variante para quando o contexto pode não existir mais (após `await`).
void showLemeSnackBarOn(
  ScaffoldMessengerState messenger,
  String message, {
  bool error = false,
}) {
  final content = Row(
    children: [
      Icon(
        error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
        size: 20,
        color: error ? AppColors.error : AppColors.success,
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(message)),
    ],
  );

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      LiquidGlass.enabled
          // No iOS o aviso é uma cápsula de vidro flutuante.
          ? SnackBar(
              padding: EdgeInsets.zero,
              elevation: 0,
              backgroundColor: Colors.transparent,
              width: math.min(440, MediaQuery.sizeOf(messenger.context).width - 32),
              content: LemeGlass.rounded(
                radius: 16,
                style: LemeGlassStyle.chrome,
                shadow: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: content,
                ),
              ),
            )
          : SnackBar(content: content),
    );
}

/// Diálogo de confirmação. Retorna `true` se confirmado.
Future<bool> showLemeConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final actions = [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          style: TextButton.styleFrom(foregroundColor: AppColors.textoSuave),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
            foregroundColor: destructive ? AppColors.error : AppColors.lataoClaro,
          ),
          child: Text(confirmLabel),
        ),
      ];

      if (!LiquidGlass.enabled) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: actions,
        );
      }

      // No iOS: painel de vidro flutuante no lugar do AlertDialog.
      final theme = Theme.of(ctx).dialogTheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: LemeGlass.rounded(
                radius: 24,
                style: LemeGlassStyle.sheet,
                shadow: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Semantics(
                            header: true,
                            child: Text(title, style: theme.titleTextStyle),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(message, style: theme.contentTextStyle),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            actions[0],
                            const SizedBox(width: 8),
                            actions[1],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
