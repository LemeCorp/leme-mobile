import 'package:flutter/material.dart';

import '../di/injector.dart';
import '../features/account_deletion/presentation/pages/delete_account_page.dart';
import '../features/plans/domain/services/payment_provider_resolver.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/budget/domain/entities/budget_overview.dart';
import '../features/budget/presentation/pages/budget_editor_page.dart';
import '../features/budget/presentation/pages/budget_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/support/presentation/pages/support_page.dart';
import '../features/settings/presentation/pages/profile_page.dart';
import '../features/settings/presentation/pages/change_password_page.dart';
import '../features/patrimony/presentation/pages/patrimony_page.dart';
import '../features/loans/presentation/pages/loans_page.dart';
import '../features/open_finance/domain/entities/open_finance_account.dart';
import '../features/open_finance/domain/entities/open_finance_bank.dart';
import '../features/open_finance/domain/entities/open_finance_session.dart';
import '../features/open_finance/presentation/pages/open_finance_account_detail_page.dart';
import '../features/open_finance/presentation/pages/open_finance_accounts_page.dart';
import '../features/open_finance/presentation/pages/open_finance_bank_page.dart';
import '../features/open_finance/presentation/pages/open_finance_entry_page.dart';
import '../features/open_finance/presentation/pages/open_finance_login_page.dart';
import '../features/plans/presentation/pages/add_payment_method_page.dart';
import '../features/plans/presentation/pages/cancel_subscription_page.dart';
import '../features/plans/presentation/pages/change_plan_page.dart';
import '../features/plans/presentation/pages/checkout_card_page.dart';
import '../features/plans/presentation/pages/checkout_holder_page.dart';
import '../features/plans/presentation/pages/checkout_processing_page.dart';
import '../features/plans/presentation/pages/checkout_refused_page.dart';
import '../features/plans/presentation/pages/checkout_review_page.dart';
import '../features/plans/presentation/pages/checkout_success_page.dart';
import '../features/plans/presentation/pages/my_subscription_page.dart';
import '../features/plans/presentation/pages/payment_history_page.dart';
import '../features/plans/presentation/pages/payment_methods_page.dart';
import '../features/plans/presentation/pages/plans_page.dart';
import '../features/finance_config/presentation/pages/finance_config_page.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/update/presentation/pages/update_available_page.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  /// Telas de cartão (checkout, trocar de plano, formas de pagamento) não
  /// existem no iOS: quem chegar nelas cai na tela de planos, que lá compra
  /// pela Apple. Rota nova de cobrança por cartão deve passar por aqui.
  static Widget Function(BuildContext) _cardOnly(Widget Function() page) =>
      (_) => injector<PaymentProviderResolver>().usesApple
          ? const PlansPage()
          : page();

  static Map<String, Widget Function(BuildContext)> get routes => {
        AppRoutes.splash: (_) => const SplashPage(),
        AppRoutes.login: (_) => const LoginPage(),
        AppRoutes.register: (_) => const RegisterPage(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordPage(),
        AppRoutes.home: (_) => const HomePage(),
        AppRoutes.settings: (_) => const SettingsPage(),
        AppRoutes.financeConfig: (_) => const FinanceConfigPage(),
        AppRoutes.profile: (_) => const ProfilePage(),
        AppRoutes.changePassword: (_) => const ChangePasswordPage(),
        AppRoutes.deleteAccount: (_) => const DeleteAccountPage(),
        AppRoutes.patrimony: (_) => const PatrimonyPage(),
        AppRoutes.loans: (_) => const LoansPage(),
        AppRoutes.budget: (_) => const BudgetPage(),
        AppRoutes.budgetEditor: (context) => BudgetEditorPage(
              overview:
                  ModalRoute.of(context)!.settings.arguments! as BudgetOverview,
            ),
        // Sem argumentos, entra sozinho com o login guardado; com a sessão,
        // abre o login preenchido para editar.
        AppRoutes.openFinance: (context) {
          final session = ModalRoute.of(context)!.settings.arguments
              as OpenFinanceSession?;
          return session == null
              ? const OpenFinanceEntryPage()
              : OpenFinanceLoginPage(initialSession: session);
        },
        AppRoutes.openFinanceAccounts: (context) => OpenFinanceAccountsPage(
              session: ModalRoute.of(context)!.settings.arguments!
                  as OpenFinanceSession,
            ),
        AppRoutes.openFinanceBank: (context) => OpenFinanceBankPage(
              bank: ModalRoute.of(context)!.settings.arguments!
                  as OpenFinanceBank,
            ),
        AppRoutes.openFinanceAccountDetail: (context) {
          final (bank, account) = ModalRoute.of(context)!.settings.arguments!
              as (OpenFinanceBank, OpenFinanceAccount);
          return OpenFinanceAccountDetailPage(bank: bank, account: account);
        },
        AppRoutes.plans: (_) => const PlansPage(),
        AppRoutes.checkoutHolder: _cardOnly(() => const CheckoutHolderPage()),
        AppRoutes.checkoutCard: _cardOnly(() => const CheckoutCardPage()),
        AppRoutes.checkoutReview: _cardOnly(() => const CheckoutReviewPage()),
        AppRoutes.checkoutProcessing: _cardOnly(
          () => const CheckoutProcessingPage(),
        ),
        AppRoutes.checkoutSuccess: _cardOnly(() => const CheckoutSuccessPage()),
        AppRoutes.checkoutRefused: _cardOnly(() => const CheckoutRefusedPage()),
        AppRoutes.mySubscription: (_) => const MySubscriptionPage(),
        AppRoutes.changePlan: _cardOnly(() => const ChangePlanPage()),
        AppRoutes.paymentMethods: _cardOnly(() => const PaymentMethodsPage()),
        AppRoutes.addPaymentMethod: _cardOnly(
          () => const AddPaymentMethodPage(),
        ),
        AppRoutes.billingHolder: _cardOnly(
          () => const CheckoutHolderPage(standalone: true),
        ),
        AppRoutes.paymentHistory: (_) => const PaymentHistoryPage(),
        AppRoutes.cancelSubscription: (_) => const CancelSubscriptionPage(),
        AppRoutes.notifications: (_) => const NotificationsPage(),
        AppRoutes.support: (_) => const SupportPage(),
        AppRoutes.updateAvailable: (_) => const UpdateAvailablePage(),
      };
}
