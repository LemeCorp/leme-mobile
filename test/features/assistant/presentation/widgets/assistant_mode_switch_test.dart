import 'dart:ui' show Tristate;

import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  theme: AppTheme.dark,
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: app!,
  ),
  home: Scaffold(body: Center(child: child)),
);

AssistantModeSwitch _switch({
  AssistantEntryMode selected = AssistantEntryMode.manual,
  bool locked = false,
  ValueChanged<AssistantEntryMode>? onChanged,
}) => AssistantModeSwitch(
  selected: selected,
  assistantLocked: locked,
  onChanged: onChanged ?? (_) {},
);

/// O lado (Alignment) em que a cápsula dourada está.
Alignment _thumbSide(WidgetTester tester) =>
    tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).alignment
        as Alignment;

void main() {
  group('AssistantModeSwitch', () {
    testWidgets('mostra o lápis (Manual) e o timão com estrelinhas (Timão)', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_switch()));

      expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
      expect(find.byType(TimaoIcon), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
    });

    testWidgets('a cápsula fica do lado da tela escolhida', (tester) async {
      await tester.pumpWidget(_host(_switch()));
      expect(_thumbSide(tester), Alignment.centerLeft);

      await tester.pumpWidget(
        _host(_switch(selected: AssistantEntryMode.assistant)),
      );
      await tester.pumpAndSettle();
      expect(_thumbSide(tester), Alignment.centerRight);
    });

    testWidgets('a cápsula desliza até o novo lado', (tester) async {
      await tester.pumpWidget(_host(_switch()));
      final start = tester.getCenter(find.byType(AnimatedAlign).first);

      await tester.pumpWidget(
        _host(_switch(selected: AssistantEntryMode.assistant)),
      );
      await tester.pump(const Duration(milliseconds: 60));
      final thumb = find.descendant(
        of: find.byType(AnimatedAlign),
        matching: find.byType(Container),
      );
      final midway = tester.getCenter(thumb).dx;
      await tester.pumpAndSettle();
      final end = tester.getCenter(thumb).dx;

      expect(start.dx, lessThan(end));
      expect(midway, lessThan(end));
    });

    testWidgets('um toque em cada lado avisa a tela escolhida', (tester) async {
      final changes = <AssistantEntryMode>[];
      await tester.pumpWidget(_host(_switch(onChanged: changes.add)));

      await tester.tap(find.byType(TimaoIcon));
      await tester.tap(find.byIcon(Icons.edit_note_rounded));

      expect(changes, [
        AssistantEntryMode.assistant,
        AssistantEntryMode.manual,
      ]);
    });

    testWidgets('o toque vale em toda a altura de 48', (tester) async {
      final changes = <AssistantEntryMode>[];
      await tester.pumpWidget(_host(_switch(onChanged: changes.add)));

      final center = tester.getCenter(find.byType(TimaoIcon));
      await tester.tapAt(center.translate(0, 22));

      expect(changes, [AssistantEntryMode.assistant]);
    });

    testWidgets(
      'bloqueado: cadeado no lado do Timão, que ainda recebe o toque',
      (tester) async {
        final changes = <AssistantEntryMode>[];
        await tester.pumpWidget(
          _host(_switch(locked: true, onChanged: changes.add)),
        );

        expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
        await tester.tap(find.byType(TimaoIcon));

        expect(changes, [AssistantEntryMode.assistant]);
      },
    );

    testWidgets('sem animações no sistema a cápsula não desliza', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_switch(), disableAnimations: true));
      await tester.pumpWidget(
        _host(
          _switch(selected: AssistantEntryMode.assistant),
          disableAnimations: true,
        ),
      );

      // Um quadro basta: não há transição a esperar.
      await tester.pump();
      final thumb = find.descendant(
        of: find.byType(AnimatedAlign),
        matching: find.byType(Container),
      );
      final box = tester.getRect(find.byType(AssistantModeSwitch));
      expect(tester.getCenter(thumb).dx, greaterThan(box.center.dx));
    });

    testWidgets('leitor de tela: grupo, opções, selecionada e bloqueio', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(_switch(locked: true)));

      expect(find.bySemanticsLabel('Como lançar a despesa'), findsOneWidget);
      final manual = tester.getSemantics(find.bySemanticsLabel('Manual'));
      expect(
        manual.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(manual.getSemanticsData().hint, 'Preencher o formulário');

      final timao = tester.getSemantics(find.bySemanticsLabel('Timão'));
      expect(
        timao.getSemanticsData().flagsCollection.isSelected,
        Tristate.isFalse,
      );
      expect(timao.getSemanticsData().hint, contains('Bloqueado no seu plano'));
      handle.dispose();
    });
  });

  group('TimaoIcon', () {
    testWidgets('ocupa o tamanho pedido e some para o leitor de tela', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(const TimaoIcon(color: AppColors.marfim, size: 32)),
      );

      expect(tester.getSize(find.byType(TimaoIcon)), const Size.square(32));
      expect(tester.getSemantics(find.byType(TimaoIcon)).label, isEmpty);
      handle.dispose();
    });
  });
}
