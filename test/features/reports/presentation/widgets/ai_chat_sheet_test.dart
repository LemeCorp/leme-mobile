import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/reports/domain/repositories/reports_repository.dart';
import 'package:finance_app_mobile/features/reports/presentation/controllers/reports_controller.dart';
import 'package:finance_app_mobile/features/reports/presentation/widgets/ai_chat_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

/// Só o que o chat do Timão Analista usa do controller.
class _FakeReportsController extends Fake implements ReportsController {
  String? reply = 'Você gastou **R\$ 100,00** em alimentação.';
  final messages = <String>[];

  @override
  bool aiBlockedByPlan = false;

  @override
  Future<String?> generateAi({
    required String message,
    required bool includeReportsData,
  }) async {
    messages.add(message);
    return reply;
  }
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: const Scaffold(body: AiChatSheet()),
    ),
  );
}

void main() {
  late _FakeReportsController controller;

  setUp(() {
    controller = _FakeReportsController();
    GetIt.instance.registerSingleton<ReportsController>(controller);
  });

  tearDown(() => GetIt.instance.reset());

  testWidgets('abre com a saudação e o interruptor de relatórios', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.textContaining('Sou o Timão, seu assistente'), findsOneWidget);
    expect(find.text('Usar meus relatórios'), findsOneWidget);
    expect(find.text('Pergunte sobre seus gastos…'), findsOneWidget);
    expect(find.byTooltip('Enviar'), findsOneWidget);
    expect(find.byTooltip('Fechar'), findsOneWidget);
  });

  testWidgets('envia a pergunta, mostra o carregando e a resposta', (
    tester,
  ) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextField), 'Quanto gastei?');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();

    expect(controller.messages, ['Quanto gastei?']);
    expect(find.text('Quanto gastei?'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.textContaining('em alimentação'), findsOneWidget);
    expect(find.text('Pensando…'), findsNothing);
    // O campo é limpo depois de enviar.
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testWidgets('sem resposta mostra a mensagem de erro padrão', (tester) async {
    controller.reply = null;
    await _pump(tester);

    await tester.enterText(find.byType(TextField), 'Oi');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Não consegui responder agora. Tente novamente.'),
      findsOneWidget,
    );
  });

  testWidgets('plano sem a IA mostra o convite padrão de plano', (
    tester,
  ) async {
    controller
      ..reply = null
      ..aiBlockedByPlan = true;
    await _pump(tester);

    await tester.enterText(find.byType(TextField), 'Oi');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text(aiFeatureNotInPlanMessage), findsOneWidget);
    expect(find.textContaining('Não consegui responder'), findsNothing);
  });

  testWidgets('mensagem vazia não é enviada', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();

    expect(controller.messages, isEmpty);
  });
}
