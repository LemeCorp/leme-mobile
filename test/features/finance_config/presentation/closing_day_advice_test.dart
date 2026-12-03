import 'package:finance_app_mobile/features/cards/domain/entities/card.dart';
import 'package:finance_app_mobile/features/finance_config/presentation/closing_day_advice.dart';
import 'package:flutter_test/flutter_test.dart';

CreditCard card(int closingDay, {bool active = true}) => CreditCard(
      id: 'card-$closingDay',
      userId: 'user',
      nome: 'Cartão $closingDay',
      emissora: 'NUBANK',
      bandeira: 'MASTERCARD',
      finalNumero: '1234',
      nomeTitular: 'Titular',
      diaVencimento: 4,
      diaFechamento: closingDay,
      limiteDisponivel: 0,
      cor: '#000000',
      icone: 'credit_card',
      ativo: active,
    );

void main() {
  group('sameClosingDay', () {
    test('o mesmo dia e um dia de diferença contam como iguais', () {
      expect(sameClosingDay(27, 27), isTrue);
      expect(sameClosingDay(27, 28), isTrue);
      expect(sameClosingDay(28, 27), isTrue);
    });

    test('dois dias ou mais de diferença não', () {
      expect(sameClosingDay(5, 27), isFalse);
      expect(sameClosingDay(25, 27), isFalse);
    });

    test('a virada do mês conta (31 e 1)', () {
      expect(sameClosingDay(31, 1), isTrue);
      expect(sameClosingDay(1, 31), isTrue);
      expect(sameClosingDay(30, 1), isFalse);
    });
  });

  group('mismatchedClosingDays', () {
    test('o caso do bug: Fechamento 5 com o cartão fechando dia 27', () {
      expect(mismatchedClosingDays(5, [card(27)]), [27]);
    });

    test('não avisa quando o Fechamento bate com o do cartão', () {
      expect(mismatchedClosingDays(27, [card(27)]), isNull);
    });

    test('tolera o dia a mais ou a menos que o banco varia', () {
      expect(mismatchedClosingDays(27, [card(28)]), isNull);
    });

    test('sem cartões não há o que avisar', () {
      expect(mismatchedClosingDays(5, const []), isNull);
      expect(mismatchedClosingDays(null, const []), isNull);
    });

    test('ignora cartões inativos', () {
      expect(mismatchedClosingDays(5, [card(27, active: false)]), isNull);
      expect(mismatchedClosingDays(5, [card(27, active: false), card(5)]),
          isNull);
    });

    test('não avisa se algum dos cartões fecha no dia informado', () {
      expect(mismatchedClosingDays(5, [card(27), card(5)]), isNull);
    });

    test('vários cartões: devolve os dias em ordem e sem repetir', () {
      expect(
        mismatchedClosingDays(15, [card(27), card(10), card(27)]),
        [10, 27],
      );
    });

    test('campo vazio: sugere os dias dos cartões', () {
      expect(mismatchedClosingDays(null, [card(27)]), [27]);
    });

    test('dia fora de 1 a 31 fica por conta da validação do campo', () {
      expect(mismatchedClosingDays(0, [card(27)]), isNull);
      expect(mismatchedClosingDays(32, [card(27)]), isNull);
    });
  });
}
