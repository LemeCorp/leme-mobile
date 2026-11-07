import 'package:flutter/material.dart';

import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

class MonthlyIncomeBottomSheet extends StatefulWidget {
  final double initialValue;
  final ValueChanged<double>? onChanged;

  const MonthlyIncomeBottomSheet({
    super.key,
    required this.initialValue,
    this.onChanged,
  });

  @override
  State<MonthlyIncomeBottomSheet> createState() =>
      _MonthlyIncomeBottomSheetState();
}

class _MonthlyIncomeBottomSheetState extends State<MonthlyIncomeBottomSheet> {
  late String _digits;
  bool _isFirstInput = true;

  @override
  void initState() {
    super.initState();
    final cents = (widget.initialValue * 100).round();
    _digits = cents > 0 ? cents.toString() : '0';
  }

  double get _currentValue {
    final cents = int.tryParse(_digits) ?? 0;
    return cents / 100;
  }

  void _notifyChange() {
    widget.onChanged?.call(_currentValue);
  }

  void _onDigitPressed(String digit) {
    setState(() {
      if (_isFirstInput) {
        _isFirstInput = false;
        if (digit == '0' || digit == '00') {
          _digits = '0';
        } else {
          _digits = digit;
        }
      } else {
        if (_digits == '0') {
          if (digit == '0' || digit == '00') return;
          _digits = digit;
        } else {
          if (_digits.length >= 11) return;
          _digits += digit;
        }
      }
    });
    _notifyChange();
  }

  void _onBackspace() {
    setState(() {
      _isFirstInput = false;
      if (_digits.length > 1) {
        _digits = _digits.substring(0, _digits.length - 1);
      } else {
        _digits = '0';
      }
    });
    _notifyChange();
  }

  void _onClear() {
    setState(() {
      _isFirstInput = false;
      _digits = '0';
    });
    _notifyChange();
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Renda mensal',
      footer: LemePrimaryButton(
        label: 'Confirmar renda',
        onPressed: () => Navigator.pop(context, _currentValue),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'R\$ ${CurrencyInputFormatter.format(_currentValue)}',
                style: AppTextStyles.display.copyWith(fontSize: 40),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text('Quanto entra por mês, já descontado', style: AppTextStyles.caption),
          const SizedBox(height: 20),
          _buildKeypad(),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    Widget row(List<Widget> keys) => Row(
          children: [
            for (var i = 0; i < keys.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: keys[i]),
            ],
          ],
        );

    return Column(
      children: [
        row([_digit('1'), _digit('2'), _digit('3')]),
        const SizedBox(height: 10),
        row([_digit('4'), _digit('5'), _digit('6')]),
        const SizedBox(height: 10),
        row([_digit('7'), _digit('8'), _digit('9')]),
        const SizedBox(height: 10),
        row([
          _key(
            onTap: _onClear,
            semanticLabel: 'Limpar',
            child: const Text(
              'C',
              style: TextStyle(
                color: AppColors.lataoClaro,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _digit('0'),
          _key(
            onTap: _onBackspace,
            semanticLabel: 'Apagar',
            child: const Icon(Icons.backspace_outlined, color: AppColors.textoSuave, size: 22),
          ),
        ]),
      ],
    );
  }

  Widget _digit(String text) {
    return _key(
      onTap: () => _onDigitPressed(text),
      semanticLabel: text,
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.marfim,
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _key({
    required VoidCallback onTap,
    required String semanticLabel,
    required Widget child,
  }) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: LiquidGlass.adapt(AppColors.background),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(height: 56, child: Center(child: child)),
        ),
      ),
    );
  }
}
