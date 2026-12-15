import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import 'assistant_view_models.dart';

/// Aviso de erro do Timão, no fim da conversa: cota esgotada, falha do agente,
/// sem internet, limite por minuto ou plano sem o Timão. Sempre diz o que
/// aconteceu e oferece a saída (usar o formulário, ver planos, tentar de novo).
///
/// Um callback nulo esconde o botão correspondente.
class AssistantErrorCard extends StatelessWidget {
  final AssistantErrorView error;

  /// "Usar formulário": volta ao cadastro manual.
  final VoidCallback? onUseForm;

  /// "Ver planos": abre os planos.
  final VoidCallback? onSeePlans;

  /// "Tentar de novo" (só em `unavailable`, `offline` e `generic`).
  final VoidCallback? onRetry;

  const AssistantErrorCard({
    super.key,
    required this.error,
    this.onUseForm,
    this.onSeePlans,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final content = _contentOf(error);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LemeCard(
        color: AppColors.elevado,
        radius: 18,
        padding: const EdgeInsets.all(16),
        border: BorderSide(color: content.accent.withValues(alpha: 0.4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Região viva: o leitor de tela lê o aviso assim que ele aparece.
            Semantics(
              container: true,
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LemeIconBox(
                    icon: content.icon,
                    size: 36,
                    iconSize: 20,
                    color: content.accent,
                    background: content.accent.withValues(alpha: 0.14),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            content.title,
                            style: AppTextStyles.cardTitle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          content.message,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 14,
                            color: AppColors.textoSuave,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ..._buttons(),
          ],
        ),
      ),
    );
  }

  /// Ações na ordem de prioridade; a primeira é o botão principal.
  List<Widget> _buttons() {
    final kind = error.kind;
    final actions = <_ErrorAction>[];

    void add(String label, IconData icon, VoidCallback? onPressed) {
      if (onPressed != null) actions.add(_ErrorAction(label, icon, onPressed));
    }

    switch (kind) {
      case AssistantErrorKind.quotaExceeded:
        add('Usar formulário', Icons.edit_note_rounded, onUseForm);
        add('Ver planos', Icons.workspace_premium_outlined, onSeePlans);
      case AssistantErrorKind.featureNotInPlan:
        add('Ver planos', Icons.workspace_premium_outlined, onSeePlans);
        add('Usar formulário', Icons.edit_note_rounded, onUseForm);
      case AssistantErrorKind.unavailable:
      case AssistantErrorKind.offline:
      case AssistantErrorKind.generic:
        add('Usar formulário', Icons.edit_note_rounded, onUseForm);
        add('Tentar de novo', Icons.refresh_rounded, onRetry);
      case AssistantErrorKind.rateLimited:
        break;
    }

    return [
      for (var i = 0; i < actions.length; i++) ...[
        SizedBox(height: i == 0 ? 14 : 8),
        if (i == 0)
          LemePrimaryButton(
            label: actions[i].label,
            icon: actions[i].icon,
            onPressed: actions[i].onPressed,
          )
        else
          OutlinedButton.icon(
            onPressed: actions[i].onPressed,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: Icon(actions[i].icon, size: 18),
            label: Text(actions[i].label),
          ),
      ],
    ];
  }

  static _ErrorContent _contentOf(AssistantErrorView error) {
    switch (error.kind) {
      case AssistantErrorKind.quotaExceeded:
        final used = error.used;
        final limit = error.limit;
        final title = used != null && limit != null
            ? 'Você usou $used de $limit mensagens do mês'
            : 'Você usou todas as mensagens do mês';
        return _ErrorContent(
          icon: Icons.chat_bubble_outline_rounded,
          accent: AppColors.warning,
          title: title,
          message:
              'Você ainda pode lançar suas despesas pelo formulário. '
              'As mensagens voltam no próximo mês.',
        );
      case AssistantErrorKind.rateLimited:
        final seconds = error.retryAfterSeconds;
        return _ErrorContent(
          icon: Icons.hourglass_bottom_rounded,
          accent: AppColors.warning,
          title: 'Muitas mensagens seguidas',
          message: seconds == null || seconds <= 0
              ? 'Aguarde um instante e envie de novo.'
              : seconds == 1
              ? 'Aguarde 1 segundo e envie de novo.'
              : 'Aguarde $seconds segundos e envie de novo.',
        );
      case AssistantErrorKind.unavailable:
        return const _ErrorContent(
          icon: Icons.cloud_off_rounded,
          accent: AppColors.error,
          title: 'O Timão não está disponível agora',
          message:
              'Isso não gasta suas mensagens. Tente de novo em alguns '
              'instantes ou use o formulário.',
        );
      case AssistantErrorKind.offline:
        return const _ErrorContent(
          icon: Icons.wifi_off_rounded,
          accent: AppColors.error,
          title: 'Sem conexão com a internet',
          message:
              'O Timão precisa de internet para responder. Confira a sua '
              'conexão e tente de novo.',
        );
      case AssistantErrorKind.featureNotInPlan:
        return const _ErrorContent(
          icon: Icons.lock_outline_rounded,
          accent: AppColors.lataoClaro,
          title: 'O Timão não faz parte do seu plano',
          message:
              'Veja os planos para conversar com o Timão e registrar '
              'despesas em uma frase.',
        );
      case AssistantErrorKind.generic:
        return const _ErrorContent(
          icon: Icons.error_outline_rounded,
          accent: AppColors.error,
          title: 'Não consegui responder agora',
          message: 'Algo deu errado. Tente de novo ou use o formulário.',
        );
    }
  }
}

class _ErrorContent {
  final IconData icon;
  final Color accent;
  final String title;
  final String message;

  const _ErrorContent({
    required this.icon,
    required this.accent,
    required this.title,
    required this.message,
  });
}

class _ErrorAction {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _ErrorAction(this.label, this.icon, this.onPressed);
}
