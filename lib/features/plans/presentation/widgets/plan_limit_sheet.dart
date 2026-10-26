import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';

/// Tela 01: o usuário chegou ao limite do plano e é convidado a assinar.
Future<void> showPlanLimitSheet(
  BuildContext context, {
  required String planName,
  required String message,
}) async {
  final openPlans = await showLemeSheet<bool>(
    context,
    builder: (sheetContext) => LemeSheet(
      contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemePrimaryButton(
            label: 'Ver planos',
            onPressed: () => Navigator.pop(sheetContext, true),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: TextButton(
              onPressed: () => Navigator.pop(sheetContext, false),
              style: TextButton.styleFrom(foregroundColor: AppColors.cinza),
              child: const Text('Agora não'),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LemeIconBox(
            icon: Icons.lock_outline_rounded,
            size: 52,
            iconSize: 24,
            radius: 16,
          ),
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: Text(
              'Você chegou ao limite do $planName',
              style: const TextStyle(
                color: AppColors.marfim,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(message, style: AppTextStyles.body),
        ],
      ),
    ),
  );
  if (openPlans == true && context.mounted) {
    await Navigator.pushNamed(context, AppRoutes.plans);
  }
}
