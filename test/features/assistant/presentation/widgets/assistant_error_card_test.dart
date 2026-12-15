import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  AssistantErrorView error, {
  VoidCallback? onUseForm,
  VoidCallback? onSeePlans,
  VoidCallback? onRetry,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: AssistantErrorCard(
            error: error,
            onUseForm: onUseForm,
            onSeePlans: onSeePlans,
            onRetry: onRetry,
          ),
        ),
      ),
    ),
  );
}

void _noop() {}

void main() {
  group('cota esgotada', () {
    testWidgets('diz quanto usou e oferece formulário e planos', (
      tester,
    ) async {
      final calls = <String>[];
      await _pump(
        tester,
        const AssistantErrorView(
          AssistantErrorKind.quotaExceeded,
          used: 50,
          limit: 50,
        ),
        onUseForm: () => calls.add('formulario'),
        onSeePlans: () => calls.add('planos'),
      );

      expect(find.text('Você usou 50 de 50 mensagens do mês'), findsOneWidget);
      expect(find.text('Usar formulário'), findsOneWidget);
      expect(find.text('Ver planos'), findsOneWidget);

      await tester.tap(find.text('Usar formulário'));
      await tester.tap(find.text('Ver planos'));
      expect(calls, ['formulario', 'planos']);
    });

    testWidgets('sem números, usa o texto genérico', (tester) async {
      await _pump(
        tester,
        const AssistantErrorView(AssistantErrorKind.quotaExceeded),
        onUseForm: _noop,
      );

      expect(find.text('Você usou todas as mensagens do mês'), findsOneWidget);
    });

    testWidgets('callback nulo esconde o botão', (tester) async {
      await _pump(
        tester,
        const AssistantErrorView(
          AssistantErrorKind.quotaExceeded,
          used: 5,
          limit: 5,
        ),
        onUseForm: _noop,
      );

      expect(find.text('Usar formulário'), findsOneWidget);
      expect(find.text('Ver planos'), findsNothing);
    });
  });

  group('falha do agente', () {
    testWidgets(
      'indisponível: não gasta mensagem; formulário e tentar de novo',
      (tester) async {
        final calls = <String>[];
        await _pump(
          tester,
          const AssistantErrorView(AssistantErrorKind.unavailable),
          onUseForm: () => calls.add('formulario'),
          onRetry: () => calls.add('tentar'),
        );

        expect(find.text('O Timão não está disponível agora'), findsOneWidget);
        expect(find.textContaining('não gasta suas mensagens'), findsOneWidget);

        await tester.tap(find.text('Usar formulário'));
        await tester.tap(find.text('Tentar de novo'));
        expect(calls, ['formulario', 'tentar']);
      },
    );

    testWidgets('sem internet: oferece o formulário', (tester) async {
      await _pump(
        tester,
        const AssistantErrorView(AssistantErrorKind.offline),
        onUseForm: _noop,
      );

      expect(find.text('Sem conexão com a internet'), findsOneWidget);
      expect(find.text('Usar formulário'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsNothing);
    });

    testWidgets('erro genérico', (tester) async {
      await _pump(
        tester,
        const AssistantErrorView(AssistantErrorKind.generic),
        onUseForm: _noop,
        onRetry: _noop,
      );

      expect(find.text('Não consegui responder agora'), findsOneWidget);
      expect(find.text('Usar formulário'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  });

  group('limite por minuto', () {
    testWidgets('diz quantos segundos aguardar e não tem botões', (
      tester,
    ) async {
      await _pump(
        tester,
        const AssistantErrorView(
          AssistantErrorKind.rateLimited,
          retryAfterSeconds: 30,
        ),
        // Mesmo recebendo callbacks, o aviso não oferece saída: é só esperar.
        onUseForm: _noop,
        onSeePlans: _noop,
        onRetry: _noop,
      );

      expect(find.text('Muitas mensagens seguidas'), findsOneWidget);
      expect(find.text('Aguarde 30 segundos e envie de novo.'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets('um segundo e sem tempo informado', (tester) async {
      await _pump(
        tester,
        const AssistantErrorView(
          AssistantErrorKind.rateLimited,
          retryAfterSeconds: 1,
        ),
      );
      expect(find.text('Aguarde 1 segundo e envie de novo.'), findsOneWidget);

      await _pump(
        tester,
        const AssistantErrorView(AssistantErrorKind.rateLimited),
      );
      expect(find.text('Aguarde um instante e envie de novo.'), findsOneWidget);
    });
  });

  testWidgets('plano sem o Timão: Ver planos é a ação principal', (
    tester,
  ) async {
    final calls = <String>[];
    await _pump(
      tester,
      const AssistantErrorView(AssistantErrorKind.featureNotInPlan),
      onSeePlans: () => calls.add('planos'),
    );

    expect(find.text('O Timão não faz parte do seu plano'), findsOneWidget);
    expect(find.text('Usar formulário'), findsNothing);

    await tester.tap(find.text('Ver planos'));
    expect(calls, ['planos']);
  });

  testWidgets('botões têm altura mínima de toque de 48', (tester) async {
    await _pump(
      tester,
      const AssistantErrorView(
        AssistantErrorKind.quotaExceeded,
        used: 5,
        limit: 5,
      ),
      onUseForm: _noop,
      onSeePlans: _noop,
    );

    for (final label in ['Usar formulário', 'Ver planos']) {
      final size = tester.getSize(
        find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('o aviso é uma região viva para o leitor de tela', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      const AssistantErrorView(AssistantErrorKind.offline),
      onUseForm: _noop,
    );

    final semantics = tester.getSemantics(
      find.text('Sem conexão com a internet'),
    );
    expect(semantics.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });
}
