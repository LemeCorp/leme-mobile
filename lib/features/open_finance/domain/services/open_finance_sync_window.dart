/// Período buscado no Pluggy: do fechamento de um mês ao fechamento do
/// seguinte, pelo dia do "Fechamento" das configurações financeiras. Com
/// fechamento 5, de 05/11 a 05/12; no dia 6 vira sozinho para 05/12 a 05/01.
abstract final class OpenFinanceSyncWindow {
  /// [closingDay] nulo (sem configuração financeira): o mês de [today].
  ///
  /// Se a última sincronização ([lastSyncAt]) foi antes do período, a busca
  /// começa nela, até um ciclo para trás: assim as compras da virada não se
  /// perdem quando o app fica fechado. A API não importa nada duas vezes.
  static ({DateTime from, DateTime to}) of({
    required DateTime today,
    int? closingDay,
    DateTime? lastSyncAt,
  }) {
    final day = _day(today);
    if (closingDay == null) {
      return (
        from: DateTime(day.year, day.month),
        to: DateTime(day.year, day.month + 1, 0),
      );
    }

    final close = closingDay.clamp(1, 31);
    DateTime closing(int year, int month) {
      final lastDay = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, close > lastDay ? lastDay : close);
    }

    final thisMonth = closing(day.year, day.month);
    var (from, to) = day.isAfter(thisMonth)
        ? (thisMonth, closing(day.year, day.month + 1))
        : (closing(day.year, day.month - 1), thisMonth);

    if (lastSyncAt != null) {
      final last = _day(lastSyncAt);
      final previous = closing(from.year, from.month - 1);
      if (last.isBefore(from)) from = last.isBefore(previous) ? previous : last;
    }
    return (from: from, to: to);
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
