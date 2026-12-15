import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('LemeChatBubble', () {
    testWidgets('usuário: texto puro, sem Markdown', (tester) async {
      await _pump(
        tester,
        const LemeChatBubble(text: 'Gastei **20** no café', isUser: true),
      );

      expect(find.text('Gastei **20** no café'), findsOneWidget);
    });

    testWidgets('assistente: renderiza Markdown', (tester) async {
      await _pump(
        tester,
        const LemeChatBubble(text: 'Você gastou **R\$ 100**', isUser: false),
      );

      // O negrito vira um trecho de texto próprio, sem os asteriscos.
      expect(find.textContaining('**'), findsNothing);
      expect(
        find.textContaining('R\$ 100', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('erro desenha o contorno de erro; sem erro não há contorno', (
      tester,
    ) async {
      final bordered = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).border != null,
      );

      await _pump(tester, const LemeChatBubble(text: 'Normal', isUser: false));
      expect(bordered, findsNothing);

      await _pump(
        tester,
        const LemeChatBubble(text: 'Falhou', isUser: false, isError: true),
      );
      expect(bordered, findsOneWidget);
    });

    testWidgets('speaker vira prefixo para o leitor de tela', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        const Column(
          children: [
            LemeChatBubble(text: 'Oi', isUser: true, speaker: 'Você'),
            LemeChatBubble(text: 'Olá!', isUser: false, speaker: 'Timão'),
          ],
        ),
      );

      expect(find.bySemanticsLabel('Você: Oi'), findsOneWidget);
      expect(find.bySemanticsLabel('Timão: Olá!'), findsOneWidget);
      handle.dispose();
    });
  });

  testWidgets('LemeChatTyping mostra o rótulo padrão e o personalizado', (
    tester,
  ) async {
    await _pump(tester, const LemeChatTyping());
    expect(find.text('Pensando…'), findsOneWidget);
    expect(find.byType(LemeLoader), findsOneWidget);

    await _pump(tester, const LemeChatTyping(label: 'Registrando…'));
    expect(find.text('Registrando…'), findsOneWidget);
  });

  group('LemeChatInputBar', () {
    late TextEditingController controller;
    late int sent;

    setUp(() {
      controller = TextEditingController();
      sent = 0;
    });

    tearDown(() => controller.dispose());

    Widget bar({
      bool sending = false,
      bool sendNeedsText = false,
      List<Widget> leading = const [],
      Widget? whenEmpty,
      int? maxLength,
    }) {
      return LemeChatInputBar(
        controller: controller,
        hintText: 'Escreva…',
        onSend: () => sent++,
        sending: sending,
        sendNeedsText: sendNeedsText,
        leading: leading,
        whenEmpty: whenEmpty,
        maxLength: maxLength,
      );
    }

    IconButton sendButton(WidgetTester tester) => tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded),
    );

    testWidgets('padrão (Analista): enviar ativo mesmo com o campo vazio', (
      tester,
    ) async {
      await _pump(tester, bar());

      expect(find.text('Escreva…'), findsOneWidget);
      expect(sendButton(tester).onPressed, isNotNull);

      await tester.tap(find.byTooltip('Enviar'));
      expect(sent, 1);
    });

    testWidgets('sending desliga o enviar', (tester) async {
      await _pump(tester, bar(sending: true));

      expect(sendButton(tester).onPressed, isNull);
    });

    testWidgets('sendNeedsText liga o enviar só com texto', (tester) async {
      await _pump(tester, bar(sendNeedsText: true));
      expect(sendButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(sendButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'oi');
      await tester.pump();
      expect(sendButton(tester).onPressed, isNotNull);
    });

    testWidgets('Enter no teclado chama onSend', (tester) async {
      await _pump(tester, bar());

      await tester.enterText(find.byType(TextField), 'oi');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      expect(sent, 1);
    });

    testWidgets('whenEmpty ocupa o lugar do enviar com o campo vazio', (
      tester,
    ) async {
      await _pump(
        tester,
        bar(sendNeedsText: true, whenEmpty: const Icon(Icons.mic_none_rounded)),
      );
      expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
      expect(find.byTooltip('Enviar'), findsNothing);

      await tester.enterText(find.byType(TextField), 'oi');
      await tester.pump();
      expect(find.byIcon(Icons.mic_none_rounded), findsNothing);
      expect(find.byTooltip('Enviar'), findsOneWidget);
    });

    testWidgets('leading aparece à esquerda do campo', (tester) async {
      await _pump(
        tester,
        bar(leading: const [Icon(Icons.add_photo_alternate_outlined)]),
      );

      final icon = tester.getCenter(
        find.byIcon(Icons.add_photo_alternate_outlined),
      );
      final field = tester.getCenter(find.byType(TextField));
      expect(icon.dx, lessThan(field.dx));
    });

    testWidgets('maxLength corta o texto', (tester) async {
      await _pump(tester, bar(maxLength: 10));

      await tester.enterText(find.byType(TextField), 'abcdefghijklmnop');
      expect(controller.text, 'abcdefghij');
    });
  });
}
