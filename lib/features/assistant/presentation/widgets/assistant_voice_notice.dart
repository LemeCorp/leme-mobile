import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/services/voice_input_service.dart';

/// Aviso curto acima da barra de digitação quando a voz não funcionou. Diz o
/// que houve em português simples, lembra que dá para digitar e, quando ajuda,
/// oferece a saída ("Abrir configurações").
class AssistantVoiceNotice extends StatelessWidget {
  final VoiceInputIssue issue;

  /// "Abrir configurações" (só na permissão negada de vez).
  final VoidCallback? onOpenSettings;

  /// Fecha o aviso.
  final VoidCallback? onDismiss;

  const AssistantVoiceNotice({
    super.key,
    required this.issue,
    this.onOpenSettings,
    this.onDismiss,
  });

  /// Texto de cada motivo.
  static String messageOf(VoiceInputIssue issue) {
    switch (issue) {
      case VoiceInputIssue.permissionDenied:
        return 'Sem acesso ao microfone. Toque no microfone de novo e '
            'permita para falar, ou digite sua mensagem.';
      case VoiceInputIssue.permissionPermanentlyDenied:
        return 'O microfone está bloqueado para o Leme. Libere nas '
            'configurações do aparelho para falar, ou digite sua mensagem.';
      case VoiceInputIssue.unavailable:
        return 'A voz não está disponível neste aparelho. Digite sua '
            'mensagem normalmente.';
      case VoiceInputIssue.noSpeech:
        return 'Não ouvi nada. Toque no microfone e tente de novo, ou '
            'digite sua mensagem.';
      case VoiceInputIssue.failed:
        return 'Não consegui ouvir agora. Tente de novo ou digite sua '
            'mensagem.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showSettings =
        issue == VoiceInputIssue.permissionPermanentlyDenied &&
        onOpenSettings != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      decoration: const BoxDecoration(
        color: AppColors.elevado,
        border: Border(top: BorderSide(color: AppColors.divisor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.mic_off_rounded,
              size: 18,
              color: AppColors.textoSuave,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            // Região viva: o leitor de tela lê o aviso quando ele aparece.
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    messageOf(issue),
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13.5,
                      color: AppColors.textoSuave,
                    ),
                  ),
                  if (showSettings)
                    TextButton(
                      onPressed: onOpenSettings,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 40),
                        alignment: Alignment.centerLeft,
                      ),
                      child: const Text('Abrir configurações'),
                    ),
                ],
              ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              tooltip: 'Fechar aviso',
              onPressed: onDismiss,
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.textoSuave,
              ),
            ),
        ],
      ),
    );
  }
}
