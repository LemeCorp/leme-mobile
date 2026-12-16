import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/subscription_payment.dart';
import '../../domain/services/payment_provider_resolver.dart';
import '../../domain/services/subscription_capabilities.dart';
import '../controllers/subscription_controller.dart';
import '../widgets/card_widgets.dart';
import '../widgets/subscription_layout.dart';
import '../widgets/subscription_pills.dart';

/// Tela 13: histórico de cobranças.
class PaymentHistoryPage extends StatefulWidget {
  const PaymentHistoryPage({super.key});

  @override
  State<PaymentHistoryPage> createState() => _PaymentHistoryPageState();
}

class _PaymentHistoryPageState extends State<PaymentHistoryPage> {
  final _controller = injector<SubscriptionController>();

  /// No iOS o comprovante do gateway (link externo de pagamento) não abre.
  final _canOpenInvoices = SubscriptionCapabilities(
    null,
    injector<PaymentProviderResolver>().provider,
  ).canOpenInvoiceLinks;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _controller.loadPayments(),
    );
  }

  Future<void> _openReceipt(String url) async {
    if (!_canOpenInvoices) return;
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      showLemeSnackBarOn(
        messenger,
        'Não foi possível abrir o comprovante',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final payments = _controller.payments;
        final status = _controller.paymentsStatus;
        return SubscriptionScaffold(
          header: const SubscriptionHeader(title: 'Histórico de cobranças'),
          children: [
            if (status == SubscriptionLoadStatus.loading && payments.isEmpty)
              const Center(child: LemeLoader())
            else if (status == SubscriptionLoadStatus.error)
              LemeErrorState(
                message: _controller.errorMessage ?? 'Erro ao carregar',
                onRetry: _controller.loadPayments,
              )
            else if (payments.isEmpty)
              const LemeEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Nenhuma cobrança ainda',
                message: 'As cobranças da sua assinatura aparecem aqui.',
              )
            else
              LemeGroup(
                children: [
                  for (final payment in payments)
                    _PaymentRow(
                      payment: payment,
                      onReceipt: _canOpenInvoices ? _openReceipt : null,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final SubscriptionPayment payment;
  final ValueChanged<String>? onReceipt;

  const _PaymentRow({required this.payment, required this.onReceipt});

  @override
  Widget build(BuildContext context) {
    final title = payment.kind == PaymentKind.proration
        ? 'Upgrade · proporcional'
        : 'Mensalidade';
    final card = payment.cardLast4 == null
        ? ''
        : ' · ${cardBrandName(payment.cardBrand ?? '')} '
              '•••• ${payment.cardLast4}';
    final receipt = onReceipt == null ? null : payment.invoiceUrl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.rowTitle),
                const SizedBox(height: 3),
                Text(
                  '${formatDate(payment.dueDate)}$card',
                  style: AppTextStyles.caption,
                ),
                if (receipt != null &&
                    (payment.isPaid ||
                        payment.status == PaymentStatus.refunded))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SubscriptionLink(
                      label: 'Ver comprovante',
                      fontSize: 13,
                      onPressed: () => onReceipt!(receipt),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatMoney(payment.amount), style: AppTextStyles.rowValue),
              const SizedBox(height: 6),
              PaymentStatusPill(status: payment.status),
            ],
          ),
        ],
      ),
    );
  }
}
