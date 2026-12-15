import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_quota.dart';
import 'package:finance_app_mobile/features/assistant/domain/usecases/assistant_usecases.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/assistant_controller.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_add_sheet.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:finance_app_mobile/features/cards/domain/entities/card.dart';
import 'package:finance_app_mobile/features/cards/domain/repositories/card_repository.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/get_cards_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../../assistant_fakes.dart';

class _FakeCardRepository extends Fake implements CardRepository {
  @override
  Future<Either<String, List<CreditCard>>> getCards() async => const Right([]);
}

const _chatHint = 'Pergunte ou registre um gasto…';

void main() {
  late FakeAssistantRepository repository;

  setUp(() {
    repository = FakeAssistantRepository();
    final cards = GetCardsUseCase(_FakeCardRepository());
    GetIt.instance
      ..registerSingleton<GetCardsUseCase>(cards)
      ..registerFactory<AssistantController>(
        () => AssistantController(
          SendAssistantMessageUseCase(repository),
          ConfirmAssistantActionUseCase(repository),
          CancelAssistantActionUseCase(repository),
          GetAssistantQuotaUseCase(repository),
          cards,
        ),
      );
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpSheet(
    WidgetTester tester, {
    AssistantEntryMode initialMode = AssistantEntryMode.manual,
    bool locked = false,
    Future<bool> Function(AssistantEntryMode mode)? ensureAccess,
    ValueChanged<AssistantEntryMode>? onModeChanged,
    VoidCallback? onExpenseCreated,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AssistantAddSheet(
              initialMode: initialMode,
              assistantLocked: locked,
              ensureAccess: ensureAccess,
              onModeChanged: onModeChanged,
              onExpenseCreated: onExpenseCreated ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapTimao(WidgetTester tester) async {
    await tester.tap(find.byType(TimaoIcon));
    await tester.pumpAndSettle();
  }

  Future<void> tapManual(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.edit_note_rounded));
    await tester.pumpAndSettle();
  }

  group('AssistantAddSheet', () {
    testWidgets('abre no formulário por padrão, sem tocar no Timão', (
      tester,
    ) async {
      await pumpSheet(tester);

      expect(find.text('Nova despesa'), findsOneWidget);
      expect(find.text('Valor'), findsOneWidget);
      expect(find.text('Descrição'), findsOneWidget);
      expect(find.byType(AssistantModeSwitch), findsOneWidget);
      expect(find.text('Adicionar despesa'), findsOneWidget);
      expect(find.text(_chatHint), findsNothing);
      // O Timão nem foi montado: não consultou a cota.
      expect(repository.quotaCalls, 0);
    });

    testWidgets('abre direto na conversa quando a última escolha foi o Timão', (
      tester,
    ) async {
      await pumpSheet(tester, initialMode: AssistantEntryMode.assistant);

      expect(find.text('Timão'), findsOneWidget);
      expect(find.text(_chatHint), findsOneWidget);
      expect(find.text('Valor'), findsNothing);
      expect(repository.quotaCalls, 1);
    });

    testWidgets('virar a chave troca o miolo e avisa a escolha', (
      tester,
    ) async {
      final changes = <AssistantEntryMode>[];
      await pumpSheet(tester, onModeChanged: changes.add);

      await tapTimao(tester);

      expect(find.text('Timão'), findsOneWidget);
      expect(find.text('Nova despesa'), findsNothing);
      expect(find.text(_chatHint), findsOneWidget);
      expect(find.text('Valor'), findsNothing);
      expect(changes, [AssistantEntryMode.assistant]);

      await tapManual(tester);

      expect(find.text('Nova despesa'), findsOneWidget);
      expect(find.text('Valor'), findsOneWidget);
      expect(find.text(_chatHint), findsNothing);
      expect(changes, [
        AssistantEntryMode.assistant,
        AssistantEntryMode.manual,
      ]);
    });

    testWidgets('a moldura é uma só: um título, uma alça e um fechar', (
      tester,
    ) async {
      await pumpSheet(tester);
      await tapTimao(tester);

      expect(find.byTooltip('Fechar'), findsOneWidget);
      expect(find.byType(AssistantModeSwitch), findsOneWidget);
    });

    testWidgets('ir e voltar não perde o que foi digitado nem a conversa', (
      tester,
    ) async {
      repository.replies.add(Right(reply('Você gastou R\$ 100.')));
      await pumpSheet(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ex.: Padaria'),
        'Mercado',
      );
      await tapTimao(tester);
      await tester.enterText(find.byType(TextField), 'Quanto gastei?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.text('Você gastou R\$ 100.'), findsOneWidget);

      await tapManual(tester);
      expect(find.text('Mercado'), findsOneWidget);

      await tapTimao(tester);
      expect(find.text('Quanto gastei?'), findsOneWidget);
      expect(find.text('Você gastou R\$ 100.'), findsOneWidget);
      // Voltar ao Timão não conta de novo nem consulta a cota outra vez.
      expect(repository.quotaCalls, 1);
      expect(repository.sent, hasLength(1));
    });

    testWidgets('plano sem o Timão: cadeado, e o convite barra a troca', (
      tester,
    ) async {
      final asked = <AssistantEntryMode>[];
      final changes = <AssistantEntryMode>[];
      var allow = false;
      await pumpSheet(
        tester,
        locked: true,
        ensureAccess: (mode) async {
          asked.add(mode);
          return allow;
        },
        onModeChanged: changes.add,
      );
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);

      await tapTimao(tester);

      expect(asked, [AssistantEntryMode.assistant]);
      expect(changes, isEmpty);
      expect(find.text('Nova despesa'), findsOneWidget);
      expect(find.text(_chatHint), findsNothing);
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);

      // O usuário assinou: o convite devolve true e a conversa abre.
      allow = true;
      await tapTimao(tester);

      expect(changes, [AssistantEntryMode.assistant]);
      expect(find.text(_chatHint), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
    });

    testWidgets('"Usar formulário" do aviso volta ao formulário', (
      tester,
    ) async {
      repository.quotaResult = const Right(
        AssistantQuota(used: 30, limit: 30, remaining: 0),
      );
      await pumpSheet(tester, initialMode: AssistantEntryMode.assistant);
      expect(find.textContaining('Você usou 30 de 30'), findsOneWidget);

      await tester.tap(find.text('Usar formulário'));
      await tester.pumpAndSettle();

      expect(find.text('Nova despesa'), findsOneWidget);
      expect(find.text('Valor'), findsOneWidget);
    });

    testWidgets('toques repetidos enquanto confere o plano contam uma vez', (
      tester,
    ) async {
      var asked = 0;
      await pumpSheet(
        tester,
        ensureAccess: (mode) async {
          asked++;
          return true;
        },
      );

      await tester.tap(find.byType(TimaoIcon));
      await tester.tap(find.byType(TimaoIcon));
      await tester.pumpAndSettle();

      expect(asked, 1);
      expect(find.text(_chatHint), findsOneWidget);
    });

    testWidgets('trocar tira o foco do campo do formulário', (tester) async {
      await pumpSheet(tester);
      // O formulário nasce com o primeiro campo em foco (teclado aberto).
      final formField = find.byType(EditableText, skipOffstage: false).first;
      expect(tester.widget<EditableText>(formField).focusNode.hasFocus, isTrue);

      await tapTimao(tester);

      expect(
        tester.widget<EditableText>(formField).focusNode.hasFocus,
        isFalse,
      );
    });
  });
}
