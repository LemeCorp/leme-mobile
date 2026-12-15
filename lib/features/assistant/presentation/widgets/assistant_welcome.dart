import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Abertura da conversa: a saudação do Timão (na mesma bolha do chat) e
/// sugestões de pergunta. Tocar numa sugestão só **preenche** o campo de
/// texto; quem envia é o usuário.
class AssistantWelcome extends StatelessWidget {
  final List<String> suggestions;
  final ValueChanged<String> onSuggestion;

  static const greeting =
      'Olá! Sou o Timão. Posso registrar seus gastos, '
      'mostrar quanto você já gastou e dar dicas com base nos seus dados. '
      'Antes de salvar qualquer despesa, peço a sua confirmação.';

  static const defaultSuggestions = <String>[
    'Quanto já gastei neste mês?',
    'Gastei R\$ 35 no almoço hoje',
    'Onde posso economizar?',
  ];

  const AssistantWelcome({
    super.key,
    required this.onSuggestion,
    this.suggestions = defaultSuggestions,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LemeChatBubble(text: greeting, isUser: false, speaker: 'Timão'),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Semantics(
              header: true,
              child: const Text('Experimente', style: AppTextStyles.label),
            ),
          ),
          LemeGroup(
            children: [
              for (final suggestion in suggestions)
                Semantics(
                  button: true,
                  hint: 'Preenche o campo de texto',
                  child: LemeListTile(
                    icon: Icons.chat_bubble_outline_rounded,
                    iconColor: AppColors.cinza,
                    title: suggestion,
                    showChevron: false,
                    trailing: const Icon(
                      Icons.north_west_rounded,
                      size: 16,
                      color: AppColors.cinza,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    onTap: () => onSuggestion(suggestion),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
