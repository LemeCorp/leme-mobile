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
  String? sentAvatar;
  bool? sentClearAvatar;

  /// Avatar que a API tem guardado (o que ela devolve sem mudança).
  String? serverAvatar;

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
    String? avatar,
    bool clearAvatar = false,
  }) async {
    sentPhone = phone;
    sentAvatar = avatar;
    sentClearAvatar = clearAvatar;
    if (clearAvatar) {
      serverAvatar = null;
    } else if (avatar != null) {
      serverAvatar = avatar;
    }
    return Right(
      User(
        id: id,
        name: name ?? '',
        lastName: lastName ?? '',
        email: email ?? '',
        phone: phone,
        avatar: serverAvatar,
      ),
    );
  }
}

void main() {
  late _RecordingRepository repository;

  Future<void> setUpStorage({String? avatar}) async {
    FlutterSecureStorage.setMockInitialValues({
      'user_id': '1',
      'user_name': 'Ana',
      'user_lastName': 'Silva',
      'user_email': 'ana@leme.com',
      'user_phone': '11999998888',
      'user_avatar': ?avatar,
    });
    repository.serverAvatar = avatar;
  }

  setUp(() {
    repository = _RecordingRepository();
    setUpStorage();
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

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
  }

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

    await save(tester);

    expect(repository.sentPhone, '21988887777');
  });

  testWidgets('recusa celular incompleto', (tester) async {
    await pumpProfile(tester);

    await tester.enterText(phoneField(), '2198');
    await tester.pump();
    await save(tester);

    expect(find.text('Telefone inválido'), findsOneWidget);
    expect(repository.sentPhone, isNull);
  });

  group('avatar', () {
    testWidgets('escolher um avatar e salvar manda para a API e guarda', (
      tester,
    ) async {
      await pumpProfile(tester);

      await tester.tap(find.text('Alterar avatar'));
      await tester.pumpAndSettle();
      expect(find.text('Escolha seu avatar'), findsOneWidget);

      await tester.tap(find.text('Polvo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Toque em Salvar alterações para usar o novo avatar.'),
        findsOneWidget,
      );

      await save(tester);

      expect(repository.sentAvatar, 'avatar:polvo');
      expect(repository.sentClearAvatar, isFalse);
      expect(
        await const FlutterSecureStorage().read(key: 'user_avatar'),
        'avatar:polvo',
      );
      expect(
        find.text('Toque em Salvar alterações para usar o novo avatar.'),
        findsNothing,
      );
    });

    testWidgets('sem trocar o avatar, salvar não mexe nele na API', (
      tester,
    ) async {
      await setUpStorage(avatar: 'avatar:navio');
      await pumpProfile(tester);

      await save(tester);

      expect(repository.sentAvatar, isNull);
      expect(repository.sentClearAvatar, isFalse);
      expect(
        await const FlutterSecureStorage().read(key: 'user_avatar'),
        'avatar:navio',
      );
    });

    testWidgets('"Usar a inicial do nome" apaga o avatar na API', (
      tester,
    ) async {
      await setUpStorage(avatar: 'avatar:navio');
      await pumpProfile(tester);

      await tester.tap(find.text('Alterar avatar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar a inicial do nome'));
      await tester.pumpAndSettle();
      await save(tester);

      expect(repository.sentClearAvatar, isTrue);
      expect(await const FlutterSecureStorage().read(key: 'user_avatar'), '');
    });
  });
}
