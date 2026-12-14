import 'package:finance_app_mobile/core/storage/secure_storage_wipe.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/ai_consent/domain/services/ai_consent_store.dart';
import 'package:finance_app_mobile/features/ai_consent/presentation/ai_consent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const store = AiConsentStore();
  final results = <bool>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'u1'});
    results.clear();
  });

  Future<void> ask(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(420, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(await ensureAiConsent(context)),
            child: const Text('pedir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('pedir'));
    await tester.pumpAndSettle();
  }

  testWidgets('Diz para quem os dados vão e não grava quando a pessoa recusa', (
    tester,
  ) async {
    await ask(tester);
    expect(find.textContaining('Anthropic (EUA)'), findsOneWidget);

    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();

    expect(results, [false]);
    expect(await store.isGranted(), isFalse);
  });

  testWidgets('Depois de permitir, não pergunta de novo', (tester) async {
    await ask(tester);
    await tester.tap(find.text('Permitir e continuar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('pedir'));
    await tester.pumpAndSettle();

    expect(results, [true, true]);
    expect(find.text('Permitir e continuar'), findsNothing);
  });

  test(
    'A permissão é por conta, sobrevive ao logout e pode ser retirada',
    () async {
      await store.grant();

      await wipeSecureStorage(const FlutterSecureStorage());
      const storage = FlutterSecureStorage();
      await storage.write(key: 'user_id', value: 'u2');
      expect(await store.isGranted(), isFalse);

      await storage.write(key: 'user_id', value: 'u1');
      expect(await store.isGranted(), isTrue);

      await store.revoke();
      expect(await store.isGranted(), isFalse);
    },
  );
}
