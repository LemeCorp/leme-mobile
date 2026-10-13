import 'package:flutter/material.dart';

import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/settings/presentation/pages/profile_page.dart';
import '../features/settings/presentation/pages/change_password_page.dart';
import '../features/patrimony/presentation/pages/patrimony_page.dart';
import '../features/loans/presentation/pages/loans_page.dart';
import '../features/plans/presentation/pages/plans_page.dart';
import '../features/finance_config/presentation/pages/finance_config_page.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/update/presentation/pages/update_available_page.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static Map<String, Widget Function(BuildContext)> get routes => {
        AppRoutes.splash: (_) => const SplashPage(),
        AppRoutes.login: (_) => const LoginPage(),
        AppRoutes.register: (_) => const RegisterPage(),
        AppRoutes.home: (_) => const HomePage(),
        AppRoutes.settings: (_) => const SettingsPage(),
        AppRoutes.financeConfig: (_) => const FinanceConfigPage(),
        AppRoutes.profile: (_) => const ProfilePage(),
        AppRoutes.changePassword: (_) => const ChangePasswordPage(),
        AppRoutes.patrimony: (_) => const PatrimonyPage(),
        AppRoutes.loans: (_) => const LoansPage(),
        AppRoutes.plans: (_) => const PlansPage(),
        AppRoutes.notifications: (_) => const NotificationsPage(),
        AppRoutes.updateAvailable: (_) => const UpdateAvailablePage(),
      };
}
