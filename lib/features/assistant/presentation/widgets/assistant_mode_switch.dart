import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import 'assistant_view_models.dart';
import 'timao_icon.dart';

/// Chave Manual | Timão do "+": de um lado o lápis (formulário), do outro o
/// timão com estrelinhas (assistente). A cápsula dourada desliza até o lado
/// escolhido e a tela troca junto.
///
/// Com [assistantLocked] (o plano não inclui o Timão) o lado do Timão ganha um
/// cadeado. Tocar nele continua chamando [onChanged]: quem integra decide
/// (mostrar o convite do plano).
class AssistantModeSwitch extends StatelessWidget {
  final AssistantEntryMode selected;
  final ValueChanged<AssistantEntryMode> onChanged;
  final bool assistantLocked;

  const AssistantModeSwitch({
    super.key,
    required this.selected,
    required this.onChanged,
    this.assistantLocked = false,
  });

  static const _segmentWidth = 46.0;
  static const _trackHeight = 40.0;
  static const _inset = 3.0;

  /// Altura mínima de toque (48) para os dois lados.
  static const _hitHeight = 48.0;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final isManual = selected == AssistantEntryMode.manual;

    void choose(AssistantEntryMode mode) {
      if (mode != selected) HapticFeedback.selectionClick();
      onChanged(mode);
    }

    return Semantics(
      container: true,
      label: 'Como lançar a despesa',
      child: SizedBox(
        width: _segmentWidth * 2 + _inset * 2,
        height: _hitHeight,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              height: _trackHeight,
              decoration: BoxDecoration(
                color: LiquidGlass.adapt(AppColors.background),
                borderRadius: BorderRadius.circular(_trackHeight / 2),
                border: Border.all(color: LiquidGlass.adapt(AppColors.linha)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(_inset),
              child: AnimatedAlign(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: isManual
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  width: _segmentWidth,
                  height: _trackHeight - 2 * _inset - 2,
                  decoration: BoxDecoration(
                    color: AppColors.lataoClaro,
                    borderRadius: BorderRadius.circular(_trackHeight / 2),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _inset),
              child: Row(
                children: [
                  _Segment(
                    label: 'Manual',
                    hint: 'Preencher o formulário',
                    selected: isManual,
                    duration: duration,
                    onTap: () => choose(AssistantEntryMode.manual),
                    iconBuilder: (color) =>
                        Icon(Icons.edit_note_rounded, size: 24, color: color),
                  ),
                  _Segment(
                    label: 'Timão',
                    hint: assistantLocked
                        ? 'Descrever em uma frase. Bloqueado no seu plano'
                        : 'Descrever em uma frase',
                    selected: !isManual,
                    duration: duration,
                    onTap: () => choose(AssistantEntryMode.assistant),
                    iconBuilder: (color) => TimaoIcon(color: color),
                    lock: assistantLocked,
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

class _Segment extends StatelessWidget {
  final String label;
  final String hint;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;
  final Widget Function(Color color) iconBuilder;
  final bool lock;

  const _Segment({
    required this.label,
    required this.hint,
    required this.selected,
    required this.duration,
    required this.onTap,
    required this.iconBuilder,
    this.lock = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.background : AppColors.cinza;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: '$label: $hint',
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: AssistantModeSwitch._segmentWidth,
            height: AssistantModeSwitch._hitHeight,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: duration,
                  builder: (_, value, _) => iconBuilder(value ?? color),
                ),
                if (lock)
                  const Positioned(right: 1, top: 5, child: _LockBadge()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cadeado pequeno sobre o lado do Timão quando o plano não o inclui.
class _LockBadge extends StatelessWidget {
  const _LockBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: AppColors.superficie,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lataoClaro, width: 1),
      ),
      child: const Icon(
        Icons.lock_rounded,
        size: 9,
        color: AppColors.lataoClaro,
      ),
    );
  }
}
