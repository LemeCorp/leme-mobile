import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class _NavItem {
  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem(this.index, this.label, this.icon, this.selectedIcon);
}

/// Navegação principal: Início, Cartões, adicionar, Fixas e Relatórios.
class HomeBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final VoidCallback onAddTapped;

  const HomeBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.onAddTapped,
  });

  static const _left = [
    _NavItem(0, 'Início', Icons.home_outlined, Icons.home_rounded),
    _NavItem(1, 'Cartões', Icons.credit_card_outlined, Icons.credit_card_rounded),
  ];

  static const _right = [
    _NavItem(3, 'Fixas', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
    _NavItem(4, 'Relatórios', Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.navegacao,
        border: Border(top: BorderSide(color: AppColors.divisor)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final item in _left) Expanded(child: _buildItem(item)),
              Expanded(child: Center(child: _buildAddButton())),
              for (final item in _right) Expanded(child: _buildItem(item)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(_NavItem item) {
    final selected = selectedIndex == item.index;
    final color = selected ? AppColors.marfim : AppColors.inativo;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onItemTapped(item.index),
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? item.selectedIcon : item.icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return Tooltip(
      message: 'Adicionar despesa',
      child: Material(
        color: AppColors.marfim,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onAddTapped,
          borderRadius: BorderRadius.circular(18),
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.add_rounded, size: 26, color: AppColors.background),
          ),
        ),
      ),
    );
  }
}
