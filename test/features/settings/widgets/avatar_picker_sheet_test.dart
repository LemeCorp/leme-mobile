import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/settings/presentation/widgets/avatar_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre o seletor e devolve uma função que lê o que ele retornou.
Future<AvatarPick? Function()> _open(
  WidgetTester tester, {
  String? selected,
}) async {
  AvatarPick? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<AvatarPick>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AvatarPickerSheet(selected: selected),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return () => result;
}

void main() {
  testWidgets('mostra os 10 avatares', (tester) async {
    await _open(tester);

    for (final label in [
      'Capitão',
      'Marujo',
      'Caveira',
      'Papagaio',
      'Polvo',
      'Baleia',
      'Navio',
      'Farol',
      'Âncora',
      'Rosa dos ventos',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tocar num avatar devolve ele', (tester) async {
    final result = await _open(tester);

    await tester.tap(find.text('Farol'));
    await tester.pumpAndSettle();

    expect(result()?.preset?.value, 'avatar:farol');
  });

  testWidgets('marca o avatar atual como selecionado', (tester) async {
    await _open(tester, selected: 'avatar:baleia');

    expect(
      tester.getSemantics(find.bySemanticsLabel('Baleia')),
      isSemantics(isSelected: true, isButton: true, hasSelectedState: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Navio')),
      isSemantics(isSelected: false, isButton: true, hasSelectedState: true),
    );
  });

  testWidgets('sem avatar não oferece voltar para a inicial', (tester) async {
    await _open(tester);

    expect(find.text('Usar a inicial do nome'), findsNothing);
  });

  testWidgets('com avatar, "Usar a inicial do nome" devolve sem avatar', (
    tester,
  ) async {
    final result = await _open(tester, selected: 'avatar:baleia');

    await tester.tap(find.text('Usar a inicial do nome'));
    await tester.pumpAndSettle();

    expect(result(), isNotNull);
    expect(result()!.preset, isNull);
  });
}
