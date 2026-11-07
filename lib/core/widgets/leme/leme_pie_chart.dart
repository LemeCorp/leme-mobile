import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'leme_indicators.dart';

/// Gráfico de pizza em anel: fatias proporcionais, em sentido horário a partir
/// do topo, com [center] no meio. Tocar numa fatia a destaca, e tocar de novo
/// desfaz. Sempre acompanhado de legenda: a cor sozinha não identifica a parte.
///
/// Espera apenas [segments] com valor positivo.
class LemePieChart extends StatelessWidget {
  final List<LemeBarSegment> segments;
  final int? selectedIndex;
  final ValueChanged<int?>? onSelected;
  final Widget? center;
  final double size;

  const LemePieChart({
    super.key,
    required this.segments,
    this.selectedIndex,
    this.onSelected,
    this.center,
    this.size = 132,
  });

  static const _thickness = 20.0;

  /// Quanto a fatia destacada cresce para fora. O anel desenha com essa folga
  /// para o destaque não passar da área do gráfico.
  static const _selectedGrowth = 4.0;
  static const _gap = 2.0;
  static const _cornerRadius = 4.0;
  static const _startAtTop = -90.0;
  static const _animation = Duration(milliseconds: 250);

  double get _holeRadius => size / 2 - _thickness - _selectedGrowth;

  void _onTouch(FlTouchEvent event, PieTouchResponse? response) {
    if (onSelected == null || event is! FlTapUpEvent) return;
    final index = response?.touchedSection?.touchedSectionIndex ?? -1;
    onSelected!(index < 0 || index == selectedIndex ? null : index);
  }

  PieChartSectionData _section(int index, LemeBarSegment segment) {
    final selected = index == selectedIndex;
    return PieChartSectionData(
      value: segment.value,
      color: segment.color,
      radius: selected ? _thickness + _selectedGrowth : _thickness,
      cornerRadius: _cornerRadius,
      showTitle: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              startDegreeOffset: _startAtTop,
              sectionsSpace: _gap,
              centerSpaceRadius: _holeRadius,
              pieTouchData: PieTouchData(touchCallback: _onTouch),
              sections: [
                for (final (index, segment) in segments.indexed)
                  _section(index, segment),
              ],
            ),
            duration: animate ? _animation : Duration.zero,
            curve: Curves.easeOutCubic,
          ),
          if (center != null)
            IgnorePointer(
              child: SizedBox(width: _holeRadius * 2 - 12, child: center),
            ),
        ],
      ),
    );
  }
}
