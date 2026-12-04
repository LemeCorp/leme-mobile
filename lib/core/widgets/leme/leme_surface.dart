import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../avatars/leme_avatars.dart';
import 'leme_glass.dart';

/// Card base do Leme: superfície grafite, raio 20, sem sombra. No iOS vira
/// um painel de Liquid Glass.
class LemeCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final BorderSide? border;
  final VoidCallback? onTap;

  const LemeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 20,
    this.color = AppColors.superficie,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    if (LiquidGlass.enabled) {
      return LemeGlass.rounded(
        radius: radius,
        border: border,
        style: color == AppColors.superficie
            ? LemeGlassStyle.panel
            : LemeGlassStyle(tint: LiquidGlass.adapt(color)),
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null ? content : InkWell(onTap: onTap, child: content),
        ),
      );
    }
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: border ?? BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// Lista agrupada num único card, com divisores entre as linhas.
class LemeGroup extends StatelessWidget {
  final List<Widget> children;
  final double radius;

  const LemeGroup({super.key, required this.children, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          children[i],
        ],
      ],
    );
    if (LiquidGlass.enabled) {
      return LemeGlass.rounded(
        radius: radius,
        child: Material(type: MaterialType.transparency, child: column),
      );
    }
    return Material(
      color: AppColors.superficie,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: column,
    );
  }
}

/// Ícone dentro de um quadrado arredondado (categorias, ativos, avisos).
class LemeIconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;
  final Color color;
  final Color background;

  const LemeIconBox({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 20,
    this.radius = 12,
    this.color = AppColors.lataoClaro,
    this.background = AppColors.elevado,
  });

  @override
  Widget build(BuildContext context) {
    final glassy = LiquidGlass.adapt(background);
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: glassy,
        shape: _boxShape(
          radius,
          outlined: LiquidGlass.enabled && glassy != background,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// Avatar do usuário num quadrado arredondado: a foto, o avatar ilustrado
/// escolhido no Perfil ou, sem nenhum dos dois, a inicial do nome.
class LemeAvatar extends StatelessWidget {
  final String name;
  final double size;
  final ImageProvider? image;

  /// Valor do campo `avatar` do usuário (ex.: `avatar:capitao`).
  final String? avatar;

  const LemeAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.image,
    this.avatar,
  });

  String get _initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final preset = image == null ? lemeAvatarPresetFor(avatar) : null;
    if (preset != null) {
      final shape = _boxShape(size * 0.32, outlined: LiquidGlass.enabled);
      return ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(color: preset.background, shape: shape),
          child: LemeAvatarArt(preset: preset, size: size),
        ),
      );
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(
          color: LiquidGlass.adapt(AppColors.elevado),
          shape: _boxShape(size * 0.32, outlined: LiquidGlass.enabled),
          image: image == null
              ? null
              : DecorationImage(image: image!, fit: BoxFit.cover),
        ),
        alignment: Alignment.center,
        child: image == null
            ? Text(
                _initial,
                style: TextStyle(
                  color: AppColors.lataoClaro,
                  fontSize: size * 0.39,
                  fontWeight: FontWeight.w600,
                ),
              )
            : null,
      ),
    );
  }
}

/// Quadrado arredondado; no iOS com cantos contínuos e contorno de vidro.
OutlinedBorder _boxShape(double radius, {bool outlined = false}) {
  final borderRadius = BorderRadius.circular(radius);
  if (!LiquidGlass.enabled) return RoundedRectangleBorder(borderRadius: borderRadius);
  return RoundedSuperellipseBorder(
    borderRadius: borderRadius,
    side: outlined
        ? const BorderSide(color: LiquidGlass.stroke, width: 0.8)
        : BorderSide.none,
  );
}
