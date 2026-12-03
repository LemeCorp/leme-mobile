import 'package:finance_app_mobile/features/cards/domain/entities/card.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/get_cards_usecase.dart';
import 'package:finance_app_mobile/features/finance_config/domain/entities/finance_config.dart';
import 'package:finance_app_mobile/features/finance_config/presentation/controllers/finance_config_controller.dart';
import 'package:finance_app_mobile/features/finance_config/presentation/pages/finance_config_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

/// Entrega a configuração depois da montagem, como a API faz.
class _FakeFinanceConfigController extends ChangeNotifier
    implements FinanceConfigController {
  _FakeFinanceConfigController(this._postpaid);

  final FinanceConfig _postpaid;

  @override
  FinanceConfigStatus status = FinanceConfigStatus.success;

  @override
  String? errorMessage;

  @override
  FinanceConfig? config;

  @override
  List<FinanceConfig> configs = [];

  @override
  FinanceConfig? get postpaidConfig => configs.firstOrNull;

  @override
  FinanceConfig? get prepaidConfig => null;

  @override
  Future<void> loadConfig() async {
    await Future<void>.value();
    configs = [_postpaid];
    notifyListeners();
  }

  @override
  Future<bool> updateConfig({
    required double monthlyIncome,
    required double spendingLimit,
    required double savingsGoal,
    required double emergencyFundGoal,
    String? type,
    double? cashBalance,
    int? salaryDay,
    int? paymentDay,
  }) async =>
      true;
}

class _FakeGetCards implements GetCardsUseCase {
  _FakeGetCards(this._cards);

  final List<CreditCard> _cards;

  @override
  Future<Either<String, List<CreditCard>>> execute() async => Right(_cards);
}

FinanceConfig postpaid({required int paymentDay}) => FinanceConfig(
      id: 'config',
      monthlyIncome: 6700,
      spendingLimit: 5000,
      savingsGoal: 1000,
      emergencyFundGoal: 0,
      type: 'POSPAID',
      salaryDay: 5,
      paymentDay: paymentDay,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

CreditCard card(int closingDay) => CreditCard(
      id: 'card',
      userId: 'user',
      nome: 'Nubank',
      emissora: 'NUBANK',
      bandeira: 'MASTERCARD',
      finalNumero: '1234',
      nomeTitular: 'Titular',
      diaVencimento: 4,
      diaFechamento: closingDay,
      limiteDisponivel: 0,
      cor: '#000000',
      icone: 'credit_card',
      ativo: true,
    );

void main() {
  const warning = 'Fechamento diferente do cartão';

  Future<void> openPage(
    WidgetTester tester, {
    required int paymentDay,
    List<CreditCard>? cards,
  }) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final getIt = GetIt.instance;
    getIt.registerSingleton<FinanceConfigController>(
      _FakeFinanceConfigController(postpaid(paymentDay: paymentDay)),
    );
    if (cards != null) {
      getIt.registerSingleton<GetCardsUseCase>(_FakeGetCards(cards));
    }
    addTearDown(getIt.reset);

    await tester.pumpWidget(const MaterialApp(home: FinanceConfigPage()));
    await tester.pumpAndSettle();
  }

  testWidgets('avisa quando o Fechamento (5) não bate com o do cartão (27)',
      (tester) async {
    await openPage(tester, paymentDay: 5, cards: [card(27)]);

    expect(find.text(warning), findsOneWidget);
    expect(
      find.textContaining('Seu cartão fecha no dia 27, mas aqui está o dia 5'),
      findsOneWidget,
    );
    expect(find.text('Usar dia 27'), findsOneWidget);
  });

  testWidgets('"Usar dia 27" preenche o campo e o aviso some', (tester) async {
    await openPage(tester, paymentDay: 5, cards: [card(27)]);

    await tester.tap(find.text('Usar dia 27'));
    await tester.pumpAndSettle();

    expect(find.text(warning), findsNothing);
    expect(find.widgetWithText(TextFormField, '27'), findsOneWidget);
  });

  testWidgets('não avisa quando o Fechamento bate com o do cartão',
      (tester) async {
    await openPage(tester, paymentDay: 27, cards: [card(27)]);

    expect(find.text(warning), findsNothing);
  });

  testWidgets('não avisa sem cartões', (tester) async {
    await openPage(tester, paymentDay: 5, cards: const []);

    expect(find.text(warning), findsNothing);
  });

  testWidgets('sem o caso de uso de cartões a tela abre normal sem o aviso',
      (tester) async {
    await openPage(tester, paymentDay: 5);

    expect(find.text('Fechamento'), findsOneWidget);
    expect(find.text(warning), findsNothing);
  });

  testWidgets('o aviso acompanha o que é digitado no campo', (tester) async {
    await openPage(tester, paymentDay: 5, cards: [card(27)]);
    expect(find.text(warning), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, '5').last, '27');
    await tester.pump();

    expect(find.text(warning), findsNothing);
  });
}
