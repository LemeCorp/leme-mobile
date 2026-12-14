import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/legal_links.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Diz o que vai para a IA e para quem, e pede a permissão. Fecha com `true`
/// só quando a pessoa aceita.
class AiConsentSheet extends StatelessWidget {
  const AiConsentSheet({super.key});

  static const _sentData = [
    'O que você escrever para o Timão ou como prioridade do planejamento',
    'Renda, metas, contas fixas, parcelas e empréstimos',
    'Gastos por categoria e forma de pagamento, e ciclos salariais',
    'Descrição e valor das maiores despesas',
  ];

  Future<void> _openPolicy(BuildContext context) async {
    final opened = await launchUrl(
      privacyPolicyUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      showLemeSnackBar(context, 'Não foi possível abrir o site.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Usar a IA no Leme',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemePrimaryButton(
            label: 'Permitir e continuar',
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 10),
          LemeSecondaryButton(
            label: 'Agora não',
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'O Timão e as sugestões de planejamento usam o Claude, um modelo '
            'de inteligência artificial da empresa Anthropic (EUA). Para '
            'responder, o Leme envia dados seus à Anthropic, por meio do nosso '
            'serviço de roteamento de IA.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 16),
          const Text('O que pode ser enviado', style: AppTextStyles.rowTitle),
          const SizedBox(height: 8),
          for (final item in _sentData)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: AppTextStyles.body),
                  Expanded(child: Text(item, style: AppTextStyles.body)),
                ],
              ),
            ),
          const SizedBox(height: 10),
          const Text(
            'Nome, CPF, e-mail, telefone e senha não são incluídos pelo app. '
            'Evite digitá-los na conversa. Você pode retirar a permissão em '
            'Configurações.',
            style: AppTextStyles.caption,
          ),
          TextButton(
            onPressed: () => _openPolicy(context),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: const Text('Ler a Política de Privacidade'),
          ),
        ],
      ),
    );
  }
}
