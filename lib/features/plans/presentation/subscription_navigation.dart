import 'package:flutter/material.dart';

import '../../../core/formatters/display_formatters.dart';
import '../../../routes/app_routes.dart';

/// "R$ 9,90/mês".
String monthlyPrice(double price) => '${formatMoney(price)}/mês';

/// "10/2026".
String formatMonthYear(DateTime date) =>
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Mesmo dia no mês seguinte (31/01 -> 28 ou 29/02), como no gateway.
DateTime addOneMonth(DateTime date) {
  final lastDay = DateTime(date.year, date.month + 2, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;
  return DateTime(date.year, date.month + 1, day);
}

bool _isBase(Route<dynamic> route) =>
    route.settings.name == AppRoutes.settings ||
    route.settings.name == AppRoutes.home ||
    route.isFirst;

/// Abre "Minha assinatura" tirando da pilha as telas do fluxo de pagamento.
void openMySubscription(BuildContext context) {
  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.mySubscription, _isBase);
}

/// Fecha o fluxo e volta para o início do app.
void backToHome(BuildContext context) {
  Navigator.popUntil(
    context,
    (route) => route.settings.name == AppRoutes.home || route.isFirst,
  );
}
