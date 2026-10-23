import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../domain/entities/chart_payment_method.dart';
import 'section_card.dart';

class PaymentMethodsCard extends StatelessWidget {
  final List<ChartPaymentMethod> data;
  final String? caption;

  const PaymentMethodsCard({super.key, required this.data, this.caption});

  @override
  Widget build(BuildContext context) {
    final sorted = [...data]..sort((a, b) => b.total.compareTo(a.total));
    return SectionCard(
      title: 'Formas de pagamento',
      caption: caption,
      child: Column(
        children: [
          for (var i = 0; i < sorted.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            ShareRow(
              label: paymentOption(sorted[i].paymentMethod).label,
              icon: paymentOption(sorted[i].paymentMethod).icon,
              value: sorted[i].total,
              percentage: sorted[i].percentage,
            ),
          ],
        ],
      ),
    );
  }
}
