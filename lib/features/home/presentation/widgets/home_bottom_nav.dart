import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme_glass.dart';

class _NavItem {
  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem(this.index, this.label, this.icon, this.selectedIcon);
}

/// Navegação principal: Início, Cartões, adicionar, Fixas e Relatórios.
/// No iOS é uma cápsula de vidro flutuante; o conteúdo rola por trás dela.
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

  /// Altura da cápsula flutuante (iOS), sem as margens.
  static const glassBarHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    if (LiquidGlass.enabled) return _buildGlass(context);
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

  /// Posição de cada aba na cápsula: as do lado esquerdo, o botão de
  /// adicionar ao centro (slot 2) e as do lado direito.
  static const _slotCount = 5;

  Widget _buildGlass(BuildContext context) {
    final selectedSlot = selectedIndex.clamp(0, _slotCount - 1);
    // Como no iOS 26: a cápsula desce até perto do indicador de início.
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: math.max(12, safeBottom - 10)),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LemeGlass(
              shape: const StadiumBorder(),
              style: LemeGlassStyle.chrome,
              shadow: true,
              child: SizedBox(
                height: glassBarHeight,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Stack(
                    children: [
                      // Lente que desliza até a aba selecionada.
                      if (selectedSlot != 2)
                        AnimatedAlign(
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutBack,
                          alignment: Alignment(-1 + selectedSlot * 0.5, 0),
                          child: const FractionallySizedBox(
                            widthFactor: 1 / _slotCount,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: LiquidGlass.fillStrong,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: LiquidGlass.handle,
                                    width: 0.8,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          for (final item in _left)
                            Expanded(child: _buildItem(item, capsule: true)),
                          Expanded(child: Center(child: _buildAddButton(circle: true))),
                          for (final item in _right)
                            Expanded(child: _buildItem(item, capsule: true)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(_NavItem item, {bool capsule = false}) {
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
        customBorder: capsule ? const StadiumBorder() : null,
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

  Widget _buildAddButton({bool circle = false}) {
    final size = circle ? 48.0 : 52.0;
    return Tooltip(
      message: 'Adicionar despesa',
      child: Material(
        color: AppColors.marfim,
        shape: circle
            ? const CircleBorder()
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: InkWell(
          onTap: onAddTapped,
          customBorder: circle
              ? const CircleBorder()
              : RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: SizedBox(
            width: size,
            height: size,
            child: const Icon(Icons.add_rounded, size: 26, color: AppColors.background),
          ),
        ),
      ),
    );
  }
}
