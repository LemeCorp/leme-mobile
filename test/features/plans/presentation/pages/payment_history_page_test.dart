import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/payment_history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';

/// O link da fatura do gateway (Asaas) só aparece onde o cartão é a forma de
/// pagar. No iOS ele não é mostrado nem aberto.
void main() {
  late FakeSubscriptionRepository repository;

  Future<void> open(WidgetTester tester, TargetPlatform platform) async {
    GetIt.instance.registerSingleton<PaymentProviderResolver>(
      PaymentProviderResolver(platform: () => platform),
    );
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
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const PaymentHistoryPage()),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repository = FakeSubscriptionRepository()
      ..payments = [
        buildPayment(invoiceUrl: 'https://www.asaas.com/i/abc123'),
        buildPayment(
          status: PaymentStatus.refunded,
          invoiceUrl: 'https://www.asaas.com/i/def456',
        ),
      ];
  });

  tearDown(() => GetIt.instance.reset());

  testWidgets('Android: mostra "Ver comprovante" como sempre', (tester) async {
    await open(tester, TargetPlatform.android);

    expect(find.text('Mensalidade'), findsNWidgets(2));
    expect(find.text('Ver comprovante'), findsNWidgets(2));
  });

  testWidgets('iOS: a cobrança aparece, o link da fatura não', (tester) async {
    await open(tester, TargetPlatform.iOS);

    expect(find.text('Mensalidade'), findsNWidgets(2));
    expect(find.text('Ver comprovante'), findsNothing);
  });

  testWidgets('Android sem link na cobrança não mostra o atalho', (
    tester,
  ) async {
    repository.payments = [buildPayment()];
    await open(tester, TargetPlatform.android);

    expect(find.text('Mensalidade'), findsOneWidget);
    expect(find.text('Ver comprovante'), findsNothing);
  });
}
