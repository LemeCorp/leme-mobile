import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Card base do Leme: superfície grafite, raio 20, sem sombra.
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
    return Material(
      color: AppColors.superficie,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
        ],
      ),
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// Inicial do nome do usuário (ou foto) num quadrado arredondado.
class LemeAvatar extends StatelessWidget {
  final String name;
  final double size;
  final ImageProvider? image;

  const LemeAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.image,
  });

  String get _initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.elevado,
          borderRadius: BorderRadius.circular(size * 0.32),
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
