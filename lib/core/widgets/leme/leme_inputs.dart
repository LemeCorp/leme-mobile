import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../formatters/currency_input_formatter.dart';
import '../../theme/app_theme.dart';

/// Rótulo acima do campo, no padrão do Leme (o leitor de tela ouve o rótulo
/// junto do campo, não duas vezes).
class LemeLabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  final String? helper;

  const LemeLabeledField({
    super.key,
    required this.label,
    required this.child,
    this.helper,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Text(label, style: AppTextStyles.label)),
        const SizedBox(height: 6),
        Semantics(label: label, child: child),
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: AppTextStyles.caption),
        ],
      ],
    );
  }
}

/// Campo de texto com rótulo acima.
class LemeTextField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final IconData? prefixIcon;
  final String? prefixLabel;
  final String? prefixText;
  final String? suffixText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final bool readOnly;
  final bool autofocus;
  final int maxLines;
  final int? maxLength;
  final VoidCallback? onTap;
  final Iterable<String>? autofillHints;

  const LemeTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.prefixIcon,
    this.prefixLabel,
    this.prefixText,
    this.suffixText,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    this.onTap,
    this.autofillHints,
  });

  /// Campo de dinheiro com máscara "1.234,56" e prefixo "R$".
  factory LemeTextField.money({
    Key? key,
    required String label,
    required TextEditingController controller,
    String hint = '0,00',
    String? helper,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    TextInputAction? textInputAction,
    bool readOnly = false,
  }) {
    return LemeTextField(
      key: key,
      label: label,
      controller: controller,
      hint: hint,
      helper: helper,
      prefixLabel: 'R\$',
      keyboardType: TextInputType.number,
      inputFormatters: const [CurrencyInputFormatter()],
      validator: validator,
      onChanged: onChanged,
      textInputAction: textInputAction,
      readOnly: readOnly,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LemeLabeledField(
      label: label,
      helper: helper,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        obscureText: obscureText,
        readOnly: readOnly,
        autofocus: autofocus,
        maxLines: obscureText ? 1 : maxLines,
        maxLength: maxLength,
        onTap: onTap,
        autofillHints: autofillHints,
        style: const TextStyle(color: AppColors.marfim, fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          prefixText: prefixText,
          suffixText: suffixText,
          prefixIcon: prefixIcon != null
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                  child: Icon(prefixIcon, size: 20),
                )
              : prefixLabel != null
                  // Sempre visível (o prefixText some com o campo vazio).
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(start: 16, end: 6),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          prefixLabel!,
                          style: const TextStyle(color: AppColors.cinza, fontSize: 16),
                        ),
                      ),
                    )
                  : null,
          prefixIconConstraints: prefixLabel != null && prefixIcon == null
              ? const BoxConstraints(minHeight: 52)
              : const BoxConstraints(minWidth: 48, minHeight: 52),
          suffixIcon: suffix,
          suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 52),
        ),
      ),
    );
  }
}

/// Campo de valor em destaque (40/700), usado no topo dos formulários.
class LemeAmountField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool autofocus;
  final String? Function(String?)? validator;

  const LemeAmountField({
    super.key,
    required this.label,
    required this.controller,
    this.autofocus = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.marfim,
      fontSize: 40,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.2,
    );
    return LemeLabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        autofocus: autofocus,
        keyboardType: TextInputType.number,
        inputFormatters: const [CurrencyInputFormatter()],
        validator: validator,
        style: style,
        decoration: InputDecoration(
          filled: false,
          isDense: true,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          prefixIcon: const Padding(
            padding: EdgeInsetsDirectional.only(end: 10),
            child: Text('R\$', style: style),
          ),
          prefixIconConstraints: const BoxConstraints(),
          hintText: '0,00',
          hintStyle: style.copyWith(color: AppColors.nevoa),
        ),
      ),
    );
  }
}

/// Lista suspensa com rótulo acima.
class LemeDropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final IconData? prefixIcon;
  final String? Function(T?)? validator;

  const LemeDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.prefixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return LemeLabeledField(
      label: label,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        items: items,
        onChanged: onChanged,
        validator: validator,
        isExpanded: true,
        dropdownColor: LiquidGlass.enabled ? LiquidGlass.menu : AppColors.elevado,
        borderRadius: BorderRadius.circular(14),
        menuMaxHeight: 360,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.cinza),
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          color: AppColors.marfim,
          fontSize: 16,
        ),
        hint: hint == null ? null : Text(hint!),
        decoration: InputDecoration(
          prefixIcon: prefixIcon == null
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                  child: Icon(prefixIcon, size: 20),
                ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 52),
        ),
      ),
    );
  }
}

/// Campo de data que abre o seletor ao tocar.
class LemeDateField extends StatelessWidget {
  final String label;
  final String text;
  final VoidCallback onTap;
  final String? helper;

  const LemeDateField({
    super.key,
    required this.label,
    required this.text,
    required this.onTap,
    this.helper,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).inputDecorationTheme;
    final radius = theme.enabledBorder is OutlineInputBorder
        ? (theme.enabledBorder! as OutlineInputBorder).borderRadius
        : BorderRadius.circular(12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Text(label, style: AppTextStyles.label)),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: '$label: $text',
          excludeSemantics: true,
          child: Material(
            color: theme.fillColor ?? AppColors.superficie,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: LiquidGlass.adapt(AppColors.linha)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 52,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Icon(Icons.calendar_today_outlined,
                        size: 18, color: AppColors.cinza),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        text,
                        style: const TextStyle(
                          color: AppColors.marfim,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.cinza),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: AppTextStyles.caption),
        ],
      ],
    );
  }
}

class LemeSegment<T> {
  final T value;
  final String label;

  const LemeSegment(this.value, this.label);
}

/// Controle segmentado (Dia/Semana, Pix/Débito/Crédito…).
class LemeSegmented<T> extends StatelessWidget {
  final List<LemeSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool compact;
  final bool scrollable;
  final Color background;
  final String? semanticLabel;

  const LemeSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.compact = false,
    this.scrollable = false,
    this.background = AppColors.background,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final itemHeight = compact ? 30.0 : 40.0;
    final itemRadius = compact ? 8.0 : 10.0;
    // No iOS: trilha rebaixada e seleção em cápsula de vidro.
    final glass = LiquidGlass.enabled;

    Widget item(LemeSegment<T> segment) {
      final isSelected = segment.value == selected;
      final itemShape = glass
          ? StadiumBorder(
              side: isSelected
                  ? const BorderSide(color: LiquidGlass.handle, width: 0.8)
                  : BorderSide.none,
            )
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(itemRadius));
      return Semantics(
        button: true,
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: isSelected
              ? (glass ? LiquidGlass.fillStrong : AppColors.linha)
              : Colors.transparent,
          shape: itemShape,
          child: InkWell(
            customBorder: itemShape,
            onTap: () => onChanged(segment.value),
            child: Container(
              height: itemHeight,
              constraints: BoxConstraints(minWidth: compact ? 0 : 72),
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : (scrollable ? 14 : 8),
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  segment.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected ? AppColors.marfim : AppColors.cinza,
                    fontSize: compact ? 13 : 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final Widget content;
    if (scrollable) {
      content = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              item(segments[i]),
            ],
          ],
        ),
      );
    } else if (compact) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final s in segments) item(s)],
      );
    } else {
      content = Row(
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: item(segments[i])),
          ],
        ],
      );
    }

    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: EdgeInsets.all(compact ? 3 : 4),
        decoration: glass
            ? ShapeDecoration(
                color: LiquidGlass.adapt(background),
                shape: const StadiumBorder(
                  side: BorderSide(color: LiquidGlass.divider, width: 0.8),
                ),
              )
            : BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(compact ? 10 : 14),
              ),
        child: content,
      ),
    );
  }
}

/// Chip de escolha (categoria, filtro). Selecionado = marfim.
class LemeChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const LemeChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.background : AppColors.textoSuave;
    final glass = LiquidGlass.enabled;
    final side = selected
        ? BorderSide.none
        : BorderSide(color: LiquidGlass.adapt(AppColors.linha));
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? AppColors.marfim
            : (glass ? LiquidGlass.fill : Colors.transparent),
        shape: glass
            ? StadiumBorder(side: side)
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: side,
              ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grupo de chips com legenda (fieldset).
class LemeChipGroup extends StatelessWidget {
  final String label;
  final List<Widget> chips;

  const LemeChipGroup({super.key, required this.label, required this.chips});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Text(label, style: AppTextStyles.label)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );
  }
}

/// Linha com título, descrição e interruptor.
class LemeSwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  const LemeSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: AppColors.lataoClaro),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: AppTextStyles.rowTitle),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
