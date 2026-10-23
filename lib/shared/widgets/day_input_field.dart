import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/widgets/leme/leme.dart';

class DayInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final VoidCallback? onChanged;

  const DayInputField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LemeTextField(
      label: label,
      controller: controller,
      hint: '1 a 31',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2),
      ],
      onChanged: onChanged == null ? null : (_) => onChanged!(),
      validator: validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Preencha este campo';
            }
            final day = int.tryParse(value);
            if (day == null || day < 1 || day > 31) {
              return 'Dia inválido (1-31)';
            }
            return null;
          },
    );
  }
}
