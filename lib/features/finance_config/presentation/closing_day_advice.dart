import '../../cards/domain/entities/card.dart';

/// Se [a] e [b] são o mesmo dia de fechamento.
///
/// O banco fecha a fatura em dias que variam um pouco entre os meses (o
/// Nubank fecha 28/10 e 27/11), então um dia de diferença ainda conta como o
/// mesmo. A virada do mês também (dia 31 e dia 1).
bool sameClosingDay(int a, int b) {
  final diff = (a - b).abs();
  return diff <= 1 || diff >= 30;
}

/// Os dias de fechamento dos cartões ativos quando nenhum deles combina com o
/// "Fechamento" informado ([entered]), em ordem crescente e sem repetição.
///
/// Devolve null quando não há o que avisar: sem cartões ativos, com o dia
/// informado fora de 1 a 31 (o campo já reclama disso) ou com algum cartão
/// fechando no mesmo dia. Sem dia informado ([entered] nulo), devolve os dias
/// dos cartões, para sugerir um.
List<int>? mismatchedClosingDays(int? entered, Iterable<CreditCard> cards) {
  if (entered != null && (entered < 1 || entered > 31)) return null;

  final days = {
    for (final card in cards)
      if (card.ativo) card.diaFechamento,
  }.toList()
    ..sort();
  if (days.isEmpty) return null;

  if (entered != null && days.any((day) => sameClosingDay(entered, day))) {
    return null;
  }
  return days;
}
