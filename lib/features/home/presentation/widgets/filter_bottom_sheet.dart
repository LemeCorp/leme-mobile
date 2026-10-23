import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/widgets/leme/leme.dart';

class FilterBottomSheet extends StatefulWidget {
  final int selectedMonth;
  final int selectedYear;
  final String? selectedCategory;
  final String? selectedPaymentMethod;

  const FilterBottomSheet({
    super.key,
    required this.selectedMonth,
    required this.selectedYear,
    this.selectedCategory,
    this.selectedPaymentMethod,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late int _month;
  late int _year;
  String? _category;
  String? _paymentMethod;

  @override
  void initState() {
    super.initState();
    _month = widget.selectedMonth;
    _year = widget.selectedYear;
    _category = widget.selectedCategory;
    _paymentMethod = widget.selectedPaymentMethod;
  }

  void _clearFilters() {
    setState(() {
      _month = DateTime.now().month;
      _year = DateTime.now().year;
      _category = null;
      _paymentMethod = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    final years = List.generate(5, (i) => currentYear - i);

    return LemeSheet(
      title: 'Filtros',
      actions: [
        TextButton(onPressed: _clearFilters, child: const Text('Limpar')),
      ],
      footer: LemePrimaryButton(
        label: 'Aplicar filtros',
        onPressed: () => Navigator.pop(
          context,
          FilterResult(
            month: _month,
            year: _year,
            category: _category,
            paymentMethod: _paymentMethod,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemeChipGroup(
            label: 'Mês',
            chips: [
              for (var month = 1; month <= 12; month++)
                LemeChoiceChip(
                  label: monthName(month, capitalized: true).substring(0, 3),
                  selected: month == _month,
                  onTap: () => setState(() => _month = month),
                ),
            ],
          ),
          const SizedBox(height: 20),
          LemeChipGroup(
            label: 'Ano',
            chips: [
              for (final year in years)
                LemeChoiceChip(
                  label: '$year',
                  selected: year == _year,
                  onTap: () => setState(() => _year = year),
                ),
            ],
          ),
          const SizedBox(height: 20),
          LemeChipGroup(
            label: 'Categoria',
            chips: [
              for (final category in expenseCategories)
                LemeChoiceChip(
                  label: category.label,
                  icon: category.icon,
                  selected: category.value == _category,
                  onTap: () => setState(() {
                    _category = _category == category.value ? null : category.value;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          LemeChipGroup(
            label: 'Forma de pagamento',
            chips: [
              for (final method in paymentMethods)
                LemeChoiceChip(
                  label: method.label,
                  icon: method.icon,
                  selected: method.value == _paymentMethod,
                  onTap: () => setState(() {
                    _paymentMethod =
                        _paymentMethod == method.value ? null : method.value;
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class FilterResult {
  final int month;
  final int year;
  final String? category;
  final String? paymentMethod;

  const FilterResult({
    required this.month,
    required this.year,
    this.category,
    this.paymentMethod,
  });
}
