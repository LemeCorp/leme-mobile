import 'dart:ui' show ColorFilter, ImageFilter;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Liquid Glass — o material translúcido da versão iOS.
///
/// No iOS cada página tem um fundo escuro com luzes ambientes; por cima dele
/// as telas são transparentes e as superfícies (cards, sheets, navegação)
/// viram painéis de vidro: desfocam e saturam o que está atrás, com brilho
/// especular na borda (veja `LemeGlass`).
///
/// Nas outras plataformas [enabled] é falso e nada muda.
abstract final class LiquidGlass {
  /// Liga o material de vidro (só no iOS).
  static bool get enabled =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  // Tintas do vidro (sempre translúcidas; o fundo aparece por trás).

  /// Base dos painéis flutuantes (navegação, botões, avisos).
  static const chromeTint = Color(0x8C141614);

  /// Base de sheets e diálogos: mais densa, para formulários legíveis.
  static const sheetTint = Color(0xD9161816);

  /// Menus e seletores que o Flutter não consegue desfocar (rotas próprias).
  static const menu = Color(0xF21E211E);

  /// Preenchimento leve sobre o vidro (chips, ícones, campos).
  static const fill = Color(0x12FFFFFF);

  /// Preenchimento de destaque (item selecionado, botão de vidro).
  static const fillStrong = Color(0x24FFFFFF);

  /// Poço rebaixado (trilha do segmentado, campos dentro de sheets).
  static const well = Color(0x38000000);

  /// Contorno fino do vidro.
  static const stroke = Color(0x1FFFFFFF);

  /// Divisores entre linhas sobre o vidro.
  static const divider = Color(0x14FFFFFF);

  /// Alça das sheets.
  static const handle = Color(0x40FFFFFF);

  /// Véu atrás de sheets e diálogos (mais leve: o vidro já separa as camadas).
  static const scrim = Color(0x66000000);

  /// Troca as cores sólidas de superfície do tema escuro pelas equivalentes
  /// de vidro. Fora do iOS (ou para outras cores) devolve [color].
  static Color adapt(Color color) {
    if (!enabled) return color;
    if (color == AppColors.background) return well;
    if (color == AppColors.superficie) return fill;
    if (color == AppColors.elevado) return fillStrong;
    if (color == AppColors.navegacao) return Colors.transparent;
    if (color == AppColors.linha) return stroke;
    if (color == AppColors.divisor) return divider;
    if (color == AppColors.grafite) return handle;
    return color;
  }

  /// Desfoque + saturação do que fica atrás do vidro.
  static ImageFilter filter({double blur = 20, double saturation = 1.6}) {
    return ImageFilter.compose(
      outer: ColorFilter.matrix(_saturationMatrix(saturation)),
      inner: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
    );
  }

  static List<double> _saturationMatrix(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - s;
    return <double>[
      r * i + s, g * i, b * i, 0, 0, //
      r * i, g * i + s, b * i, 0, 0, //
      r * i, g * i, b * i + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }
}

/// Fundo de cada página: carvão com luzes ambientes (latão e azul) que dão ao
/// vidro algo para refratar. Os painéis de vidro da página dividem um único
/// desfoque ([BackdropGroup]).
class LiquidGlassBackdrop extends StatelessWidget {
  final Widget child;

  const LiquidGlassBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: CustomPaint(painter: _AmbientPainter())),
        BackdropGroup(child: child),
      ],
    );
  }
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.background);

    void glow(Alignment center, double radius, Color color) {
      final gradient = RadialGradient(
        center: center,
        radius: radius,
        colors: [color, color.withValues(alpha: 0)],
      );
      canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    }

    glow(const Alignment(-0.9, -1.05), 0.95,
        AppColors.latao.withValues(alpha: 0.26));
    glow(const Alignment(1.1, -0.1), 0.8,
        AppColors.azul.withValues(alpha: 0.16));
    glow(const Alignment(-0.3, 1.2), 0.75,
        AppColors.success.withValues(alpha: 0.09));
  }

  @override
  bool shouldRepaint(_AmbientPainter oldDelegate) => false;
}

/// Transição nativa do iOS (inclusive o gesto de voltar), com o fundo
/// ambiente em cada página: as telas são transparentes e, sem ele, a página
/// de baixo apareceria durante o deslize.
class LiquidGlassPageTransitionsBuilder extends CupertinoPageTransitionsBuilder {
  const LiquidGlassPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return super.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      LiquidGlassBackdrop(child: child),
    );
  }
}
