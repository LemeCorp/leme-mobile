import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/avatars/leme_avatars.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/user.dart';
import 'package:finance_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/sync_user_avatar_usecase.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/entities/fixed_expense.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/usecases/get_fixed_expenses_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/controllers/notification_badge_controller.dart';
import 'package:finance_app_mobile/features/home/domain/entities/expense.dart';
import 'package:finance_app_mobile/features/home/domain/entities/monthly_summary.dart';
import 'package:finance_app_mobile/features/home/domain/entities/salary_cycle.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/delete_expense_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_current_salary_cycle_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_expense_by_id_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_monthly_summary_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_recent_expenses_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/update_expense_usecase.dart';
import 'package:finance_app_mobile/features/home/presentation/controllers/home_controller.dart';
import 'package:finance_app_mobile/features/home/presentation/widgets/home_header.dart';
import 'package:finance_app_mobile/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

class _Summary implements GetMonthlySummaryUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, MonthlySummary>> execute({
    int? month,
    int? year,
  }) async => const Left('offline');
}

class _Expenses implements GetRecentExpensesUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, List<Expense>>> execute({
    int? month,
    int? year,
  }) async => const Right([]);
}

class _Fixed implements GetFixedExpensesUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, List<FixedExpense>>> execute() async => const Right([]);
}

class _Cycle implements GetCurrentSalaryCycleUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, SalaryCycle>> execute({String? date}) async =>
      const Left('offline');
}

class _GetById implements GetExpenseByIdUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Delete implements DeleteExpenseUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Update implements UpdateExpenseUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repository implements AuthRepository {
  String? serverAvatar;
  int calls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, User>> getUser(String id) async {
    calls++;
    return Right(
      User(
        id: id,
        name: 'Lucas',
        lastName: 'Leme',
        email: 'lucas@leme.com',
        avatar: serverAvatar,
      ),
    );
  }
}

class _Count implements CountUnreadNotificationsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Badge extends NotificationBadgeController {
  _Badge() : super(_Count());

  @override
  int get unreadCount => 0;

  @override
  Future<void> loadUnreadCount() async {}
}

void main() {
  const storage = FlutterSecureStorage();
  late _Repository repository;
  late HomeController controller;

  setUp(() {
    repository = _Repository();
    controller = HomeController(
      _Summary(),
      _Expenses(),
      _Fixed(),
      _GetById(),
      _Delete(),
      _Update(),
      _Cycle(),
      SyncUserAvatarUseCase(repository, storage),
      storage,
    );
  });

  /// Espera o avatar, que carrega em paralelo aos gastos.
  Future<void> loadAndSettle() async {
    await controller.loadData();
    await Future<void>.delayed(Duration.zero);
  }

  test('logo depois do login, busca o avatar na API e mostra', () async {
    FlutterSecureStorage.setMockInitialValues({
      'user_id': '1',
      'user_name': 'Lucas',
    });
    repository.serverAvatar = 'avatar:capitao';

    await loadAndSettle();

    expect(controller.userAvatar, 'avatar:capitao');
  });

  test(
    'ao voltar do Perfil com avatar novo, a Home troca o "L" por ele',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'user_id': '1',
        'user_name': 'Lucas',
      });
      await loadAndSettle();
      expect(controller.userAvatar, isNull);

      // O Perfil salvou e gravou a cópia local.
      await storage.write(key: 'user_avatar', value: 'avatar:polvo');
      await loadAndSettle();

      expect(controller.userAvatar, 'avatar:polvo');
      expect(repository.calls, 1);
    },
  );

  testWidgets('o cabeçalho da Home desenha o avatar no lugar da inicial', (
    tester,
  ) async {
    GetIt.instance.registerSingleton<NotificationBadgeController>(_Badge());
    addTearDown(GetIt.instance.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: HomeHeader(
            greeting: 'Bom dia',
            userName: 'Lucas',
            userAvatar: 'avatar:capitao',
          ),
        ),
      ),
    );

    expect(find.byType(LemeAvatarArt), findsOneWidget);
    expect(find.text('L'), findsNothing);
  });
}
