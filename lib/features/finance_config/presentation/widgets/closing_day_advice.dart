import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Aviso sob o campo "Fechamento": o dia informado não bate com o fechamento
/// do cartão. O ciclo do salário vai de um Fechamento ao seguinte; com dias
/// diferentes, a fatura do cartão se divide entre dois ciclos.
class ClosingDayAdvice extends StatelessWidget {
  /// Dias de fechamento dos cartões, em ordem crescente e sem repetição.
  final List<int> cardDays;

  /// O dia que está no campo; nulo com o campo vazio.
  final int? entered;

  /// Toque em "Usar dia X".
  final ValueChanged<int> onUse;

  const ClosingDayAdvice({
    super.key,
    required this.cardDays,
    required this.entered,
    required this.onUse,
  });

  /// "dia 27", "dias 10 e 27", "dias 5, 10 e 27".
  static String daysLabel(List<int> days) {
    if (days.length == 1) return 'dia ${days.single}';
    final head = days.sublist(0, days.length - 1).join(', ');
    return 'dias $head e ${days.last}';
  }

  String get _message {
    final plural = cardDays.length > 1;
    final closes = '${plural ? 'Seus cartões fecham' : 'Seu cartão fecha'} '
        'no${plural ? 's' : ''} ${daysLabel(cardDays)}';
    final rule = 'O ciclo do salário vai de um Fechamento ao seguinte; '
        'com dias diferentes, a fatura do cartão se divide entre dois ciclos.';
    return entered == null
        ? '$closes. $rule'
        : '$closes, mas aqui está o dia $entered. $rule';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fechamento diferente do cartão',
                    style: TextStyle(
                      color: AppColors.marfim,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _message,
                    style: const TextStyle(
                      color: AppColors.textoSuave,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final day in cardDays)
                        TextButton(
                          onPressed: () => onUse(day),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.warning,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text('Usar dia $day'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
