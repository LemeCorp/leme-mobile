import 'currency_input_formatter.dart';

/// Espaço não separável: "R$" e o número nunca quebram em linhas diferentes.
const _nbsp = '\u00A0';

String _brl(double value) => 'R\$$_nbsp${CurrencyInputFormatter.format(value.abs())}';

/// "R$ 1.234,56". Negativos usam o sinal de menos tipográfico: "− R$ 12,00".
String formatMoney(double value) =>
    value < 0 ? '−$_nbsp${_brl(value)}' : _brl(value);

/// Valor com sinal explícito, para variações: "+ R$ 10,00" / "− R$ 10,00".
String formatSignedMoney(double value) =>
    value < 0 ? '−$_nbsp${_brl(value)}' : '+$_nbsp${_brl(value)}';

/// Saída de dinheiro: "− R$ 412,35". Despesa negativa é crédito (estorno,
/// pagamento antecipado da fatura): "+ R$ 86,98".
String formatExpense(double value) =>
    value < 0 ? '+$_nbsp${_brl(value)}' : '−$_nbsp${_brl(value)}';

/// "6,91%" com casas configuráveis.
String formatPercent(double value, {int decimals = 0}) =>
    '${value.toStringAsFixed(decimals).replaceAll('.', ',')}%';

String _two(int n) => n.toString().padLeft(2, '0');

/// "12/10".
String formatDayMonth(DateTime date) => '${_two(date.day)}/${_two(date.month)}';

/// "12/10/2026".
String formatDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// "Hoje, 13/10/2026", "Ontem, 12/10/2026" ou só a data.
String formatRelativeDate(DateTime date) {
  final today = DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final diff = DateTime(today.year, today.month, today.day).difference(day).inDays;
  if (diff == 0) return 'Hoje, ${formatDate(date)}';
  if (diff == 1) return 'Ontem, ${formatDate(date)}';
  return formatDate(date);
}

/// Converte "2026-10-12" ou "2026-10-12T00:00:00Z" sem fuso, preservando o dia.
DateTime? parseApiDate(String value) {
  final clean = value.contains('T') ? value.split('T').first : value;
  final parts = clean.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

const monthNames = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];

const monthShortNames = [
  'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
  'jul', 'ago', 'set', 'out', 'nov', 'dez',
];

const monthInitials = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

/// Nome do mês (1–12), opcionalmente com a inicial maiúscula.
String monthName(int month, {bool capitalized = false}) {
  final name = monthNames[(month - 1).clamp(0, 11)];
  return capitalized ? '${name[0].toUpperCase()}${name.substring(1)}' : name;
}
