import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/billing_customer.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/billing_usecases.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/checkout_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/payment_methods_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/add_payment_method_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/checkout_holder_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/checkout_review_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/my_subscription_page.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';
import '../../iap_fakes.dart';

Widget _app(Widget page) => MaterialApp(theme: AppTheme.dark, home: page);

/// Registra o resolvedor de plataforma e a compra pela Apple (loja falsa).
void _registerPayments(
  FakeSubscriptionRepository repository, {
  TargetPlatform platform = TargetPlatform.android,
  FakeIapService? iap,
}) {
  final resolver = PaymentProviderResolver(platform: () => platform);
  GetIt.instance.registerSingleton<PaymentProviderResolver>(resolver);
  GetIt.instance.registerSingleton<ApplePurchaseController>(
    ApplePurchaseController(
      iap: iap ?? FakeIapService(),
      resolver: resolver,
      register: RegisterAppleTransactionUseCase(repository),
      getSubscription: GetSubscriptionUseCase(repository),
      userId: () async => 'u1',
    ),
  );
}

void main() {
  late FakeSubscriptionRepository repository;

  setUp(() {
    repository = FakeSubscriptionRepository();
    _registerPayments(repository);
    GetIt.instance.registerSingleton<SubscriptionController>(
      SubscriptionController(
        GetSubscriptionUseCase(repository),
        GetPaymentHistoryUseCase(repository),
        PreviewPlanChangeUseCase(repository),
        ChangePlanUseCase(repository),
        CancelSubscriptionUseCase(repository),
        ReactivateSubscriptionUseCase(repository),
        RetryPaymentUseCase(repository),
      ),
    );
  });

  tearDown(() => GetIt.instance.reset());

  group('MySubscriptionPage', () {
    testWidgets('Free convida a ver os planos', (tester) async {
      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Plano Free'), findsOneWidget);
      expect(find.text('Ver planos'), findsOneWidget);
    });

    testWidgets('ativa (tela 09)', (tester) async {
      repository.subscriptionResult = Right(buildSubscription());

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Plano Plus'), findsOneWidget);
      expect(find.text('Ativa'), findsOneWidget);
      expect(find.text('R\$ 9,90/mês'), findsOneWidget);
      expect(find.text('26/11/2026'), findsOneWidget);
      expect(find.text('Visa •••• 4242'), findsOneWidget);
      expect(find.text('Mudar de plano'), findsOneWidget);
      expect(find.text('Cancelar assinatura'), findsOneWidget);
    });

    testWidgets('pagamento pendente (tela 15)', (tester) async {
      repository.subscriptionResult = Right(
        buildSubscription(
          status: SubscriptionStatus.pastDue,
          graceUntil: DateTime(2026, 12, 3),
          openPayment: buildPayment(status: PaymentStatus.overdue),
        ),
      );

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Não conseguimos cobrar seu cartão'), findsOneWidget);
      expect(find.textContaining('até 03/12/2026'), findsOneWidget);
      expect(find.text('Pendente'), findsOneWidget);
      expect(find.text('Valor em aberto'), findsOneWidget);
      expect(find.text('Atualizar cartão'), findsOneWidget);
      expect(find.text('Tentar cobrar de novo'), findsOneWidget);
      expect(find.text('Mudar de plano'), findsNothing);
      expect(find.text('Formas de pagamento'), findsNothing);
    });

    testWidgets('cancelada oferece reativar', (tester) async {
      repository.subscriptionResult = Right(
        buildSubscription(status: SubscriptionStatus.canceled),
      );

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Cancelada'), findsOneWidget);
      expect(find.text('Acesso até'), findsOneWidget);
      expect(find.text('Reativar assinatura'), findsOneWidget);
      expect(find.text('Cancelar assinatura'), findsNothing);
    });
  });

  testWidgets('CheckoutReviewPage mostra plano, valores e cartão (tela 05)', (
    tester,
  ) async {
    final checkout =
        CheckoutController(
            GetBillingCustomerUseCase(repository),
            SaveBillingCustomerUseCase(repository),
            SubscribeUseCase(repository),
            ChangePlanUseCase(repository),
            GetSubscriptionUseCase(repository),
          )
          ..startSubscribe(plusPlan, currentPlan: freePlan)
          ..selectPaymentMethod(visa);
    GetIt.instance.registerSingleton<CheckoutController>(checkout);

    await tester.pumpWidget(_app(const CheckoutReviewPage()));
    await tester.pumpAndSettle();

    expect(find.text('Passo 3 de 3'), findsOneWidget);
    expect(find.text('Plano Plus'), findsOneWidget);
    expect(find.text('Cobrado hoje'), findsOneWidget);
    expect(find.text('•••• 4242'), findsOneWidget);
    expect(find.text('Assinar por R\$ 9,90/mês'), findsOneWidget);
  });

  group('AddPaymentMethodPage', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      GetIt.instance
        ..registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage())
        ..registerSingleton<PaymentMethodsController>(
          PaymentMethodsController(
            GetPaymentMethodsUseCase(repository),
            AddPaymentMethodUseCase(repository),
            SetDefaultPaymentMethodUseCase(repository),
            RemovePaymentMethodUseCase(repository),
          ),
        )
        ..registerSingleton<CheckoutController>(
          CheckoutController(
            GetBillingCustomerUseCase(repository),
            SaveBillingCustomerUseCase(repository),
            SubscribeUseCase(repository),
            ChangePlanUseCase(repository),
            GetSubscriptionUseCase(repository),
          ),
        );
    });

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          routes: {
            AppRoutes.addPaymentMethod: (_) => const AddPaymentMethodPage(),
            AppRoutes.billingHolder: (_) =>
                const CheckoutHolderPage(standalone: true),
          },
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.addPaymentMethod),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('com titular salvo abre direto o cartão', (tester) async {
      repository.customerResult = const Right(
        BillingCustomer(
          name: 'Maria da Silva',
          cpfCnpj: '52998224725',
          email: 'maria@email.com',
          phone: '11999998888',
          postalCode: '01310100',
          addressNumber: '123',
        ),
      );

      await open(tester);

      expect(find.text('Dados do titular'), findsNothing);
      expect(find.text('Número do cartão'), findsOneWidget);
    });

    testWidgets('sem titular pede os dados antes do cartão', (tester) async {
      await open(tester);

      expect(find.text('Dados do titular'), findsOneWidget);
      expect(find.text('Número do cartão'), findsNothing);

      final fields = find.byType(EditableText);
      const values = [
        'Maria da Silva',
        '52998224725',
        'maria@email.com',
        '11999998888',
        '01310100',
        '123',
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Dados do titular'), findsNothing);
      expect(find.text('Número do cartão'), findsOneWidget);
    });

    testWidgets('voltar dos dados do titular fecha o cartão', (tester) async {
      await open(tester);

      Navigator.of(tester.element(find.text('Dados do titular'))).pop();
      await tester.pumpAndSettle();

      expect(find.text('abrir'), findsOneWidget);
      expect(find.text('Adicionar cartão'), findsNothing);
    });
  });
}
