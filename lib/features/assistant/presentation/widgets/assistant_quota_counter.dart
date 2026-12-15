import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import 'assistant_view_models.dart';

/// "Restam N mensagens", com uma barra fina do que já foi usado no mês.
/// Cota ilimitada (ou ainda desconhecida) não mostra nada.
///
/// Fica em destaque quando restam poucas (3 ou menos) e em vermelho quando
/// acabam.
class AssistantQuotaCounter extends StatelessWidget {
  final AssistantQuotaView? quota;

  /// A partir de quantas mensagens restantes o contador chama a atenção.
  static const lowThreshold = 3;

  const AssistantQuotaCounter({super.key, required this.quota});

  /// `true` quando o contador aparece (o chat usa para decidir o divisor).
  static bool isVisible(AssistantQuotaView? quota) =>
      quota != null && !quota.unlimited;

  static String labelOf(AssistantQuotaView quota) {
    final remaining = quota.remaining;
    if (remaining == 0) return 'Nenhuma mensagem restante';
    if (remaining == 1) return 'Resta 1 mensagem';
    return 'Restam $remaining mensagens';
  }

  @override
  Widget build(BuildContext context) {
    final quota = this.quota;
    if (quota == null || quota.unlimited) return const SizedBox.shrink();

    final limit = quota.limit!;
    final remaining = quota.remaining;
    final Color color;
    if (remaining == 0) {
      color = AppColors.error;
    } else if (remaining <= lowThreshold) {
      color = AppColors.warning;
    } else {
      color = AppColors.textoSuave;
    }
    final label = labelOf(quota);
    final progress = limit <= 0 ? 1.0 : quota.used / limit;

    return Semantics(
      container: true,
      label: '$label neste mês',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LemeProgressBar(
            value: progress,
            height: 4,
            color: remaining <= lowThreshold ? color : AppColors.latao,
          ),
        ],
      ),
    );
  }
}
