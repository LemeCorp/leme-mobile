import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/avatars/leme_avatars.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  group('catálogo de avatares', () {
    test('tem 10 avatares com ids e nomes únicos', () {
      expect(lemeAvatarPresets, hasLength(10));
      expect(lemeAvatarPresets.map((p) => p.id).toSet(), hasLength(10));
      expect(lemeAvatarPresets.map((p) => p.label).toSet(), hasLength(10));
    });

    test('o valor gravado na API é avatar:<id> e volta para o mesmo', () {
      for (final preset in lemeAvatarPresets) {
        expect(preset.value, 'avatar:${preset.id}');
        expect(lemeAvatarPresetFor(preset.value), same(preset));
      }
    });

    test('valores desconhecidos não viram avatar', () {
      expect(lemeAvatarPresetFor(null), isNull);
      expect(lemeAvatarPresetFor(''), isNull);
      expect(lemeAvatarPresetFor('capitao'), isNull);
      expect(lemeAvatarPresetFor('avatar:sereia'), isNull);
      expect(lemeAvatarPresetFor('https://cdn.leme.com/foto.png'), isNull);
    });
  });

  group('LemeAvatar', () {
    testWidgets('com avatar do catálogo desenha a ilustração', (tester) async {
      await _pump(
        tester,
        const LemeAvatar(name: 'Ana', avatar: 'avatar:capitao'),
      );

      expect(find.byType(LemeAvatarArt), findsOneWidget);
      expect(find.text('A'), findsNothing);
    });

    testWidgets('com avatar desconhecido mostra a inicial', (tester) async {
      await _pump(
        tester,
        const LemeAvatar(name: 'Ana', avatar: 'avatar:sereia'),
      );

      expect(find.byType(LemeAvatarArt), findsNothing);
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('todos os avatares desenham sem erro, do 44 ao 88', (
      tester,
    ) async {
      await _pump(
        tester,
        Wrap(
          children: [
            for (final preset in lemeAvatarPresets) ...[
              LemeAvatar(name: 'A', size: 44, avatar: preset.value),
              LemeAvatar(name: 'A', size: 88, avatar: preset.value),
            ],
          ],
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(LemeAvatarArt), findsNWidgets(20));
    });
  });
}
