import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_buttons.dart';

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
            decoration: BoxDecoration(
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
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              size: 20,
              color: error ? AppColors.error : AppColors.success,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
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
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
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
      ],
    ),
  );
  return result ?? false;
}
