import 'package:flutter/material.dart';

import 'liquid_glass.dart';

export 'liquid_glass.dart';

/// Paleta Leme — tema escuro (design "Leme — Marca e telas").
class AppColors {
  AppColors._();

  // Fundos e superfícies
  static const background = Color(0xFF0D0E0D); // Carvão — fundo das telas
  static const superficie = Color(0xFF171917); // Cards, campos
  static const elevado = Color(0xFF202320); // Sheets, menus, diálogos
  static const navegacao = Color(0xFF121412); // Barra de navegação inferior
  static const linha = Color(0xFF2C2F2C); // Bordas, trilhas de progresso
  static const divisor = Color(0xFF232623); // Divisores entre linhas de um card
  static const grafite = Color(0xFF3A3D39); // Barras inativas, alça das sheets
  static const scrim = Color(0x8C000000); // Véu atrás de sheets e diálogos

  // Marca
  static const latao = Color(0xFFB8893E); // Marca, destaques gráficos
  static const lataoClaro = Color(0xFFD6AE62); // Destaque, links, foco

  // Texto
  static const marfim = Color(0xFFEEEDE7); // Texto principal, botão primário
  static const textoSuave = Color(0xFFC9C8C1); // Rótulos de campos
  static const cinza = Color(0xFF9A9C95); // Texto secundário, ícones
  static const inativo = Color(0xFF8A8D86); // Itens inativos da navegação
  static const seta = Color(0xFF6F726B); // Chevrons de lista
  static const nevoa = Color(0xFF5B5F5A); // Estados desabilitados

  // Gráficos
  static const azul = Color(0xFF7FA7D9); // Série secundária
  static const realce = Color(0xFF8E8F88); // Barra de destaque neutra

  /// Séries categóricas, para gráficos com várias partes. A ordem é o que
  /// mantém fatias vizinhas distinguíveis para quem tem daltonismo: use na
  /// sequência, sem pular nem reordenar. Validada sobre [superficie], de 2 a 6
  /// fatias em círculo. Acima disso, agrupe o resto em [realce].
  static const series = <Color>[
    Color(0xFF3987E5), // Azul
    Color(0xFFD95926), // Laranja
    Color(0xFF199E70), // Água
    Color(0xFFC98500), // Amarelo
    Color(0xFFD55181), // Magenta
    Color(0xFF008300), // Verde
  ];

  // Semânticas
  static const success = Color(0xFF4CB97F); // Receita — entradas, positivo
  static const error = Color(0xFFE5705F); // Despesa — saídas, alerta
  static const warning = Color(0xFFE3A548);
}

/// Escala tipográfica Leme (Hanken Grotesk; algarismos já são tabulares).
class AppTextStyles {
  AppTextStyles._();

  static const display = TextStyle(
    color: AppColors.marfim,
    fontSize: 44,
    height: 1.05,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.3,
  );
  static const amount = TextStyle(
    color: AppColors.marfim,
    fontSize: 34,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
  );
  static const pageTitle = TextStyle(
    color: AppColors.marfim,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );
  static const sheetTitle = TextStyle(
    color: AppColors.marfim,
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );
  static const sectionTitle = TextStyle(
    color: AppColors.marfim,
    fontSize: 17,
    fontWeight: FontWeight.w600,
  );
  static const cardTitle = TextStyle(
    color: AppColors.marfim,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  static const rowTitle = TextStyle(
    color: AppColors.marfim,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  static const rowValue = TextStyle(
    color: AppColors.marfim,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    color: AppColors.cinza,
    fontSize: 15,
    height: 1.5,
  );
  static const label = TextStyle(
    color: AppColors.cinza,
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );
  static const caption = TextStyle(
    color: AppColors.cinza,
    fontSize: 12,
  );
  static const statLabel = TextStyle(
    color: AppColors.cinza,
    fontSize: 12,
  );
  static const statValue = TextStyle(
    color: AppColors.marfim,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
}

class AppTheme {
  AppTheme._();

  static const fontFamily = 'HankenGrotesk';

  /// Campos de texto: superfície nas telas, carvão (raio 14) dentro de sheets.
  static InputDecorationThemeData inputTheme({
    required Color fill,
    required double radius,
    Color borderColor = AppColors.linha,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: borderColor, width: 1),
    );
    return InputDecorationThemeData(
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.lataoClaro, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      labelStyle: const TextStyle(color: AppColors.textoSuave),
      hintStyle: const TextStyle(color: AppColors.cinza, fontSize: 16),
      prefixStyle: const TextStyle(color: AppColors.cinza, fontSize: 16),
      suffixStyle: const TextStyle(color: AppColors.cinza, fontSize: 16),
      errorStyle: const TextStyle(color: AppColors.error, fontSize: 12),
      prefixIconColor: AppColors.cinza,
      suffixIconColor: AppColors.cinza,
    );
  }

  static ThemeData get dark {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.lataoClaro,
      onPrimary: AppColors.background,
      primaryContainer: AppColors.elevado,
      onPrimaryContainer: AppColors.lataoClaro,
      secondary: AppColors.latao,
      onSecondary: AppColors.background,
      secondaryContainer: AppColors.linha,
      onSecondaryContainer: AppColors.marfim,
      surface: AppColors.superficie,
      onSurface: AppColors.marfim,
      onSurfaceVariant: AppColors.cinza,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.superficie,
      surfaceContainer: AppColors.superficie,
      surfaceContainerHigh: AppColors.elevado,
      surfaceContainerHighest: AppColors.elevado,
      surfaceTint: Colors.transparent,
      outline: AppColors.linha,
      outlineVariant: AppColors.divisor,
      error: AppColors.error,
      onError: AppColors.background,
      inverseSurface: AppColors.marfim,
      onInverseSurface: AppColors.background,
      inversePrimary: AppColors.latao,
      scrim: AppColors.scrim,
    );

    return ThemeData(
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.marfim,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.marfim,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: AppColors.marfim, size: 22),
        actionsIconTheme: IconThemeData(color: AppColors.marfim, size: 22),
        actionsPadding: EdgeInsets.only(right: 6),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Icons.arrow_back_rounded),
        closeButtonIconBuilder: (_) => const Icon(Icons.close_rounded),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.superficie,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.elevado,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.scrim,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.marfim,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.cinza,
          fontSize: 15,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.superficie,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: AppColors.scrim,
        showDragHandle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.elevado,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.linha),
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.marfim,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: AppColors.lataoClaro,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.elevado,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.marfim,
          fontSize: 15,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divisor,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: inputTheme(fill: AppColors.superficie, radius: 12),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.lataoClaro,
        selectionColor: AppColors.lataoClaro.withValues(alpha: 0.35),
        selectionHandleColor: AppColors.lataoClaro,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.marfim,
          foregroundColor: AppColors.background,
          disabledBackgroundColor: AppColors.linha,
          disabledForegroundColor: AppColors.cinza,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.marfim,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          side: const BorderSide(color: AppColors.grafite),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.lataoClaro,
          minimumSize: const Size(0, 44),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.marfim,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.background
              : AppColors.cinza,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.lataoClaro
              : AppColors.linha,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.lataoClaro
              : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.background),
        side: const BorderSide(color: AppColors.cinza, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.lataoClaro,
        linearTrackColor: AppColors.linha,
        circularTrackColor: Colors.transparent,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.elevado,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.elevado,
        headerForegroundColor: AppColors.marfim,
        dividerColor: AppColors.linha,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        todayBorder: const BorderSide(color: AppColors.lataoClaro),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(color: AppColors.marfim, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(color: AppColors.marfim, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(color: AppColors.marfim, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: AppColors.marfim, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColors.marfim),
        bodyMedium: TextStyle(color: AppColors.cinza),
        labelLarge: TextStyle(color: AppColors.marfim),
      ),
    );
  }

  /// Variante Liquid Glass (iOS): telas transparentes sobre o fundo ambiente,
  /// campos e menus translúcidos, botões em cápsula e cantos contínuos. Os
  /// painéis de vidro em si ficam em `LemeGlass`.
  static ThemeData get glass {
    final base = dark;
    const capsule = StadiumBorder();
    const rim = BorderSide(color: LiquidGlass.stroke);
    RoundedSuperellipseBorder rounded(double radius, {BorderSide side = BorderSide.none}) =>
        RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(radius),
          side: side,
        );

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: LiquidGlass.menu,
      colorScheme: base.colorScheme.copyWith(
        outline: LiquidGlass.stroke,
        outlineVariant: LiquidGlass.divider,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.iOS: LiquidGlassPageTransitionsBuilder()},
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
      ),
      cardTheme: base.cardTheme.copyWith(color: LiquidGlass.fill),
      dividerTheme: base.dividerTheme.copyWith(color: LiquidGlass.divider),
      inputDecorationTheme: inputTheme(
        fill: LiquidGlass.fill,
        radius: 12,
        borderColor: LiquidGlass.stroke,
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: LiquidGlass.menu,
        barrierColor: LiquidGlass.scrim,
        shape: rounded(24, side: rim),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: Colors.transparent,
        modalBarrierColor: LiquidGlass.scrim,
        elevation: 0,
        constraints: const BoxConstraints(maxWidth: 600),
      ),
      snackBarTheme: base.snackBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        shape: rounded(16),
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: LiquidGlass.menu,
        shape: rounded(14, side: rim),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: ShapeDecoration(
          color: LiquidGlass.menu,
          shape: rounded(8, side: rim),
        ),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.marfim,
          fontSize: 12,
        ),
      ),
      scrollbarTheme: const ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(LiquidGlass.handle),
        thickness: WidgetStatePropertyAll(6),
        radius: Radius.circular(8),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.marfim,
          disabledBackgroundColor: LiquidGlass.fillStrong,
          shape: capsule,
        ).merge(base.elevatedButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: LiquidGlass.fill,
          side: const BorderSide(color: LiquidGlass.handle, width: 0.8),
          shape: capsule,
        ).merge(base.outlinedButtonTheme.style),
      ),
      switchTheme: base.switchTheme.copyWith(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.lataoClaro
              : LiquidGlass.fillStrong,
        ),
      ),
      progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
        linearTrackColor: LiquidGlass.stroke,
      ),
      datePickerTheme: base.datePickerTheme.copyWith(
        backgroundColor: LiquidGlass.menu,
        headerBackgroundColor: Colors.transparent,
        dividerColor: LiquidGlass.stroke,
        shape: rounded(24, side: rim),
      ),
    );
  }
}
