import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  home: Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: child),
  ),
);

LemeSheet _sheet() => const LemeSheet(
  title: 'Nova despesa',
  footer: Text('rodapé'),
  child: Text('conteúdo'),
);

void main() {
  group('LemeSheetEmbed', () {
    testWidgets('sem ele a sheet desenha título e botão de fechar', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_sheet()));

      expect(find.text('Nova despesa'), findsOneWidget);
      expect(find.byTooltip('Fechar'), findsOneWidget);
      expect(find.text('conteúdo'), findsOneWidget);
      expect(find.text('rodapé'), findsOneWidget);
    });

    testWidgets('dentro dele só sobram o conteúdo e o rodapé', (tester) async {
      await tester.pumpWidget(_host(LemeSheetEmbed(child: _sheet())));

      expect(find.text('Nova despesa'), findsNothing);
      expect(find.byTooltip('Fechar'), findsNothing);
      expect(find.text('conteúdo'), findsOneWidget);
      expect(find.text('rodapé'), findsOneWidget);
    });

    testWidgets('a moldura de fora continua completa', (tester) async {
      await tester.pumpWidget(
        _host(
          const LemeSheet(
            title: 'Moldura',
            child: LemeSheetEmbed(child: Text('miolo')),
          ),
        ),
      );

      expect(find.text('Moldura'), findsOneWidget);
      expect(find.byTooltip('Fechar'), findsOneWidget);
      expect(find.text('miolo'), findsOneWidget);
    });
  });
}
