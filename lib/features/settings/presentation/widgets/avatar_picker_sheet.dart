import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatars/leme_avatars.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Escolha feita no seletor: um avatar, ou nulo para voltar à inicial.
class AvatarPick {
  final LemeAvatarPreset? preset;

  const AvatarPick(this.preset);
}

/// Grade com os avatares do Leme. Tocar num avatar já fecha a sheet com ele.
class AvatarPickerSheet extends StatelessWidget {
  /// Valor atual do campo `avatar` (ex.: `avatar:capitao`).
  final String? selected;

  const AvatarPickerSheet({super.key, this.selected});

  static const _columns = 5;
  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) {
    final current = lemeAvatarPresetFor(selected);
    return LemeSheet(
      title: 'Escolha seu avatar',
      footer: current == null
          ? null
          : LemeSecondaryButton(
              label: 'Usar a inicial do nome',
              onPressed: () => Navigator.pop(context, const AvatarPick(null)),
            ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tile =
              (constraints.maxWidth - _spacing * (_columns - 1)) / _columns;
          return Wrap(
            spacing: _spacing,
            runSpacing: 16,
            children: [
              for (final preset in lemeAvatarPresets)
                _AvatarOption(
                  preset: preset,
                  width: tile,
                  selected: preset.id == current?.id,
                  onTap: () => Navigator.pop(context, AvatarPick(preset)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AvatarOption extends StatelessWidget {
  final LemeAvatarPreset preset;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  const _AvatarOption({
    required this.preset,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const ring = 3.0;
    const gap = 3.0;
    final avatarSize = width - 2 * (ring + gap);
    return Semantics(
      button: true,
      selected: selected,
      label: preset.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(width * 0.36),
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(gap),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(width * 0.36),
                  border: Border.all(
                    color: selected ? AppColors.lataoClaro : Colors.transparent,
                    width: ring,
                  ),
                ),
                child: LemeAvatar(
                  name: preset.label,
                  size: avatarSize,
                  avatar: preset.value,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                preset.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: selected ? AppColors.marfim : AppColors.cinza,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
