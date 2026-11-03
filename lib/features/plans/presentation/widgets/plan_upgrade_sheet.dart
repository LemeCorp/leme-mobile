import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Tela 01: o recurso não está no plano do usuário (ou ele chegou ao limite)
/// e ele é convidado a assinar. Devolve `true` se escolheu ver os planos.
///
/// Se [closeWhen] completar com `true` com a sheet aberta, ela fecha sozinha
/// (devolvendo `false`).
Future<bool> showPlanUpgradeSheet(
  BuildContext context, {
  required String title,
  required String message,
  Future<bool>? closeWhen,
}) async {
  BuildContext? openSheet;
  closeWhen?.then((close) {
    final sheetContext = openSheet;
    if (!close || sheetContext == null || !sheetContext.mounted) return;
    if (ModalRoute.of(sheetContext)?.isCurrent ?? false) {
      Navigator.pop(sheetContext, false);
    }
  });

  final openPlans = await showLemeSheet<bool>(
    context,
    builder: (sheetContext) {
      openSheet = sheetContext;
      return LemeSheet(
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
                title,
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
      );
    },
  );
  openSheet = null;
  return openPlans == true;
}
