import 'package:finance_app_mobile/core/widgets/brand/brand.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/check_auth_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/resolve_startup_route_usecase.dart';
import 'package:finance_app_mobile/features/auth/presentation/pages/splash_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'features/auth/auth_session_fakes.dart';

void main() {
  tearDown(() {
    GetIt.instance.reset();
  });

  FakeBiometrics register(
    Map<String, String> stored, {
    bool confirms = true,
  }) {
    final storage = MemoryStorage(stored);
    final biometrics = FakeBiometrics(confirms: confirms);
    GetIt.instance.registerLazySingleton<ResolveStartupRouteUseCase>(
      () => ResolveStartupRouteUseCase(
        storage,
        CheckAuthUseCase(storage),
        biometrics,
        LoginUseCase(FakeLoginRepository()),
      ),
    );
    return biometrics;
  }

  Future<void> pumpSplash(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/login': (_) => const Scaffold(body: Text('Login')),
          '/home': (_) => const Scaffold(body: Text('Home')),
        },
        home: const SplashPage(),
      ),
    );
    expect(find.byType(LemeEmblem), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  Map<String, String> remembered(Duration expiresIn) => {
    'access_token': fakeJwt(expiresIn: expiresIn),
    'biometric_enabled': 'true',
    'biometric_login': 'a@b.com',
    'biometric_password': '123456',
  };

  testWidgets('splash sends a signed-out user to login', (tester) async {
    final biometrics = register({});

    await pumpSplash(tester);

    expect(find.text('Login'), findsOneWidget);
    expect(biometrics.prompts, 0);
  });

  testWidgets('splash asks for biometrics when biometric login is on',
      (tester) async {
    final biometrics = register(remembered(const Duration(hours: 1)));

    await pumpSplash(tester);

    expect(biometrics.prompts, 1);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('splash renews an expired token silently after biometrics',
      (tester) async {
    final biometrics = register(remembered(const Duration(hours: -1)));

    await pumpSplash(tester);

    expect(biometrics.prompts, 1);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('splash goes to login when biometrics are refused',
      (tester) async {
    final biometrics = register(
      remembered(const Duration(hours: 1)),
      confirms: false,
    );

    await pumpSplash(tester);

    expect(biometrics.prompts, 1);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('splash requires login when biometric login is off',
      (tester) async {
    final biometrics = register({
      ...remembered(const Duration(hours: 1)),
      'biometric_enabled': 'false',
    });

    await pumpSplash(tester);

    expect(biometrics.prompts, 0);
    expect(find.text('Login'), findsOneWidget);
  });
}
