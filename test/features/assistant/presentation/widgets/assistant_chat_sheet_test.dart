import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/assistant/domain/services/voice_input_service.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_voice_notice.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _proposal = AssistantProposalItem(
  actionId: 'act-1',
  proposal: AssistantProposalView(
    draft: AssistantExpenseDraftView(
      description: 'Almoço',
      value: 35,
      category: 'FOOD',
      paymentMethod: 'PIX',
      date: '2020-03-10',
    ),
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  List<AssistantChatItem> items = const [],
  ValueChanged<String>? onSend,
  bool isThinking = false,
  AssistantQuotaView? quota,
  AssistantErrorView? error,
  TextEditingController? controller,
  VoidCallback? onSwitchToForm,
  VoidCallback? onSeePlans,
  VoidCallback? onRetry,
  ValueChanged<String>? onConfirm,
  ValueChanged<String>? onEdit,
  ValueChanged<String>? onCancel,
  bool showAttachButton = false,
  bool showMicButton = false,
  VoidCallback? onAttach,
  VoidCallback? onMic,
  bool isListening = false,
  VoiceInputIssue? voiceIssue,
  VoidCallback? onVoiceOpenSettings,
  VoidCallback? onVoiceDismiss,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: AssistantChatSheet(
          items: items,
          onSend: onSend ?? (_) {},
          isThinking: isThinking,
          quota: quota,
          error: error,
          controller: controller,
          onSwitchToForm: onSwitchToForm,
          onSeePlans: onSeePlans,
          onRetry: onRetry,
          onConfirm: onConfirm,
          onEdit: onEdit,
          onCancel: onCancel,
          showAttachButton: showAttachButton,
          showMicButton: showMicButton,
          onAttach: onAttach,
          onMic: onMic,
          isListening: isListening,
          voiceIssue: voiceIssue,
          onVoiceOpenSettings: onVoiceOpenSettings,
          onVoiceDismiss: onVoiceDismiss,
        ),
      ),
    ),
  );
}

IconButton _sendButton(WidgetTester tester) => tester.widget<IconButton>(
  find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded),
);

String _fieldText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  group('conversa', () {
    testWidgets('vazia: saudação, sugestões e campo', (tester) async {
      await _pump(tester);

      expect(find.text('Timão'), findsOneWidget);
      expect(find.textContaining('Sou o Timão'), findsOneWidget);
      expect(find.text('Experimente'), findsOneWidget);
      for (final suggestion in AssistantWelcome.defaultSuggestions) {
        expect(find.text(suggestion), findsOneWidget);
      }
      expect(find.text('Pergunte ou registre um gasto…'), findsOneWidget);
      expect(find.byTooltip('Fechar'), findsOneWidget);
    });

    testWidgets('mostra as mensagens e o cartão de despesa', (tester) async {
      await _pump(
        tester,
        items: const [
          AssistantMessageItem(
            id: 'm1',
            text: 'Gastei 35 no almoço',
            isUser: true,
          ),
          AssistantMessageItem(
            id: 'm2',
            text: 'Anotei! Confirme abaixo.',
            isUser: false,
          ),
          _proposal,
        ],
      );

      expect(find.text('Gastei 35 no almoço'), findsOneWidget);
      expect(
        find.textContaining('Anotei!', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Confira antes de salvar'), findsOneWidget);
      // Com conversa, a saudação some.
      expect(find.text('Experimente'), findsNothing);
    });

    testWidgets('mensagem de erro do Timão usa a bolha com contorno', (
      tester,
    ) async {
      await _pump(
        tester,
        items: const [
          AssistantMessageItem(
            id: 'm1',
            text: 'Não consegui entender.',
            isUser: false,
            isError: true,
          ),
        ],
      );

      expect(find.byType(LemeChatBubble), findsOneWidget);
      expect(
        tester.widget<LemeChatBubble>(find.byType(LemeChatBubble)).isError,
        isTrue,
      );
    });

    testWidgets('pensando: mostra "Pensando…" e desliga o enviar', (
      tester,
    ) async {
      final sent = <String>[];
      await _pump(
        tester,
        items: const [AssistantMessageItem(id: 'm1', text: 'oi', isUser: true)],
        isThinking: true,
        onSend: sent.add,
      );

      expect(find.text('Pensando…'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'outra');
      await tester.pump();
      expect(_sendButton(tester).onPressed, isNull);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      expect(sent, isEmpty);
    });
  });

  group('enviar', () {
    testWidgets('apara o texto, limpa o campo e chama onSend', (tester) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);

      await tester.enterText(find.byType(TextField), '  Gastei 20 no café  ');
      await tester.pump();
      await tester.tap(find.byTooltip('Enviar'));
      await tester.pump();

      expect(sent, ['Gastei 20 no café']);
      expect(_fieldText(tester), '');
    });

    testWidgets('campo vazio: enviar desligado', (tester) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);

      expect(_sendButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(_sendButton(tester).onPressed, isNull);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      expect(sent, isEmpty);
    });

    testWidgets('Enter no teclado também envia', (tester) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);

      await tester.enterText(find.byType(TextField), 'Quanto gastei?');
      await tester.testTextInput.receiveAction(TextInputAction.send);

      expect(sent, ['Quanto gastei?']);
    });

    testWidgets('limita a mensagem a 2000 caracteres', (tester) async {
      await _pump(tester);

      await tester.enterText(find.byType(TextField), 'a' * 2100);

      expect(_fieldText(tester).length, assistantMaxMessageLength);
    });

    testWidgets('usa o controller recebido', (tester) async {
      final controller = TextEditingController(text: 'rascunho');
      addTearDown(controller.dispose);
      final sent = <String>[];
      await _pump(tester, controller: controller, onSend: sent.add);

      await tester.tap(find.byTooltip('Enviar'));

      expect(sent, ['rascunho']);
      expect(controller.text, '');
    });

    testWidgets('sugestão só preenche o campo, não envia', (tester) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);

      await tester.tap(find.text('Quanto já gastei neste mês?'));
      await tester.pump();

      expect(_fieldText(tester), 'Quanto já gastei neste mês?');
      expect(sent, isEmpty);
      expect(_sendButton(tester).onPressed, isNotNull);
    });
  });

  group('contador de cota', () {
    testWidgets('mostra quantas mensagens restam', (tester) async {
      await _pump(tester, quota: const AssistantQuotaView(used: 12, limit: 50));

      expect(find.text('Restam 38 mensagens'), findsOneWidget);
    });

    testWidgets('singular e plural perto do fim', (tester) async {
      await _pump(tester, quota: const AssistantQuotaView(used: 49, limit: 50));
      expect(find.text('Resta 1 mensagem'), findsOneWidget);

      await _pump(tester, quota: const AssistantQuotaView(used: 48, limit: 50));
      expect(find.text('Restam 2 mensagens'), findsOneWidget);
    });

    testWidgets('ilimitada ou desconhecida: sem contador', (tester) async {
      await _pump(tester, quota: const AssistantQuotaView(used: 300));
      expect(find.textContaining('Rest'), findsNothing);

      await _pump(tester);
      expect(find.textContaining('Rest'), findsNothing);
    });

    testWidgets(
      'cota esgotada: aviso no lugar do campo, saída pelo formulário',
      (tester) async {
        var form = 0;
        var plans = 0;
        await _pump(
          tester,
          quota: const AssistantQuotaView(used: 50, limit: 50),
          onSwitchToForm: () => form++,
          onSeePlans: () => plans++,
        );

        expect(
          find.text('Você usou 50 de 50 mensagens do mês'),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Nenhuma mensagem restante'), findsNothing);

        await tester.tap(find.text('Usar formulário'));
        await tester.tap(find.text('Ver planos'));
        expect(form, 1);
        expect(plans, 1);
      },
    );

    testWidgets('erro de cota vindo da API também esconde o campo', (
      tester,
    ) async {
      await _pump(
        tester,
        quota: const AssistantQuotaView(used: 10, limit: 50),
        error: const AssistantErrorView(
          AssistantErrorKind.quotaExceeded,
          used: 50,
          limit: 50,
        ),
        onSwitchToForm: () {},
      );

      expect(find.text('Você usou 50 de 50 mensagens do mês'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      // O aviso já diz tudo: não repete o contador.
      expect(find.textContaining('Restam'), findsNothing);
    });
  });

  group('erros', () {
    testWidgets('falha do agente: aviso no fim e o campo continua', (
      tester,
    ) async {
      var form = 0;
      await _pump(
        tester,
        items: const [AssistantMessageItem(id: 'm1', text: 'oi', isUser: true)],
        error: const AssistantErrorView(AssistantErrorKind.unavailable),
        onSwitchToForm: () => form++,
        onRetry: () {},
      );

      expect(find.text('O Timão não está disponível agora'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await tester.tap(find.text('Usar formulário'));
      expect(form, 1);
    });

    testWidgets('limite por minuto: aviso e campo continua', (tester) async {
      await _pump(
        tester,
        error: const AssistantErrorView(
          AssistantErrorKind.rateLimited,
          retryAfterSeconds: 12,
        ),
      );

      expect(find.text('Aguarde 12 segundos e envie de novo.'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('plano sem o Timão: esconde o campo e sem saudação', (
      tester,
    ) async {
      await _pump(
        tester,
        error: const AssistantErrorView(AssistantErrorKind.featureNotInPlan),
        onSeePlans: () {},
      );

      expect(find.text('O Timão não faz parte do seu plano'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Experimente'), findsNothing);
    });
  });

  group('cabeçalho e cartão de despesa', () {
    testWidgets('botão "Usar formulário" só aparece com o callback', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byTooltip('Usar formulário'), findsNothing);

      var form = 0;
      await _pump(tester, onSwitchToForm: () => form++);
      await tester.tap(find.byTooltip('Usar formulário'));
      expect(form, 1);
    });

    testWidgets('botões do cartão devolvem o actionId', (tester) async {
      final calls = <String>[];
      await _pump(
        tester,
        items: const [_proposal],
        onConfirm: (id) => calls.add('confirmar:$id'),
        onEdit: (id) => calls.add('editar:$id'),
        onCancel: (id) => calls.add('cancelar:$id'),
      );

      await tester.tap(find.text('Confirmar'));
      await tester.tap(find.text('Editar'));
      await tester.tap(find.text('Cancelar'));

      expect(calls, ['confirmar:act-1', 'editar:act-1', 'cancelar:act-1']);
    });
  });

  group('fase 2: anexar imagem e microfone', () {
    testWidgets('escondidos por padrão', (tester) async {
      await _pump(tester);

      expect(find.byIcon(Icons.mic_none_rounded), findsNothing);
      expect(find.byIcon(Icons.add_photo_alternate_outlined), findsNothing);
    });

    testWidgets('visíveis e desligados sem callback', (tester) async {
      await _pump(tester, showAttachButton: true, showMicButton: true);

      expect(find.byTooltip('Anexar imagem (em breve)'), findsOneWidget);
      expect(find.byTooltip('Falar (em breve)'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.mic_none_rounded),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(
                IconButton,
                Icons.add_photo_alternate_outlined,
              ),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('ligados com callback; o microfone cede lugar ao enviar', (
      tester,
    ) async {
      final calls = <String>[];
      await _pump(
        tester,
        showAttachButton: true,
        showMicButton: true,
        onAttach: () => calls.add('anexar'),
        onMic: () => calls.add('mic'),
      );

      await tester.tap(find.byTooltip('Anexar imagem'));
      await tester.tap(find.byTooltip('Falar'));
      expect(calls, ['anexar', 'mic']);

      await tester.enterText(find.byType(TextField), 'oi');
      await tester.pump();
      expect(find.byIcon(Icons.mic_none_rounded), findsNothing);
      expect(find.byTooltip('Enviar'), findsOneWidget);
    });

    testWidgets('gravando: o microfone vira "parar"', (tester) async {
      await _pump(tester, showMicButton: true, onMic: () {}, isListening: true);

      expect(find.byTooltip('Parar de gravar'), findsOneWidget);
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    });
  });

  group('teclado some ao enviar', () {
    bool hasFocus(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus;

    testWidgets('botão enviar: o campo perde o foco e a conversa fica', (
      tester,
    ) async {
      await _pump(
        tester,
        items: const [
          AssistantMessageItem(id: 'm1', text: 'Oi, Timão', isUser: true),
        ],
      );
      await tester.showKeyboard(find.byType(TextField));
      expect(hasFocus(tester), isTrue);
      await tester.enterText(find.byType(TextField), 'Quanto gastei?');
      await tester.pump();

      await tester.tap(find.byTooltip('Enviar'));
      await tester.pump();

      expect(hasFocus(tester), isFalse);
      expect(find.text('Oi, Timão'), findsOneWidget);
      expect(find.byType(AssistantChatSheet), findsOneWidget);
    });

    testWidgets('tecla enviar do teclado: o campo perde o foco', (
      tester,
    ) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);
      await tester.showKeyboard(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Quanto gastei?');

      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(sent, ['Quanto gastei?']);
      expect(hasFocus(tester), isFalse);
    });

    testWidgets('sugestão preenche o campo e só envia pelo botão', (
      tester,
    ) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);

      await tester.tap(find.text('Quanto já gastei neste mês?'));
      await tester.pump();
      await tester.tap(find.byTooltip('Enviar'));
      await tester.pump();

      expect(sent, ['Quanto já gastei neste mês?']);
      expect(hasFocus(tester), isFalse);
    });

    testWidgets('mensagem vazia não envia nada', (tester) async {
      final sent = <String>[];
      await _pump(tester, onSend: sent.add);
      await tester.showKeyboard(find.byType(TextField));

      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(sent, isEmpty);
    });

    testWidgets('a conversa desce até a última mensagem ao enviar', (
      tester,
    ) async {
      final items = [
        for (var i = 0; i < 40; i++)
          AssistantMessageItem(
            id: 'm$i',
            text: 'Mensagem $i',
            isUser: i.isEven,
          ),
      ];
      await _pump(tester, items: items);
      await tester.enterText(find.byType(TextField), 'Quanto gastei?');
      await tester.pump();

      await tester.tap(find.byTooltip('Enviar'));
      await tester.pumpAndSettle();

      expect(find.text('Mensagem 39'), findsOneWidget);
    });
  });

  group('microfone', () {
    testWidgets('aparece só com o campo vazio', (tester) async {
      await _pump(tester, showMicButton: true, onMic: () {});
      expect(find.byTooltip('Falar'), findsOneWidget);
      expect(find.byTooltip('Enviar'), findsNothing);

      await tester.enterText(find.byType(TextField), 'oi');
      await tester.pump();
      expect(find.byTooltip('Falar'), findsNothing);
      expect(find.byTooltip('Enviar'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.byTooltip('Falar'), findsOneWidget);
    });

    testWidgets('com o Timão pensando fica desligado', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        showMicButton: true,
        onMic: () => taps++,
        isThinking: true,
      );

      await tester.tap(find.byTooltip('Falar'), warnIfMissed: false);

      expect(taps, 0);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.mic_none_rounded),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('sem o botão ligado (aparelho sem voz), não aparece', (
      tester,
    ) async {
      await _pump(tester, onMic: () {});

      expect(find.byTooltip('Falar'), findsNothing);
      expect(find.byTooltip('Enviar'), findsOneWidget);
    });

    testWidgets('ouvindo: dica "Ouvindo…" e "parar" no lugar do enviar', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller: controller,
        showMicButton: true,
        onMic: () {},
        isListening: true,
      );

      expect(find.text('Ouvindo… fale agora'), findsOneWidget);
      expect(find.text('Pergunte ou registre um gasto…'), findsNothing);

      // A frase vai aparecendo no campo e o "parar" continua no lugar.
      controller.text = 'gastei vinte reais';
      await tester.pump();

      expect(find.byTooltip('Parar de gravar'), findsOneWidget);
      expect(find.byTooltip('Enviar'), findsNothing);
    });

    testWidgets('parou de ouvir com texto: o texto fica e o enviar volta', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'gastei vinte reais');
      addTearDown(controller.dispose);
      final sent = <String>[];
      await _pump(
        tester,
        controller: controller,
        showMicButton: true,
        onMic: () {},
        onSend: sent.add,
      );

      expect(controller.text, 'gastei vinte reais');
      expect(find.byTooltip('Enviar'), findsOneWidget);
      // Nunca envia sozinho.
      expect(sent, isEmpty);
    });

    testWidgets('aviso: texto claro, sem botão de configurações', (
      tester,
    ) async {
      var dismissed = 0;
      await _pump(
        tester,
        showMicButton: true,
        onMic: () {},
        voiceIssue: VoiceInputIssue.noSpeech,
        onVoiceDismiss: () => dismissed++,
      );

      expect(
        find.text(
          'Não ouvi nada. Toque no microfone e tente de novo, ou digite sua mensagem.',
        ),
        findsOneWidget,
      );
      expect(find.text('Abrir configurações'), findsNothing);

      await tester.tap(find.byTooltip('Fechar aviso'));
      expect(dismissed, 1);
    });

    testWidgets('negado de vez: "Abrir configurações" aparece e funciona', (
      tester,
    ) async {
      var opened = 0;
      await _pump(
        tester,
        showMicButton: true,
        onMic: () {},
        voiceIssue: VoiceInputIssue.permissionPermanentlyDenied,
        onVoiceOpenSettings: () => opened++,
        onVoiceDismiss: () {},
      );

      await tester.tap(find.text('Abrir configurações'));

      expect(opened, 1);
    });

    testWidgets('cada motivo tem uma mensagem em português', (tester) async {
      for (final issue in VoiceInputIssue.values) {
        expect(AssistantVoiceNotice.messageOf(issue), isNotEmpty);
      }
    });

    testWidgets('o chat nunca trava: dá para digitar com aviso na tela', (
      tester,
    ) async {
      await _pump(
        tester,
        showMicButton: true,
        onMic: () {},
        voiceIssue: VoiceInputIssue.unavailable,
        onVoiceDismiss: () {},
      );

      await tester.enterText(find.byType(TextField), 'Quanto gastei?');
      await tester.pump();

      expect(_sendButton(tester).onPressed, isNotNull);
    });
  });

  testWidgets(
    'leitor de tela: bolhas identificam quem fala e o campo tem nome',
    (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        items: const [
          AssistantMessageItem(id: 'm1', text: 'Quanto gastei?', isUser: true),
          AssistantMessageItem(
            id: 'm2',
            text: 'Você gastou R\$ 100.',
            isUser: false,
          ),
        ],
      );

      expect(find.bySemanticsLabel('Você: Quanto gastei?'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Timão: Você gastou R\$ 100.'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Mensagem para o Timão'), findsOneWidget);
      handle.dispose();
    },
  );
}
