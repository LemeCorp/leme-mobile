import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/user.dart';
import 'package:finance_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:finance_app_mobile/features/settings/presentation/pages/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

class _RecordingRepository implements AuthRepository {
  String? sentPhone;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, User>> updateUser({
    required String id,
    String? name,
    String? lastName,
    String? email,
    String? phone,
    String? currentPassword,
    String? password,
  }) async {
    sentPhone = phone;
    return Right(
      User(
        id: id,
        name: name ?? '',
        lastName: lastName ?? '',
        email: email ?? '',
        phone: phone,
      ),
    );
  }
}

void main() {
  late _RecordingRepository repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'user_id': '1',
      'user_name': 'Ana',
      'user_lastName': 'Silva',
      'user_email': 'ana@leme.com',
      'user_phone': '11999998888',
    });
    repository = _RecordingRepository();
    GetIt.instance.registerSingleton<UpdateProfileUseCase>(
      UpdateProfileUseCase(repository),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpProfile(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(420, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const ProfilePage()),
    );
    await tester.pumpAndSettle();
  }

  Finder phoneField() => find.byType(TextFormField).last;

  testWidgets('mostra o celular salvo com máscara', (tester) async {
    await pumpProfile(tester);

    expect(find.text('(11) 99999-8888'), findsOneWidget);
  });

  testWidgets('aplica a máscara ao digitar e envia só os dígitos', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.enterText(phoneField(), '21988887777');
    await tester.pump();
    expect(find.text('(21) 98888-7777'), findsOneWidget);

    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    expect(repository.sentPhone, '21988887777');
  });

  testWidgets('recusa celular incompleto', (tester) async {
    await pumpProfile(tester);

    await tester.enterText(phoneField(), '2198');
    await tester.pump();
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    expect(find.text('Telefone inválido'), findsOneWidget);
    expect(repository.sentPhone, isNull);
  });
}
