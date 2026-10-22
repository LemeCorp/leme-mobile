import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../domain/entities/chart_category.dart';
import 'section_card.dart';

class CategoriesCard extends StatelessWidget {
  final List<ChartCategory> data;
  final String? caption;

  const CategoriesCard({super.key, required this.data, this.caption});

  @override
  Widget build(BuildContext context) {
    final sorted = [...data]..sort((a, b) => b.total.compareTo(a.total));
    return SectionCard(
      title: 'Por categoria',
      caption: caption,
      child: Column(
        children: [
          for (var i = 0; i < sorted.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            ShareRow(
              label: categoryOption(sorted[i].category).label,
              icon: categoryOption(sorted[i].category).icon,
              value: sorted[i].total,
              percentage: sorted[i].percentage,
            ),
          ],
        ],
      ),
    );
  }
}
