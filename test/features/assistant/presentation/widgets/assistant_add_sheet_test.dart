import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_quota.dart';
import 'package:finance_app_mobile/features/assistant/domain/services/voice_input_service.dart';
import 'package:finance_app_mobile/features/assistant/domain/usecases/assistant_usecases.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/assistant_controller.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/voice_input_controller.dart';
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
  late FakeVoiceInputService voice;

  setUp(() {
    repository = FakeAssistantRepository();
    voice = FakeVoiceInputService();
    final cards = GetCardsUseCase(_FakeCardRepository());
    GetIt.instance
      ..registerSingleton<GetCardsUseCase>(cards)
      ..registerFactory<VoiceInputController>(() => VoiceInputController(voice))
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

  group('voz no Timão', () {
    Future<void> openChat(WidgetTester tester) async {
      await pumpSheet(tester, initialMode: AssistantEntryMode.assistant);
    }

    testWidgets('sem suporte no aparelho, o microfone não aparece', (
      tester,
    ) async {
      voice.isSupported = false;
      await openChat(tester);

      expect(find.byTooltip('Falar'), findsNothing);
    });

    testWidgets('falar: texto aparece no campo, parar mantém e não envia', (
      tester,
    ) async {
      await openChat(tester);

      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();
      expect(voice.starts, 1);
      expect(find.text('Ouvindo… fale agora'), findsOneWidget);

      voice.say('gastei vinte');
      voice.say('gastei vinte reais no mercado');
      await tester.pump();
      expect(find.text('gastei vinte reais no mercado'), findsOneWidget);
      expect(find.byTooltip('Parar de gravar'), findsOneWidget);

      await tester.tap(find.byTooltip('Parar de gravar'));
      await tester.pumpAndSettle();

      expect(voice.stops, 1);
      expect(find.text('gastei vinte reais no mercado'), findsOneWidget);
      expect(find.byTooltip('Enviar'), findsOneWidget);
      expect(repository.sent, isEmpty);
    });

    testWidgets('enviar o texto falado: manda uma vez e esconde o teclado', (
      tester,
    ) async {
      repository.replies.add(Right(reply('Anotado.')));
      await openChat(tester);
      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();
      voice.say('quanto gastei');
      await tester.pump();
      await tester.tap(find.byTooltip('Parar de gravar'));
      await tester.pumpAndSettle();

      await tester.showKeyboard(find.byType(TextField));
      await tester.tap(find.byTooltip('Enviar'));
      await tester.pumpAndSettle();

      expect(repository.sent.map((m) => m.message), ['quanto gastei']);
      expect(find.text('Anotado.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isFalse,
      );
    });

    testWidgets('mandar a mensagem enquanto ouve solta o microfone', (
      tester,
    ) async {
      repository.replies.add(Right(reply('Ok.')));
      await openChat(tester);
      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();
      voice.say('oi');
      await tester.pump();

      // Digitar por cima e mandar pelo teclado, ainda ouvindo.
      await tester.enterText(find.byType(TextField), 'Quanto gastei?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(voice.cancels, greaterThanOrEqualTo(1));
      expect(voice.listening, isFalse);
      expect(repository.sent.map((m) => m.message), ['Quanto gastei?']);
    });

    testWidgets('trocar para o formulário para de ouvir; o texto fica', (
      tester,
    ) async {
      await openChat(tester);
      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();
      voice.say('gastei vinte');
      await tester.pump();
      expect(voice.listening, isTrue);

      await tapManual(tester);

      expect(voice.listening, isFalse);
      expect(voice.cancels, greaterThanOrEqualTo(1));

      await tapTimao(tester);
      expect(find.text('Ouvindo… fale agora'), findsNothing);
      expect(find.text('gastei vinte'), findsOneWidget);
    });

    testWidgets('fechar a folha solta o microfone', (tester) async {
      await openChat(tester);
      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();
      expect(voice.listening, isTrue);

      await tester.pumpWidget(const SizedBox());

      expect(voice.listening, isFalse);
    });

    testWidgets('permissão negada: aviso e o chat segue livre', (tester) async {
      voice.startFailure = VoiceInputIssue.permissionDenied;
      await openChat(tester);

      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sem acesso ao microfone'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'oi');
      await tester.pump();
      expect(find.byTooltip('Enviar'), findsOneWidget);
    });

    testWidgets('negada de vez: atalho para as configurações', (tester) async {
      voice.startFailure = VoiceInputIssue.permissionPermanentlyDenied;
      await openChat(tester);

      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir configurações'));

      expect(voice.settingsOpened, 1);
    });

    testWidgets('terminar sozinho sem fala: "não ouvi nada"', (tester) async {
      await openChat(tester);
      await tester.tap(find.byTooltip('Falar'));
      await tester.pumpAndSettle();

      voice.finish();
      await tester.pump();

      expect(find.textContaining('Não ouvi nada'), findsOneWidget);
      expect(find.byTooltip('Falar'), findsOneWidget);
    });
  });
}
