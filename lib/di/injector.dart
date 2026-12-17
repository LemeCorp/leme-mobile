import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import 'package:finance_app_mobile/core/network/dio_client.dart';
import 'package:finance_app_mobile/features/account_deletion/data/datasources/account_deletion_remote_datasource.dart';
import 'package:finance_app_mobile/features/account_deletion/data/repositories/account_deletion_repository_impl.dart';
import 'package:finance_app_mobile/features/account_deletion/domain/repositories/account_deletion_repository.dart';
import 'package:finance_app_mobile/features/account_deletion/domain/usecases/generate_account_deletion_token_usecase.dart';
import 'package:finance_app_mobile/features/account_deletion/presentation/controllers/account_deletion_controller.dart';
import 'package:finance_app_mobile/core/security/biometric_service.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/biometric_login_usecases.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/resolve_startup_route_usecase.dart';
import 'package:finance_app_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:finance_app_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:finance_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/change_password_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/check_auth_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/register_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/send_email_verification_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/verify_email_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/sync_user_avatar_usecase.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/verify_reset_code_usecase.dart';
import 'package:finance_app_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:finance_app_mobile/features/auth/presentation/controllers/forgot_password_controller.dart';
import 'package:finance_app_mobile/features/auth/presentation/controllers/register_controller.dart';
import 'package:finance_app_mobile/features/budget/data/datasources/budget_remote_datasource.dart';
import 'package:finance_app_mobile/features/budget/data/repositories/budget_repository_impl.dart';
import 'package:finance_app_mobile/features/budget/domain/repositories/budget_repository.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/get_budget_overview_usecase.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/save_budget_usecase.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/suggest_budget_usecase.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_editor_controller.dart';
import 'package:finance_app_mobile/features/cards/data/datasources/card_remote_datasource.dart';
import 'package:finance_app_mobile/features/cards/data/repositories/card_repository_impl.dart';
import 'package:finance_app_mobile/features/cards/domain/repositories/card_repository.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/create_card_usecase.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/delete_card_usecase.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/get_cards_usecase.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/update_card_usecase.dart';
import 'package:finance_app_mobile/features/cards/presentation/controllers/cards_controller.dart';
import 'package:finance_app_mobile/features/home/data/datasources/home_remote_datasource.dart';
import 'package:finance_app_mobile/features/home/data/repositories/home_repository_impl.dart';
import 'package:finance_app_mobile/features/home/domain/repositories/home_repository.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_monthly_summary_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_recent_expenses_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_current_salary_cycle_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/get_expense_by_id_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/delete_expense_usecase.dart';
import 'package:finance_app_mobile/features/home/domain/usecases/update_expense_usecase.dart';
import 'package:finance_app_mobile/features/home/presentation/controllers/home_controller.dart';
import 'package:finance_app_mobile/features/finance_config/data/datasources/finance_config_remote_datasource.dart';
import 'package:finance_app_mobile/features/finance_config/data/repositories/finance_config_repository_impl.dart';
import 'package:finance_app_mobile/features/finance_config/domain/repositories/finance_config_repository.dart';
import 'package:finance_app_mobile/features/finance_config/domain/usecases/get_finance_config_usecase.dart';
import 'package:finance_app_mobile/features/finance_config/domain/usecases/update_finance_config_usecase.dart';
import 'package:finance_app_mobile/features/finance_config/presentation/controllers/finance_config_controller.dart';
import 'package:finance_app_mobile/features/expenses/data/datasources/expense_remote_datasource.dart';
import 'package:finance_app_mobile/features/expenses/data/repositories/expenses_repository_impl.dart';
import 'package:finance_app_mobile/features/expenses/domain/repositories/expenses_repository.dart';
import 'package:finance_app_mobile/features/expenses/domain/usecases/create_expense_usecase.dart';
import 'package:finance_app_mobile/features/expenses/presentation/controllers/expense_controller.dart';
import 'package:finance_app_mobile/features/fixed_expenses/data/datasources/fixed_expense_remote_datasource.dart';
import 'package:finance_app_mobile/features/fixed_expenses/data/repositories/fixed_expenses_repository_impl.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/repositories/fixed_expenses_repository.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/usecases/get_fixed_expenses_usecase.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/usecases/create_fixed_expense_usecase.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/usecases/delete_fixed_expense_usecase.dart';
import 'package:finance_app_mobile/features/fixed_expenses/domain/usecases/update_fixed_expense_usecase.dart';
import 'package:finance_app_mobile/features/fixed_expenses/presentation/controllers/fixed_expenses_controller.dart';
import 'package:finance_app_mobile/features/patrimony/data/datasources/asset_remote_datasource.dart';
import 'package:finance_app_mobile/features/patrimony/data/repositories/asset_repository_impl.dart';
import 'package:finance_app_mobile/features/patrimony/domain/repositories/asset_repository.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/create_asset_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/delete_asset_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/get_asset_projection_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/get_asset_summary_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/get_assets_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/update_asset_prices_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/domain/usecases/update_asset_usecase.dart';
import 'package:finance_app_mobile/features/patrimony/presentation/controllers/asset_controller.dart';
import 'package:finance_app_mobile/features/reports/data/datasources/reports_remote_datasource.dart';
import 'package:finance_app_mobile/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:finance_app_mobile/features/reports/domain/repositories/reports_repository.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/generate_ai_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_chart_categories_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_chart_fixed_vs_variable_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_chart_highest_month_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_chart_monthly_trend_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_chart_payment_methods_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_chart_top_expenses_usecase.dart';
import 'package:finance_app_mobile/features/reports/domain/usecases/get_salary_cycle_history_usecase.dart';
import 'package:finance_app_mobile/features/reports/presentation/controllers/reports_controller.dart';
import 'package:finance_app_mobile/features/loans/data/datasources/loan_remote_datasource.dart';
import 'package:finance_app_mobile/features/loans/data/repositories/loan_repository_impl.dart';
import 'package:finance_app_mobile/features/loans/domain/repositories/loan_repository.dart';
import 'package:finance_app_mobile/features/loans/domain/usecases/create_loan_usecase.dart';
import 'package:finance_app_mobile/features/loans/domain/usecases/delete_loan_usecase.dart';
import 'package:finance_app_mobile/features/loans/domain/usecases/get_loans_usecase.dart';
import 'package:finance_app_mobile/features/loans/domain/usecases/update_loan_usecase.dart';
import 'package:finance_app_mobile/features/loans/presentation/controllers/loans_controller.dart';
import 'package:finance_app_mobile/features/assistant/data/datasources/assistant_remote_datasource.dart';
import 'package:finance_app_mobile/features/assistant/data/repositories/assistant_repository_impl.dart';
import 'package:finance_app_mobile/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:finance_app_mobile/features/assistant/data/services/speech_to_text_voice_input_service.dart';
import 'package:finance_app_mobile/features/assistant/domain/services/assistant_entry_preference.dart';
import 'package:finance_app_mobile/features/assistant/domain/services/voice_input_service.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/voice_input_controller.dart';
import 'package:finance_app_mobile/features/assistant/domain/usecases/assistant_usecases.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/assistant_controller.dart';
import 'package:finance_app_mobile/features/plans/data/datasources/plan_remote_datasource.dart';
import 'package:finance_app_mobile/features/plans/data/repositories/plan_repository_impl.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/plan_repository.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/data/datasources/subscription_remote_datasource.dart';
import 'package:finance_app_mobile/features/plans/data/repositories/subscription_repository_impl.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/subscription_repository.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/billing_usecases.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/core/session/session_events.dart';
import 'package:finance_app_mobile/features/plans/data/services/secure_iap_rejected_store.dart';
import 'package:finance_app_mobile/features/plans/data/services/storekit_iap_service.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_service.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/checkout_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/payment_methods_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plan_access_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plans_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:finance_app_mobile/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:finance_app_mobile/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:finance_app_mobile/features/notifications/domain/repositories/notification_repository.dart';
import 'package:finance_app_mobile/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:finance_app_mobile/features/notifications/presentation/controllers/notification_controller.dart';
import 'package:finance_app_mobile/features/support/data/datasources/support_remote_datasource.dart';
import 'package:finance_app_mobile/features/support/data/repositories/support_repository_impl.dart';
import 'package:finance_app_mobile/features/support/domain/repositories/support_repository.dart';
import 'package:finance_app_mobile/features/support/domain/usecases/support_usecases.dart';
import 'package:finance_app_mobile/features/support/presentation/controllers/support_controller.dart';
import 'package:finance_app_mobile/features/home/domain/controllers/notification_badge_controller.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_remote_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/data/repositories/open_finance_repository_impl.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_webhook_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/data/repositories/open_finance_webhook_repository_impl.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_webhook_repository.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_webhook_controller.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/open_finance_usecases.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/get_open_finance_statement_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/sync_open_finance_expenses_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_statement_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_auto_sync.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_sync_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_accounts_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_login_controller.dart';
import 'package:finance_app_mobile/features/push_notifications/data/datasources/device_remote_datasource.dart';
import 'package:finance_app_mobile/features/push_notifications/data/datasources/push_messaging_datasource.dart';
import 'package:finance_app_mobile/features/push_notifications/data/repositories/device_repository_impl.dart';
import 'package:finance_app_mobile/features/push_notifications/domain/repositories/device_repository.dart';
import 'package:finance_app_mobile/features/push_notifications/domain/usecases/device_usecases.dart';
import 'package:finance_app_mobile/features/push_notifications/presentation/controllers/push_notifications_controller.dart';
import 'package:finance_app_mobile/features/telemetry/data/datasources/telemetry_local_datasource.dart';
import 'package:finance_app_mobile/features/telemetry/data/datasources/telemetry_remote_datasource.dart';
import 'package:finance_app_mobile/features/telemetry/data/repositories/telemetry_repository_impl.dart';
import 'package:finance_app_mobile/features/telemetry/domain/repositories/telemetry_repository.dart';
import 'package:finance_app_mobile/features/telemetry/domain/usecases/telemetry_usecases.dart';
import 'package:finance_app_mobile/features/telemetry/presentation/telemetry_tracker.dart';

final injector = GetIt.instance;

Future<void> initializeDependencies() async {
  final storage = const FlutterSecureStorage();
  if (!injector.isRegistered<FlutterSecureStorage>()) {
    injector.registerLazySingleton<FlutterSecureStorage>(() => storage);
  }

  final dioClient = DioClient(storage);
  if (!injector.isRegistered<DioClient>()) {
    injector.registerLazySingleton<DioClient>(() => dioClient);
  }
  if (!injector.isRegistered<Dio>()) {
    injector.registerLazySingleton<Dio>(() => dioClient.dio);
  }

  if (!injector.isRegistered<AuthRemoteDataSource>()) {
    injector.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSource(injector<Dio>()),
    );
  }
  if (!injector.isRegistered<AuthRepository>()) {
    injector.registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(injector<AuthRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<LoginUseCase>()) {
    injector.registerLazySingleton<LoginUseCase>(
      () => LoginUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<RegisterUseCase>()) {
    injector.registerLazySingleton<RegisterUseCase>(
      () => RegisterUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<SendEmailVerificationCodeUseCase>()) {
    injector.registerLazySingleton<SendEmailVerificationCodeUseCase>(
      () => SendEmailVerificationCodeUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<VerifyEmailCodeUseCase>()) {
    injector.registerLazySingleton<VerifyEmailCodeUseCase>(
      () => VerifyEmailCodeUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<CheckAuthUseCase>()) {
    injector.registerLazySingleton<CheckAuthUseCase>(
      () => CheckAuthUseCase(injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<BiometricService>()) {
    injector.registerLazySingleton<BiometricService>(
      LocalAuthBiometricService.new,
    );
  }
  if (!injector.isRegistered<ResolveStartupRouteUseCase>()) {
    injector.registerLazySingleton<ResolveStartupRouteUseCase>(
      () => ResolveStartupRouteUseCase(
        injector<FlutterSecureStorage>(),
        injector<CheckAuthUseCase>(),
        injector<BiometricService>(),
        injector<LoginUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<EnableBiometricLoginUseCase>()) {
    injector.registerLazySingleton<EnableBiometricLoginUseCase>(
      () => EnableBiometricLoginUseCase(
        injector<FlutterSecureStorage>(),
        injector<BiometricService>(),
        injector<LoginUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<DisableBiometricLoginUseCase>()) {
    injector.registerLazySingleton<DisableBiometricLoginUseCase>(
      () => DisableBiometricLoginUseCase(injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<UpdateProfileUseCase>()) {
    injector.registerLazySingleton<UpdateProfileUseCase>(
      () => UpdateProfileUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<SyncUserAvatarUseCase>()) {
    injector.registerLazySingleton<SyncUserAvatarUseCase>(
      () => SyncUserAvatarUseCase(
        injector<AuthRepository>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<ChangePasswordUseCase>()) {
    injector.registerLazySingleton<ChangePasswordUseCase>(
      () => ChangePasswordUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<ForgotPasswordUseCase>()) {
    injector.registerLazySingleton<ForgotPasswordUseCase>(
      () => ForgotPasswordUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<VerifyResetCodeUseCase>()) {
    injector.registerLazySingleton<VerifyResetCodeUseCase>(
      () => VerifyResetCodeUseCase(injector<AuthRepository>()),
    );
  }
  if (!injector.isRegistered<ResetPasswordUseCase>()) {
    injector.registerLazySingleton<ResetPasswordUseCase>(
      () => ResetPasswordUseCase(injector<AuthRepository>()),
    );
  }
  // Factory: cada abertura do fluxo começa do zero e a página descarta o controller.
  if (!injector.isRegistered<ForgotPasswordController>()) {
    injector.registerFactory<ForgotPasswordController>(
      () => ForgotPasswordController(
        injector<ForgotPasswordUseCase>(),
        injector<VerifyResetCodeUseCase>(),
        injector<ResetPasswordUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<AuthController>()) {
    injector.registerLazySingleton<AuthController>(
      () => AuthController(injector<LoginUseCase>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<RegisterController>()) {
    // Factory: o controller guarda o código/token do cadastro e um timer; cada
    // abertura da tela começa do zero.
    injector.registerFactory<RegisterController>(
      () => RegisterController(
        injector<RegisterUseCase>(),
        injector<SendEmailVerificationCodeUseCase>(),
        injector<VerifyEmailCodeUseCase>(),
      ),
    );
  }

  if (!injector.isRegistered<HomeRemoteDatasource>()) {
    injector.registerLazySingleton<HomeRemoteDatasource>(
      () => HomeRemoteDatasource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<HomeRepository>()) {
    injector.registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(injector<HomeRemoteDatasource>()),
    );
  }
  if (!injector.isRegistered<GetMonthlySummaryUseCase>()) {
    injector.registerLazySingleton<GetMonthlySummaryUseCase>(
      () => GetMonthlySummaryUseCase(injector<HomeRepository>()),
    );
  }
  if (!injector.isRegistered<GetRecentExpensesUseCase>()) {
    injector.registerLazySingleton<GetRecentExpensesUseCase>(
      () => GetRecentExpensesUseCase(injector<HomeRepository>()),
    );
  }
  if (!injector.isRegistered<GetExpenseByIdUseCase>()) {
    injector.registerLazySingleton<GetExpenseByIdUseCase>(
      () => GetExpenseByIdUseCase(injector<HomeRepository>()),
    );
  }
  if (!injector.isRegistered<DeleteExpenseUseCase>()) {
    injector.registerLazySingleton<DeleteExpenseUseCase>(
      () => DeleteExpenseUseCase(injector<HomeRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateExpenseUseCase>()) {
    injector.registerLazySingleton<UpdateExpenseUseCase>(
      () => UpdateExpenseUseCase(injector<HomeRepository>()),
    );
  }
  if (!injector.isRegistered<GetCurrentSalaryCycleUseCase>()) {
    injector.registerLazySingleton<GetCurrentSalaryCycleUseCase>(
      () => GetCurrentSalaryCycleUseCase(injector<HomeRepository>()),
    );
  }
  if (!injector.isRegistered<HomeController>()) {
    injector.registerLazySingleton<HomeController>(
      () => HomeController(
        injector<GetMonthlySummaryUseCase>(),
        injector<GetRecentExpensesUseCase>(),
        injector<GetFixedExpensesUseCase>(),
        injector<GetExpenseByIdUseCase>(),
        injector<DeleteExpenseUseCase>(),
        injector<UpdateExpenseUseCase>(),
        injector<GetCurrentSalaryCycleUseCase>(),
        injector<SyncUserAvatarUseCase>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }

  if (!injector.isRegistered<CardRemoteDataSource>()) {
    injector.registerLazySingleton<CardRemoteDataSource>(
      () => CardRemoteDataSource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<CardRepository>()) {
    injector.registerLazySingleton<CardRepository>(
      () => CardRepositoryImpl(injector<CardRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetCardsUseCase>()) {
    injector.registerLazySingleton<GetCardsUseCase>(
      () => GetCardsUseCase(injector<CardRepository>()),
    );
  }
  if (!injector.isRegistered<CreateCardUseCase>()) {
    injector.registerLazySingleton<CreateCardUseCase>(
      () => CreateCardUseCase(injector<CardRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateCardUseCase>()) {
    injector.registerLazySingleton<UpdateCardUseCase>(
      () => UpdateCardUseCase(injector<CardRepository>()),
    );
  }
  if (!injector.isRegistered<DeleteCardUseCase>()) {
    injector.registerLazySingleton<DeleteCardUseCase>(
      () => DeleteCardUseCase(injector<CardRepository>()),
    );
  }
  if (!injector.isRegistered<CardsController>()) {
    injector.registerLazySingleton<CardsController>(
      () => CardsController(
        injector<GetCardsUseCase>(),
        injector<CreateCardUseCase>(),
        injector<UpdateCardUseCase>(),
        injector<DeleteCardUseCase>(),
      ),
    );
  }

  if (!injector.isRegistered<FinanceConfigRemoteDatasource>()) {
    injector.registerLazySingleton<FinanceConfigRemoteDatasource>(
      () => FinanceConfigRemoteDatasource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<FinanceConfigRepository>()) {
    injector.registerLazySingleton<FinanceConfigRepository>(
      () => FinanceConfigRepositoryImpl(
        injector<FinanceConfigRemoteDatasource>(),
      ),
    );
  }
  if (!injector.isRegistered<GetFinanceConfigUseCase>()) {
    injector.registerLazySingleton<GetFinanceConfigUseCase>(
      () => GetFinanceConfigUseCase(injector<FinanceConfigRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateFinanceConfigUseCase>()) {
    injector.registerLazySingleton<UpdateFinanceConfigUseCase>(
      () => UpdateFinanceConfigUseCase(injector<FinanceConfigRepository>()),
    );
  }
  if (!injector.isRegistered<FinanceConfigController>()) {
    injector.registerLazySingleton<FinanceConfigController>(
      () => FinanceConfigController(
        injector<GetFinanceConfigUseCase>(),
        injector<UpdateFinanceConfigUseCase>(),
      ),
    );
  }

  if (!injector.isRegistered<ExpenseRemoteDataSource>()) {
    injector.registerLazySingleton<ExpenseRemoteDataSource>(
      () => ExpenseRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<ExpensesRepository>()) {
    injector.registerLazySingleton<ExpensesRepository>(
      () => ExpensesRepositoryImpl(injector<ExpenseRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<CreateExpenseUseCase>()) {
    injector.registerLazySingleton<CreateExpenseUseCase>(
      () => CreateExpenseUseCase(injector<ExpensesRepository>()),
    );
  }
  if (!injector.isRegistered<ExpenseController>()) {
    injector.registerLazySingleton<ExpenseController>(
      () => ExpenseController(injector<CreateExpenseUseCase>()),
    );
  }

  if (!injector.isRegistered<FixedExpenseRemoteDataSource>()) {
    injector.registerLazySingleton<FixedExpenseRemoteDataSource>(
      () => FixedExpenseRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<FixedExpensesRepository>()) {
    injector.registerLazySingleton<FixedExpensesRepository>(
      () => FixedExpensesRepositoryImpl(
        injector<FixedExpenseRemoteDataSource>(),
      ),
    );
  }
  if (!injector.isRegistered<GetFixedExpensesUseCase>()) {
    injector.registerLazySingleton<GetFixedExpensesUseCase>(
      () => GetFixedExpensesUseCase(injector<FixedExpensesRepository>()),
    );
  }
  if (!injector.isRegistered<CreateFixedExpenseUseCase>()) {
    injector.registerLazySingleton<CreateFixedExpenseUseCase>(
      () => CreateFixedExpenseUseCase(injector<FixedExpensesRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateFixedExpenseUseCase>()) {
    injector.registerLazySingleton<UpdateFixedExpenseUseCase>(
      () => UpdateFixedExpenseUseCase(injector<FixedExpensesRepository>()),
    );
  }
  if (!injector.isRegistered<DeleteFixedExpenseUseCase>()) {
    injector.registerLazySingleton<DeleteFixedExpenseUseCase>(
      () => DeleteFixedExpenseUseCase(injector<FixedExpensesRepository>()),
    );
  }
  if (!injector.isRegistered<FixedExpensesController>()) {
    injector.registerLazySingleton<FixedExpensesController>(
      () => FixedExpensesController(
        injector<GetFixedExpensesUseCase>(),
        injector<CreateFixedExpenseUseCase>(),
        injector<UpdateFixedExpenseUseCase>(),
        injector<DeleteFixedExpenseUseCase>(),
      ),
    );
  }

  if (!injector.isRegistered<AssetRemoteDataSource>()) {
    injector.registerLazySingleton<AssetRemoteDataSource>(
      () => AssetRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<AssetRepository>()) {
    injector.registerLazySingleton<AssetRepository>(
      () => AssetRepositoryImpl(injector<AssetRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetAssetsUseCase>()) {
    injector.registerLazySingleton<GetAssetsUseCase>(
      () => GetAssetsUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<GetAssetSummaryUseCase>()) {
    injector.registerLazySingleton<GetAssetSummaryUseCase>(
      () => GetAssetSummaryUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<CreateAssetUseCase>()) {
    injector.registerLazySingleton<CreateAssetUseCase>(
      () => CreateAssetUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateAssetUseCase>()) {
    injector.registerLazySingleton<UpdateAssetUseCase>(
      () => UpdateAssetUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<DeleteAssetUseCase>()) {
    injector.registerLazySingleton<DeleteAssetUseCase>(
      () => DeleteAssetUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateAssetPricesUseCase>()) {
    injector.registerLazySingleton<UpdateAssetPricesUseCase>(
      () => UpdateAssetPricesUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<GetAssetProjectionUseCase>()) {
    injector.registerLazySingleton<GetAssetProjectionUseCase>(
      () => GetAssetProjectionUseCase(injector<AssetRepository>()),
    );
  }
  if (!injector.isRegistered<AssetController>()) {
    injector.registerLazySingleton<AssetController>(
      () => AssetController(
        injector<GetAssetsUseCase>(),
        injector<GetAssetSummaryUseCase>(),
        injector<CreateAssetUseCase>(),
        injector<UpdateAssetUseCase>(),
        injector<DeleteAssetUseCase>(),
        injector<UpdateAssetPricesUseCase>(),
        injector<GetAssetProjectionUseCase>(),
      ),
    );
  }

  if (!injector.isRegistered<ReportsRemoteDataSource>()) {
    injector.registerLazySingleton<ReportsRemoteDataSource>(
      () => ReportsRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<ReportsRepository>()) {
    injector.registerLazySingleton<ReportsRepository>(
      () => ReportsRepositoryImpl(injector<ReportsRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetChartPaymentMethodsUseCase>()) {
    injector.registerLazySingleton<GetChartPaymentMethodsUseCase>(
      () => GetChartPaymentMethodsUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GetChartCategoriesUseCase>()) {
    injector.registerLazySingleton<GetChartCategoriesUseCase>(
      () => GetChartCategoriesUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GetChartHighestMonthUseCase>()) {
    injector.registerLazySingleton<GetChartHighestMonthUseCase>(
      () => GetChartHighestMonthUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GetChartMonthlyTrendUseCase>()) {
    injector.registerLazySingleton<GetChartMonthlyTrendUseCase>(
      () => GetChartMonthlyTrendUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GetChartFixedVsVariableUseCase>()) {
    injector.registerLazySingleton<GetChartFixedVsVariableUseCase>(
      () => GetChartFixedVsVariableUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GetChartTopExpensesUseCase>()) {
    injector.registerLazySingleton<GetChartTopExpensesUseCase>(
      () => GetChartTopExpensesUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GetSalaryCycleHistoryUseCase>()) {
    injector.registerLazySingleton<GetSalaryCycleHistoryUseCase>(
      () => GetSalaryCycleHistoryUseCase(injector<ReportsRepository>()),
    );
  }
  if (!injector.isRegistered<GenerateAiUseCase>()) {
    injector.registerLazySingleton<GenerateAiUseCase>(
      () => GenerateAiUseCase(injector<ReportsRepository>()),
    );
  }
  if (injector.isRegistered<ReportsController>()) {
    await injector.unregister<ReportsController>(
      disposingFunction: (controller) => controller.dispose(),
    );
  }
  injector.registerLazySingleton<ReportsController>(
    () => ReportsController(
      injector<GetChartPaymentMethodsUseCase>(),
      injector<GetChartCategoriesUseCase>(),
      injector<GetChartHighestMonthUseCase>(),
      injector<GetChartMonthlyTrendUseCase>(),
      injector<GetChartFixedVsVariableUseCase>(),
      injector<GetChartTopExpensesUseCase>(),
      injector<GetSalaryCycleHistoryUseCase>(),
      injector<GenerateAiUseCase>(),
      injector<ReportsRepository>(),
    ),
  );

  if (!injector.isRegistered<LoanRemoteDataSource>()) {
    injector.registerLazySingleton<LoanRemoteDataSource>(
      () => LoanRemoteDataSource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<LoanRepository>()) {
    injector.registerLazySingleton<LoanRepository>(
      () => LoanRepositoryImpl(injector<LoanRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetLoansUseCase>()) {
    injector.registerLazySingleton<GetLoansUseCase>(
      () => GetLoansUseCase(injector<LoanRepository>()),
    );
  }
  if (!injector.isRegistered<CreateLoanUseCase>()) {
    injector.registerLazySingleton<CreateLoanUseCase>(
      () => CreateLoanUseCase(injector<LoanRepository>()),
    );
  }
  if (!injector.isRegistered<UpdateLoanUseCase>()) {
    injector.registerLazySingleton<UpdateLoanUseCase>(
      () => UpdateLoanUseCase(injector<LoanRepository>()),
    );
  }
  if (!injector.isRegistered<DeleteLoanUseCase>()) {
    injector.registerLazySingleton<DeleteLoanUseCase>(
      () => DeleteLoanUseCase(injector<LoanRepository>()),
    );
  }
  if (!injector.isRegistered<LoansController>()) {
    injector.registerLazySingleton<LoansController>(
      () => LoansController(
        injector<GetLoansUseCase>(),
        injector<CreateLoanUseCase>(),
        injector<UpdateLoanUseCase>(),
        injector<DeleteLoanUseCase>(),
      ),
    );
  }

  // Budget Dependencies
  if (!injector.isRegistered<BudgetRemoteDataSource>()) {
    injector.registerLazySingleton<BudgetRemoteDataSource>(
      () => BudgetRemoteDataSource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<BudgetRepository>()) {
    injector.registerLazySingleton<BudgetRepository>(
      () => BudgetRepositoryImpl(injector<BudgetRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetBudgetOverviewUseCase>()) {
    injector.registerLazySingleton<GetBudgetOverviewUseCase>(
      () => GetBudgetOverviewUseCase(injector<BudgetRepository>()),
    );
  }
  if (!injector.isRegistered<SaveBudgetUseCase>()) {
    injector.registerLazySingleton<SaveBudgetUseCase>(
      () => SaveBudgetUseCase(injector<BudgetRepository>()),
    );
  }
  if (!injector.isRegistered<SuggestBudgetUseCase>()) {
    injector.registerLazySingleton<SuggestBudgetUseCase>(
      () => SuggestBudgetUseCase(injector<BudgetRepository>()),
    );
  }
  // Factory: dados do usuário não sobrevivem à tela (nem ao logout)
  if (!injector.isRegistered<BudgetController>()) {
    injector.registerFactory<BudgetController>(
      () => BudgetController(injector<GetBudgetOverviewUseCase>()),
    );
  }
  if (!injector.isRegistered<BudgetEditorController>()) {
    injector.registerFactory<BudgetEditorController>(
      () => BudgetEditorController(
        injector<SaveBudgetUseCase>(),
        injector<SuggestBudgetUseCase>(),
      ),
    );
  }

  // Assistant (Timão Agente) Dependencies
  if (!injector.isRegistered<AssistantRemoteDataSource>()) {
    injector.registerLazySingleton<AssistantRemoteDataSource>(
      () => AssistantRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<AssistantRepository>()) {
    injector.registerLazySingleton<AssistantRepository>(
      () => AssistantRepositoryImpl(injector<AssistantRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<SendAssistantMessageUseCase>()) {
    injector.registerLazySingleton<SendAssistantMessageUseCase>(
      () => SendAssistantMessageUseCase(injector<AssistantRepository>()),
    );
  }
  if (!injector.isRegistered<ConfirmAssistantActionUseCase>()) {
    injector.registerLazySingleton<ConfirmAssistantActionUseCase>(
      () => ConfirmAssistantActionUseCase(injector<AssistantRepository>()),
    );
  }
  if (!injector.isRegistered<CancelAssistantActionUseCase>()) {
    injector.registerLazySingleton<CancelAssistantActionUseCase>(
      () => CancelAssistantActionUseCase(injector<AssistantRepository>()),
    );
  }
  if (!injector.isRegistered<GetAssistantQuotaUseCase>()) {
    injector.registerLazySingleton<GetAssistantQuotaUseCase>(
      () => GetAssistantQuotaUseCase(injector<AssistantRepository>()),
    );
  }
  if (!injector.isRegistered<AssistantEntryPreference>()) {
    injector.registerLazySingleton<AssistantEntryPreference>(
      () => AssistantEntryPreference(injector<FlutterSecureStorage>()),
    );
  }
  // Voz do Timão: reconhecimento no aparelho (o áudio não passa pelo Leme)
  if (!injector.isRegistered<VoiceInputService>()) {
    injector.registerLazySingleton<VoiceInputService>(
      () => SpeechToTextVoiceInputService(),
    );
  }
  if (!injector.isRegistered<VoiceInputController>()) {
    injector.registerFactory<VoiceInputController>(
      () => VoiceInputController(injector<VoiceInputService>()),
    );
  }
  // Uma conversa nova a cada abertura do chat
  if (!injector.isRegistered<AssistantController>()) {
    injector.registerFactory<AssistantController>(
      () => AssistantController(
        injector<SendAssistantMessageUseCase>(),
        injector<ConfirmAssistantActionUseCase>(),
        injector<CancelAssistantActionUseCase>(),
        injector<GetAssistantQuotaUseCase>(),
        injector<GetCardsUseCase>(),
      ),
    );
  }

  // Plan Dependencies
  if (!injector.isRegistered<PlanRemoteDataSource>()) {
    injector.registerLazySingleton<PlanRemoteDataSource>(
      () => PlanRemoteDataSource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<PlanRepository>()) {
    injector.registerLazySingleton<PlanRepository>(
      () => PlanRepositoryImpl(injector<PlanRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetPlansUseCase>()) {
    injector.registerLazySingleton<GetPlansUseCase>(
      () => GetPlansUseCase(injector<PlanRepository>()),
    );
  }
  if (!injector.isRegistered<GetUserPlanUseCase>()) {
    injector.registerLazySingleton<GetUserPlanUseCase>(
      () => GetUserPlanUseCase(injector<PlanRepository>()),
    );
  }
  // Singleton: travas de plano consultadas pelo app inteiro
  if (!injector.isRegistered<PlanAccessController>()) {
    injector.registerLazySingleton<PlanAccessController>(
      () => PlanAccessController(
        injector<GetUserPlanUseCase>(),
        injector<GetPlansUseCase>(),
      ),
    );
  }
  // Subscription Dependencies (cobrança e assinatura no Asaas)
  if (!injector.isRegistered<SubscriptionRemoteDataSource>()) {
    injector.registerLazySingleton<SubscriptionRemoteDataSource>(
      () => SubscriptionRemoteDataSource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<SubscriptionRepository>()) {
    injector.registerLazySingleton<SubscriptionRepository>(
      () => SubscriptionRepositoryImpl(injector<SubscriptionRemoteDataSource>()),
    );
  }
  void registerUseCase<T extends Object>(
    T Function(SubscriptionRepository repository) create,
  ) {
    if (!injector.isRegistered<T>()) {
      injector.registerLazySingleton<T>(
        () => create(injector<SubscriptionRepository>()),
      );
    }
  }

  registerUseCase(GetBillingCustomerUseCase.new);
  registerUseCase(SaveBillingCustomerUseCase.new);
  registerUseCase(GetPaymentMethodsUseCase.new);
  registerUseCase(AddPaymentMethodUseCase.new);
  registerUseCase(SetDefaultPaymentMethodUseCase.new);
  registerUseCase(RemovePaymentMethodUseCase.new);
  registerUseCase(GetSubscriptionUseCase.new);
  registerUseCase(SubscribeUseCase.new);
  registerUseCase(PreviewPlanChangeUseCase.new);
  registerUseCase(ChangePlanUseCase.new);
  registerUseCase(CancelSubscriptionUseCase.new);
  registerUseCase(ReactivateSubscriptionUseCase.new);
  registerUseCase(RetryPaymentUseCase.new);
  registerUseCase(GetPaymentHistoryUseCase.new);
  registerUseCase(RegisterAppleTransactionUseCase.new);

  if (!injector.isRegistered<PlansController>()) {
    injector.registerLazySingleton<PlansController>(
      () => PlansController(
        injector<GetPlansUseCase>(),
        injector<GetUserPlanUseCase>(),
        injector<GetSubscriptionUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<CheckoutController>()) {
    injector.registerLazySingleton<CheckoutController>(
      () => CheckoutController(
        injector<GetBillingCustomerUseCase>(),
        injector<SaveBillingCustomerUseCase>(),
        injector<SubscribeUseCase>(),
        injector<ChangePlanUseCase>(),
        injector<GetSubscriptionUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<SubscriptionController>()) {
    injector.registerLazySingleton<SubscriptionController>(
      () => SubscriptionController(
        injector<GetSubscriptionUseCase>(),
        injector<GetPaymentHistoryUseCase>(),
        injector<PreviewPlanChangeUseCase>(),
        injector<ChangePlanUseCase>(),
        injector<CancelSubscriptionUseCase>(),
        injector<ReactivateSubscriptionUseCase>(),
        injector<RetryPaymentUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<PaymentMethodsController>()) {
    injector.registerLazySingleton<PaymentMethodsController>(
      () => PaymentMethodsController(
        injector<GetPaymentMethodsUseCase>(),
        injector<AddPaymentMethodUseCase>(),
        injector<SetDefaultPaymentMethodUseCase>(),
        injector<RemovePaymentMethodUseCase>(),
      ),
    );
  }

  // Compra interna (iOS): quem cobra é decidido num ponto só (o resolver).
  if (!injector.isRegistered<PaymentProviderResolver>()) {
    injector.registerLazySingleton<PaymentProviderResolver>(
      PaymentProviderResolver.new,
    );
  }
  if (!injector.isRegistered<IapService>()) {
    injector.registerLazySingleton<IapService>(StoreKitIapService.new);
  }
  if (!injector.isRegistered<ApplePurchaseController>()) {
    injector.registerLazySingleton<ApplePurchaseController>(
      () => ApplePurchaseController(
        iap: injector<IapService>(),
        resolver: injector<PaymentProviderResolver>(),
        register: injector<RegisterAppleTransactionUseCase>(),
        getSubscription: injector<GetSubscriptionUseCase>(),
        userId: () => injector<FlutterSecureStorage>().read(key: 'user_id'),
        rejectedStore: SecureIapRejectedStore(
          injector<FlutterSecureStorage>(),
        ),
        onSubscriptionChanged: () async {
          await Future.wait([
            injector<PlanAccessController>().load(),
            injector<PlansController>().loadPlans(),
            injector<SubscriptionController>().load(),
          ]);
        },
      ),
    );
  }
  // Compra pendente da Apple nunca cruza de um usuário para outro: limpa ao
  // sair da conta e reenvia ao entrar (login, biometria ou app já logado).
  SessionEvents.listen(
    'apple_purchases',
    onStarted: (userId) =>
        injector<ApplePurchaseController>().onSessionStarted(userId),
    onEnded: () async => injector<ApplePurchaseController>().onSessionEnded(),
  );

  // Notification Dependencies
  if (!injector.isRegistered<NotificationRemoteDatasource>()) {
    injector.registerLazySingleton<NotificationRemoteDatasource>(
      () => NotificationRemoteDatasource(injector<Dio>(), injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<NotificationRepository>()) {
    injector.registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(injector<NotificationRemoteDatasource>()),
    );
  }
  if (!injector.isRegistered<GetAllNotificationsUseCase>()) {
    injector.registerLazySingleton<GetAllNotificationsUseCase>(
      () => GetAllNotificationsUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<GetUnreadNotificationsUseCase>()) {
    injector.registerLazySingleton<GetUnreadNotificationsUseCase>(
      () => GetUnreadNotificationsUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<CountUnreadNotificationsUseCase>()) {
    injector.registerLazySingleton<CountUnreadNotificationsUseCase>(
      () => CountUnreadNotificationsUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<MarkAsReadUseCase>()) {
    injector.registerLazySingleton<MarkAsReadUseCase>(
      () => MarkAsReadUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<MarkAllAsReadUseCase>()) {
    injector.registerLazySingleton<MarkAllAsReadUseCase>(
      () => MarkAllAsReadUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<CreateNotificationUseCase>()) {
    injector.registerLazySingleton<CreateNotificationUseCase>(
      () => CreateNotificationUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<DeleteNotificationUseCase>()) {
    injector.registerLazySingleton<DeleteNotificationUseCase>(
      () => DeleteNotificationUseCase(injector<NotificationRepository>()),
    );
  }
  if (!injector.isRegistered<NotificationController>()) {
    injector.registerLazySingleton<NotificationController>(
      () => NotificationController(
        injector<GetAllNotificationsUseCase>(),
        injector<GetUnreadNotificationsUseCase>(),
        injector<CountUnreadNotificationsUseCase>(),
        injector<MarkAsReadUseCase>(),
        injector<MarkAllAsReadUseCase>(),
        injector<DeleteNotificationUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<NotificationBadgeController>()) {
    injector.registerLazySingleton<NotificationBadgeController>(
      () => NotificationBadgeController(
        injector<CountUnreadNotificationsUseCase>(),
      ),
    );
  }

  // Open Finance: tudo pela API do Leme, que fala com o Pluggy.
  if (!injector.isRegistered<OpenFinanceRemoteDataSource>()) {
    injector.registerLazySingleton<OpenFinanceRemoteDataSource>(
      () => OpenFinanceRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<OpenFinanceRepository>()) {
    injector.registerLazySingleton<OpenFinanceRepository>(
      () => OpenFinanceRepositoryImpl(injector<OpenFinanceRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<AuthenticateOpenFinanceUseCase>()) {
    injector.registerLazySingleton<AuthenticateOpenFinanceUseCase>(
      () => AuthenticateOpenFinanceUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<RestoreOpenFinanceSessionUseCase>()) {
    injector.registerLazySingleton<RestoreOpenFinanceSessionUseCase>(
      () => RestoreOpenFinanceSessionUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<GetLinkedBanksUseCase>()) {
    injector.registerLazySingleton<GetLinkedBanksUseCase>(
      () => GetLinkedBanksUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<LinkOpenFinanceItemUseCase>()) {
    injector.registerLazySingleton<LinkOpenFinanceItemUseCase>(
      () => LinkOpenFinanceItemUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<UnlinkOpenFinanceItemUseCase>()) {
    injector.registerLazySingleton<UnlinkOpenFinanceItemUseCase>(
      () => UnlinkOpenFinanceItemUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<GetOpenFinanceSyncSettingsUseCase>()) {
    injector.registerLazySingleton<GetOpenFinanceSyncSettingsUseCase>(
      () =>
          GetOpenFinanceSyncSettingsUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<SetOpenFinanceSyncEnabledUseCase>()) {
    injector.registerLazySingleton<SetOpenFinanceSyncEnabledUseCase>(
      () => SetOpenFinanceSyncEnabledUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<SyncOpenFinanceExpensesUseCase>()) {
    injector.registerLazySingleton<SyncOpenFinanceExpensesUseCase>(
      () => SyncOpenFinanceExpensesUseCase(injector<OpenFinanceRepository>()),
    );
  }
  if (!injector.isRegistered<GetOpenFinanceStatementUseCase>()) {
    injector.registerLazySingleton<GetOpenFinanceStatementUseCase>(
      () => GetOpenFinanceStatementUseCase(injector<OpenFinanceRepository>()),
    );
  }
  // Singleton: guarda quando rodou para não sincronizar a cada volta à Home.
  if (!injector.isRegistered<OpenFinanceAutoSync>()) {
    injector.registerLazySingleton<OpenFinanceAutoSync>(
      () => OpenFinanceAutoSync(injector<SyncOpenFinanceExpensesUseCase>()),
    );
  }
  // Factory: cada tela cria e descarta o seu controller.
  if (!injector.isRegistered<OpenFinanceStatementController>()) {
    injector.registerFactory<OpenFinanceStatementController>(
      () => OpenFinanceStatementController(
        injector<GetOpenFinanceStatementUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<OpenFinanceSyncController>()) {
    injector.registerFactory<OpenFinanceSyncController>(
      () => OpenFinanceSyncController(
        injector<GetOpenFinanceSyncSettingsUseCase>(),
        injector<SetOpenFinanceSyncEnabledUseCase>(),
        injector<SyncOpenFinanceExpensesUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<OpenFinanceLoginController>()) {
    injector.registerFactory<OpenFinanceLoginController>(
      () => OpenFinanceLoginController(
        injector<AuthenticateOpenFinanceUseCase>(),
        injector<RestoreOpenFinanceSessionUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<OpenFinanceAccountsController>()) {
    injector.registerFactory<OpenFinanceAccountsController>(
      () => OpenFinanceAccountsController(
        injector<GetLinkedBanksUseCase>(),
        injector<LinkOpenFinanceItemUseCase>(),
        injector<UnlinkOpenFinanceItemUseCase>(),
      ),
    );
  }

  // Credenciais do webhook do Pluggy: a API guarda o hash; o token fica no
  // armazenamento seguro do aparelho.
  if (!injector.isRegistered<OpenFinanceWebhookRemoteDataSource>()) {
    injector.registerLazySingleton<OpenFinanceWebhookRemoteDataSource>(
      () => OpenFinanceWebhookRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<OpenFinanceWebhookLocalDataSource>()) {
    injector.registerLazySingleton<OpenFinanceWebhookLocalDataSource>(
      () => OpenFinanceWebhookLocalDataSource(injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<OpenFinanceWebhookRepository>()) {
    injector.registerLazySingleton<OpenFinanceWebhookRepository>(
      () => OpenFinanceWebhookRepositoryImpl(
        injector<OpenFinanceWebhookRemoteDataSource>(),
        injector<OpenFinanceWebhookLocalDataSource>(),
      ),
    );
  }
  if (!injector.isRegistered<OpenFinanceWebhookController>()) {
    injector.registerFactory<OpenFinanceWebhookController>(
      () => OpenFinanceWebhookController(
        injector<OpenFinanceWebhookRepository>(),
        injector<BiometricService>(),
      ),
    );
  }

  // Push (Firebase Cloud Messaging): a API avisa dos gastos novos do Open
  // Finance. Sem o Firebase no .env, fica desligado.
  if (!injector.isRegistered<PushMessagingDataSource>()) {
    injector.registerLazySingleton<PushMessagingDataSource>(
      FirebasePushMessagingDataSource.new,
    );
  }
  if (!injector.isRegistered<DeviceRemoteDataSource>()) {
    injector.registerLazySingleton<DeviceRemoteDataSource>(
      () => DeviceRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<DeviceRepository>()) {
    injector.registerLazySingleton<DeviceRepository>(
      () => DeviceRepositoryImpl(injector<DeviceRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<RegisterDeviceUseCase>()) {
    injector.registerLazySingleton<RegisterDeviceUseCase>(
      () => RegisterDeviceUseCase(injector<DeviceRepository>()),
    );
  }
  if (!injector.isRegistered<UnregisterDeviceUseCase>()) {
    injector.registerLazySingleton<UnregisterDeviceUseCase>(
      () => UnregisterDeviceUseCase(injector<DeviceRepository>()),
    );
  }
  // Singleton: guarda o token do aparelho e as mensagens com o app aberto.
  if (!injector.isRegistered<PushNotificationsController>()) {
    injector.registerLazySingleton<PushNotificationsController>(
      () => PushNotificationsController(
        injector<PushMessagingDataSource>(),
        injector<RegisterDeviceUseCase>(),
        injector<UnregisterDeviceUseCase>(),
      ),
    );
  }
  if (!injector.isRegistered<AccountDeletionRemoteDataSource>()) {
    injector.registerLazySingleton<AccountDeletionRemoteDataSource>(
      () => AccountDeletionRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<AccountDeletionRepository>()) {
    injector.registerLazySingleton<AccountDeletionRepository>(
      () => AccountDeletionRepositoryImpl(
        injector<AccountDeletionRemoteDataSource>(),
      ),
    );
  }
  if (!injector.isRegistered<GenerateAccountDeletionTokenUseCase>()) {
    injector.registerLazySingleton<GenerateAccountDeletionTokenUseCase>(
      () => GenerateAccountDeletionTokenUseCase(
        injector<AccountDeletionRepository>(),
      ),
    );
  }
  // Factory: o token só existe enquanto a tela está aberta.
  if (!injector.isRegistered<AccountDeletionController>()) {
    injector.registerFactory<AccountDeletionController>(
      () => AccountDeletionController(
        injector<GenerateAccountDeletionTokenUseCase>(),
      ),
    );
  }

  // Telemetria: um só rastreador para o app inteiro (fila, sessão e envio).
  if (!injector.isRegistered<TelemetryRemoteDataSource>()) {
    injector.registerLazySingleton<TelemetryRemoteDataSource>(
      () => TelemetryRemoteDataSource(injector<Dio>()),
    );
  }
  if (!injector.isRegistered<TelemetryLocalDataSource>()) {
    injector.registerLazySingleton<TelemetryLocalDataSource>(
      () => TelemetryLocalDataSource(injector<FlutterSecureStorage>()),
    );
  }
  if (!injector.isRegistered<TelemetryRepository>()) {
    injector.registerLazySingleton<TelemetryRepository>(
      () => TelemetryRepositoryImpl(
        injector<TelemetryRemoteDataSource>(),
        injector<TelemetryLocalDataSource>(),
      ),
    );
  }
  if (!injector.isRegistered<GetTelemetryContextUseCase>()) {
    injector.registerLazySingleton<GetTelemetryContextUseCase>(
      () => GetTelemetryContextUseCase(injector<TelemetryRepository>()),
    );
  }
  if (!injector.isRegistered<SendTelemetryEventsUseCase>()) {
    injector.registerLazySingleton<SendTelemetryEventsUseCase>(
      () => SendTelemetryEventsUseCase(injector<TelemetryRepository>()),
    );
  }
  if (!injector.isRegistered<TelemetryTracker>()) {
    injector.registerLazySingleton<TelemetryTracker>(
      () => TelemetryTracker(
        injector<GetTelemetryContextUseCase>(),
        injector<SendTelemetryEventsUseCase>(),
      ),
    );
  }

  // Suporte ao cliente (chat): rotas /users/:userId/support do backend.
  if (!injector.isRegistered<SupportRemoteDataSource>()) {
    injector.registerLazySingleton<SupportRemoteDataSource>(
      () => SupportRemoteDataSource(
        injector<Dio>(),
        injector<FlutterSecureStorage>(),
      ),
    );
  }
  if (!injector.isRegistered<SupportRepository>()) {
    injector.registerLazySingleton<SupportRepository>(
      () => SupportRepositoryImpl(injector<SupportRemoteDataSource>()),
    );
  }
  if (!injector.isRegistered<GetSupportConversationUseCase>()) {
    injector.registerLazySingleton<GetSupportConversationUseCase>(
      () => GetSupportConversationUseCase(injector<SupportRepository>()),
    );
  }
  if (!injector.isRegistered<SendSupportMessageUseCase>()) {
    injector.registerLazySingleton<SendSupportMessageUseCase>(
      () => SendSupportMessageUseCase(injector<SupportRepository>()),
    );
  }
  if (!injector.isRegistered<MarkSupportReadUseCase>()) {
    injector.registerLazySingleton<MarkSupportReadUseCase>(
      () => MarkSupportReadUseCase(injector<SupportRepository>()),
    );
  }
  if (!injector.isRegistered<SupportController>()) {
    injector.registerLazySingleton<SupportController>(
      () => SupportController(
        injector<GetSupportConversationUseCase>(),
        injector<SendSupportMessageUseCase>(),
        injector<MarkSupportReadUseCase>(),
      ),
    );
  }
  // Conversa e rascunho nunca cruzam de um usuário para outro: limpa ao sair
  // da conta e ao começar uma sessão nova (login, biometria ou restauração).
  SessionEvents.listen(
    'support_chat',
    onStarted: (_) async => injector<SupportController>().reset(),
    onEnded: () async => injector<SupportController>().reset(),
  );
}
