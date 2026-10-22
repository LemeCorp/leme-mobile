import 'package:flutter/material.dart';

/// Opção de seleção com valor da API, rótulo em português e ícone.
class ExpenseOption {
  final String value;
  final String label;
  final IconData icon;

  const ExpenseOption(this.value, this.label, this.icon);
}

const expenseCategories = <ExpenseOption>[
  ExpenseOption('FOOD', 'Alimentação', Icons.restaurant_outlined),
  ExpenseOption('HOUSING', 'Moradia', Icons.home_outlined),
  ExpenseOption('TRANSPORT', 'Transporte', Icons.directions_car_outlined),
  ExpenseOption('HEALTH', 'Saúde', Icons.favorite_border_rounded),
  ExpenseOption('EDUCATION', 'Educação', Icons.school_outlined),
  ExpenseOption('LEISURE', 'Lazer', Icons.local_activity_outlined),
  ExpenseOption('CLOTHING', 'Vestuário', Icons.checkroom_outlined),
  ExpenseOption('SERVICES', 'Serviços', Icons.handyman_outlined),
  ExpenseOption('TAXES', 'Impostos', Icons.receipt_outlined),
  ExpenseOption('INVESTMENTS', 'Investimentos', Icons.trending_up_rounded),
  ExpenseOption('OTHERS', 'Outros', Icons.more_horiz_rounded),
];

const paymentMethods = <ExpenseOption>[
  ExpenseOption('PIX', 'Pix', Icons.pix_outlined),
  ExpenseOption('DEBIT_CARD', 'Débito', Icons.payment_outlined),
  ExpenseOption('CREDIT_CARD', 'Crédito', Icons.credit_card_outlined),
  ExpenseOption('MONEY', 'Dinheiro', Icons.payments_outlined),
  ExpenseOption('TRANSFER', 'Transferência', Icons.swap_horiz_rounded),
  ExpenseOption('BOLETO', 'Boleto', Icons.receipt_long_outlined),
  ExpenseOption('OTHERS', 'Outros', Icons.more_horiz_rounded),
];

ExpenseOption categoryOption(String value) => expenseCategories.firstWhere(
      (c) => c.value == value,
      orElse: () => ExpenseOption(value, value, Icons.receipt_long_outlined),
    );

ExpenseOption paymentOption(String value) => paymentMethods.firstWhere(
      (p) => p.value == value,
      orElse: () => ExpenseOption(value, 'Outros', Icons.more_horiz_rounded),
    );
