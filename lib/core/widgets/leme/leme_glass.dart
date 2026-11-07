import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Receita de um painel de vidro: tinta de base, desfoque e saturação.
@immutable
class LemeGlassStyle {
  /// Cor sob o brilho; transparente deixa só o desfoque.
  final Color tint;
  final double blur;
  final double saturation;

  const LemeGlassStyle({
    this.tint = Colors.transparent,
    this.blur = 18,
    this.saturation = 1.6,
  });

  /// Cards e grupos no fluxo da tela.
  static const panel = LemeGlassStyle();

  /// Controles que flutuam sobre o conteúdo (navegação, botões, avisos).
  static const chrome = LemeGlassStyle(
    tint: LiquidGlass.chromeTint,
    blur: 24,
    saturation: 1.8,
  );

  /// Sheets e diálogos: mais densos para leitura de formulários.
  static const sheet = LemeGlassStyle(
    tint: LiquidGlass.sheetTint,
    blur: 32,
    saturation: 1.8,
  );
}

/// Painel de Liquid Glass: desfoca e satura o que está atrás, aplica um brilho
/// suave em diagonal e uma borda especular (clara no alto à esquerda e, mais
/// fraca, embaixo à direita), em cantos contínuos.
///
/// Vidro dentro de vidro não desfoca de novo: só recebe brilho e borda.
class LemeGlass extends StatelessWidget {
  final Widget child;
  final OutlinedBorder shape;
  final LemeGlassStyle style;

  /// Contorno de destaque desenhado sobre a borda (ex.: item selecionado).
  final BorderSide? border;

  /// Sombra para painéis que flutuam sobre o conteúdo.
  final bool shadow;

  const LemeGlass({
    super.key,
    required this.child,
    this.shape = const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(20)),
    ),
    this.style = LemeGlassStyle.panel,
    this.border,
    this.shadow = false,
  });

  /// Atalho para cantos arredondados contínuos.
  factory LemeGlass.rounded({
    Key? key,
    required Widget child,
    double radius = 20,
    LemeGlassStyle style = LemeGlassStyle.panel,
    BorderSide? border,
    bool shadow = false,
  }) {
    return LemeGlass(
      key: key,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(radius)),
      ),
      style: style,
      border: border,
      shadow: shadow,
      child: child,
    );
  }

  static bool _isNested(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LemeGlassScope>() != null;

  @override
  Widget build(BuildContext context) {
    final nested = _isNested(context);

    Widget content = CustomPaint(
      painter: _GlassFillPainter(shape: shape, tint: style.tint),
      foregroundPainter: _GlassRimPainter(shape: shape, accent: border),
      child: _LemeGlassScope(child: child),
    );

    if (!nested) {
      content = BackdropFilter(
        filter: LiquidGlass.filter(
          blur: style.blur,
          saturation: style.saturation,
        ),
        // Painéis no fluxo da tela não se sobrepõem: dividem um só desfoque
        // do fundo da página. Os flutuantes (com sombra) desfocam o conteúdo.
        backdropGroupKey: shadow ? null : BackdropGroup.of(context)?.backdropKey,
        child: content,
      );
    }

    content = _clip(content);

    if (shadow) {
      content = DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: const [
            BoxShadow(
              color: Color(0x47000000),
              blurRadius: 32,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: content,
      );
    }

    return content;
  }

  Widget _clip(Widget child) {
    final s = shape;
    if (s is RoundedSuperellipseBorder) {
      return ClipRSuperellipse(
        borderRadius: s.borderRadius.resolve(TextDirection.ltr),
        child: child,
      );
    }
    if (s is RoundedRectangleBorder) {
      return ClipRRect(
        borderRadius: s.borderRadius.resolve(TextDirection.ltr),
        child: child,
      );
    }
    if (s is CircleBorder) return ClipOval(child: child);
    return ClipPath(clipper: ShapeBorderClipper(shape: s), child: child);
  }
}

/// Marca que já existe um painel de vidro acima (evita desfoque aninhado).
class _LemeGlassScope extends InheritedWidget {
  const _LemeGlassScope({required super.child});

  @override
  bool updateShouldNotify(_LemeGlassScope oldWidget) => false;
}

class _GlassFillPainter extends CustomPainter {
  final ShapeBorder shape;
  final Color tint;

  _GlassFillPainter({required this.shape, required this.tint});

  static const _sheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x1CFFFFFF),
      Color(0x0AFFFFFF),
      Color(0x05FFFFFF),
      Color(0x0DFFFFFF),
    ],
    stops: [0, 0.35, 0.7, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect);
    if (tint.a > 0) canvas.drawPath(path, Paint()..color = tint);
    canvas.drawPath(path, Paint()..shader = _sheen.createShader(rect));
  }

  @override
  bool shouldRepaint(_GlassFillPainter old) =>
      old.shape != shape || old.tint != tint;
}

class _GlassRimPainter extends CustomPainter {
  final ShapeBorder shape;
  final BorderSide? accent;

  _GlassRimPainter({required this.shape, this.accent});

  static const _rim = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x73FFFFFF),
      Color(0x1AFFFFFF),
      Color(0x0AFFFFFF),
      Color(0x38FFFFFF),
    ],
    stops: [0, 0.28, 0.65, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rim = shape.getOuterPath(rect.deflate(0.5));
    canvas.drawPath(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = _rim.createShader(rect),
    );

    final side = accent;
    if (side != null && side.style != BorderStyle.none && side.width > 0) {
      final inset = side.width / 2;
      canvas.drawPath(
        shape.getOuterPath(rect.deflate(inset)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = side.width
          ..color = side.color,
      );
    }
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) =>
      old.shape != shape || old.accent != accent;
}
