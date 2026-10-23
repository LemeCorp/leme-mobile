import 'package:flutter/material.dart';

import '../../core/widgets/leme/leme.dart';

class MoneyInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final VoidCallback? onChanged;
  final bool readOnly;

  const MoneyInputField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.onChanged,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return LemeTextField.money(
      label: label,
      controller: controller,
      hint: 'Ex: 3.000,00',
      readOnly: readOnly,
      onChanged: onChanged == null ? null : (_) => onChanged!(),
      validator: validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Preencha este campo';
            }
            return null;
          },
    );
  }
}
