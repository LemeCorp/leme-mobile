import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_glass.dart';
import 'leme_surface.dart';

/// Abre uma sheet do Leme ocupando só a altura necessária.
Future<T?> showLemeSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}

/// Faz as [LemeSheet] abaixo dele desenharem só o miolo (conteúdo e rodapé),
/// sem alça, título, fundo nem folga do teclado. Quem o usa desenha uma única
/// moldura e troca o miolo por dentro, sem fechar e abrir outra sheet (como o
/// "+" que alterna Manual | Timão). O rodapé perde a folga de baixo: a
/// moldura já a dá.
class LemeSheetEmbed extends InheritedWidget {
  const LemeSheetEmbed({super.key, required super.child});

  static bool isActive(BuildContext context) =>
      context.getInheritedWidgetOfExactType<LemeSheetEmbed>() != null;

  @override
  bool updateShouldNotify(LemeSheetEmbed oldWidget) => false;
}

/// Estrutura das sheets: alça, título com botão de fechar, conteúdo rolável e
/// rodapé fixo (botão principal). Campos internos usam fundo carvão. No iOS
/// a sheet flutua afastada das bordas, em vidro.
class LemeSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? footer;
  final List<Widget> actions;
  final bool scrollable;
  final EdgeInsetsGeometry contentPadding;

  static const _glassMargin = 10.0;

  const LemeSheet({
    super.key,
    this.title,
    required this.child,
    this.footer,
    this.actions = const [],
    this.scrollable = true,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 4, 20, 8),
  });

  @override
  Widget build(BuildContext context) {
    if (LemeSheetEmbed.isActive(context)) return _buildEmbedded();

    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final glass = LiquidGlass.enabled;
    // A sheet de vidro flutua [_glassMargin] acima da borda: desconta essa
    // margem da área do indicador de início.
    final safe = keyboard > 0 ? 0.0 : media.padding.bottom;
    final bottomSafe = glass ? math.max(0.0, safe - _glassMargin) : safe;
    final base = Theme.of(context);

    final body = Padding(padding: contentPadding, child: child);

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: LiquidGlass.adapt(AppColors.grafite),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!, style: AppTextStyles.sheetTitle),
                  ),
                ),
                ...actions,
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textoSuave,
                    size: 22,
                  ),
                ),
              ],
            ),
          )
        else
          const SizedBox(height: 12),
        if (scrollable)
          Flexible(child: SingleChildScrollView(child: body))
        else
          Flexible(child: body),
        if (footer != null)
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomSafe),
            child: footer,
          )
        else
          SizedBox(height: 12 + bottomSafe),
      ],
    );

    final Widget surface;
    if (glass) {
      surface = LemeGlass.rounded(
        radius: 28,
        style: LemeGlassStyle.sheet,
        shadow: true,
        child: Material(type: MaterialType.transparency, child: column),
      );
    } else {
      surface = Material(
        color: AppColors.superficie,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: column,
      );
    }

    return Theme(
      data: base.copyWith(
        inputDecorationTheme: AppTheme.inputTheme(
          fill: LiquidGlass.adapt(AppColors.background),
          radius: 14,
          borderColor: LiquidGlass.adapt(AppColors.linha),
        ),
      ),
      child: Padding(
        padding: glass
            ? EdgeInsets.fromLTRB(
                _glassMargin, 0, _glassMargin, _glassMargin + keyboard)
            : EdgeInsets.only(bottom: keyboard),
        child: surface,
      ),
    );
  }

  /// Miolo sem moldura (veja [LemeSheetEmbed]).
  Widget _buildEmbedded() {
    final body = Padding(padding: contentPadding, child: child);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scrollable)
          Flexible(child: SingleChildScrollView(child: body))
        else
          Flexible(child: body),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: footer,
          ),
      ],
    );
  }
}

/// Ação de um menu em sheet ("Editar", "Excluir").
class LemeSheetAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const LemeSheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });
}

/// Menu de ações em sheet. A ação roda depois que a sheet fecha.
Future<void> showLemeActions(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<LemeSheetAction> actions,
}) async {
  final chosen = await showLemeSheet<LemeSheetAction>(
    context,
    builder: (sheetContext) => LemeSheet(
      title: title,
      contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(subtitle, style: AppTextStyles.body),
            ),
          LemeGroup(
            children: [
              for (final action in actions)
                InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(action),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          action.icon,
                          size: 22,
                          color: action.destructive
                              ? AppColors.error
                              : AppColors.lataoClaro,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            action.label,
                            style: AppTextStyles.rowTitle.copyWith(
                              color: action.destructive
                                  ? AppColors.error
                                  : AppColors.marfim,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
  chosen?.onTap();
}
