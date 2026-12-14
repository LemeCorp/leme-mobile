import 'package:flutter/material.dart';

import '../../../core/widgets/leme/leme.dart';
import '../domain/services/ai_consent_store.dart';
import 'widgets/ai_consent_sheet.dart';

/// Pede a permissão antes do primeiro envio de dados à IA. Devolve false se a
/// pessoa não aceitar, e então nada deve ser enviado.
Future<bool> ensureAiConsent(
  BuildContext context, {
  AiConsentStore store = const AiConsentStore(),
}) async {
  if (await store.isGranted()) return true;
  if (!context.mounted) return false;

  final accepted = await showLemeSheet<bool>(
    context,
    builder: (_) => const AiConsentSheet(),
  );
  if (accepted != true) return false;

  await store.grant();
  return true;
}
