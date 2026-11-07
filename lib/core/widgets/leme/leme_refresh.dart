import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../brand/leme_wheel.dart';
import 'leme_glass.dart';

enum _RefreshMode { idle, drag, refreshing, done }

/// "Puxar para atualizar" do Leme: no lugar do círculo do Material, o timão
/// desce girando conforme o dedo puxa e continua girando até [onRefresh] terminar.
///
/// Funciona com a física do Android (a lista trava no topo e emite overscroll)
/// e do iOS (a lista estica além do topo). Como o [RefreshIndicator], o [child]
/// precisa ser uma lista rolável que ocupe a área toda.
class LemeRefreshIndicator extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const LemeRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  State<LemeRefreshIndicator> createState() => _LemeRefreshIndicatorState();
}

class _LemeRefreshIndicatorState extends State<LemeRefreshIndicator>
    with TickerProviderStateMixin {
  /// Distância (já amortecida) em que soltar dispara a atualização.
  static const _threshold = 72.0;
  static const _maxExtent = 110.0;

  /// Quanto o indicador anda para cada pixel puxado.
  static const _dragRatio = 0.5;
  static const _badgeSize = 40.0;

  /// Voltas do timão por pixel de descida enquanto o dedo puxa.
  static const _turnsPerPixel = 0.5 / _threshold;

  late final AnimationController _extent = AnimationController(
    vsync: this,
    upperBound: _maxExtent,
    duration: const Duration(milliseconds: 200),
  );

  /// Giro contínuo durante a atualização, no mesmo ritmo do [LemeLoader].
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  _RefreshMode _mode = _RefreshMode.idle;
  double _dragOffset = 0;
  bool _armed = false;

  /// Ângulo em que o timão estava ao soltar; o giro continua dali, sem pulo.
  double _releaseTurns = 0;

  @override
  void dispose() {
    _extent.dispose();
    _spin.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (_mode == _RefreshMode.refreshing || _mode == _RefreshMode.done) {
      return false;
    }

    if (n is ScrollStartNotification &&
        n.dragDetails != null &&
        n.metrics.extentBefore == 0) {
      _extent.stop();
      _mode = _RefreshMode.drag;
      _dragOffset = _extent.value / _dragRatio;
      _armed = false;
      return false;
    }

    if (_mode != _RefreshMode.drag) return false;

    // O dedo saiu da tela: a próxima notificação já vem sem `dragDetails`
    // (a lista começa a voltar sozinha). Decide aqui, sem esperar a lista parar.
    final released = n is ScrollEndNotification ||
        (n is ScrollUpdateNotification && n.dragDetails == null) ||
        (n is OverscrollNotification && n.dragDetails == null);
    if (released) {
      _release();
      return false;
    }

    if (n is ScrollUpdateNotification) {
      final metrics = n.metrics;
      if (metrics.pixels < metrics.minScrollExtent) {
        // iOS: a lista estica além do topo. A física já amortece a esticada,
        // então ela não passa pelo [_dragRatio] de novo.
        _dragOffset = (metrics.minScrollExtent - metrics.pixels) / _dragRatio;
      } else if (_dragOffset > 0) {
        // Android: o usuário empurra de volta para cima depois de puxar.
        _dragOffset = math.max(0, _dragOffset - (n.scrollDelta ?? 0));
      }
    } else if (n is OverscrollNotification) {
      // Android: a lista trava no topo e o excesso chega como overscroll.
      _dragOffset = math.max(0, _dragOffset - n.overscroll);
    }

    _extent.value = math.min(_dragOffset * _dragRatio, _maxExtent);
    final armed = _extent.value >= _threshold;
    if (armed && !_armed) HapticFeedback.selectionClick();
    _armed = armed;
    return false;
  }

  /// Enquanto o timão é puxado, esconde o brilho/esticada do overscroll.
  bool _onOverscrollIndicator(OverscrollIndicatorNotification n) {
    if (n.depth == 0 && n.leading && _mode == _RefreshMode.drag) {
      n.disallowIndicator();
    }
    return false;
  }

  Future<void> _release() async {
    if (_extent.value < _threshold) {
      _mode = _RefreshMode.idle;
      await _extent.animateBack(0);
      return;
    }

    _releaseTurns = _extent.value * _turnsPerPixel;
    setState(() => _mode = _RefreshMode.refreshing);
    if (!MediaQuery.disableAnimationsOf(context)) _spin.repeat();
    _extent.animateTo(_threshold, curve: Curves.easeOut);

    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() => _mode = _RefreshMode.done);
        await _extent.animateBack(0, curve: Curves.easeIn);
        _spin
          ..stop()
          ..value = 0;
        if (mounted) setState(() => _mode = _RefreshMode.idle);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: NotificationListener<OverscrollIndicatorNotification>(
            onNotification: _onOverscrollIndicator,
            child: widget.child,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([_extent, _spin]),
              builder: (context, _) {
                final extent = _extent.value;
                if (extent == 0) return const SizedBox.shrink();

                final spinning = _mode == _RefreshMode.refreshing ||
                    _mode == _RefreshMode.done;
                // Puxando, o timão gira junto com o dedo (sem parar no ponto
                // de soltar); atualizando, continua do ângulo em que estava.
                final turns = spinning
                    ? _releaseTurns + _spin.value
                    : extent * _turnsPerPixel;

                return Transform.translate(
                  offset: Offset(0, extent - _badgeSize),
                  child: Center(
                    child: Opacity(
                      opacity: (extent / _threshold).clamp(0.0, 1.0),
                      child: _buildBadge(turns, refreshing: spinning),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(double turns, {required bool refreshing}) {
    if (LiquidGlass.enabled) {
      return Semantics(
        label: refreshing ? 'Atualizando' : null,
        child: LemeGlass(
          shape: const CircleBorder(),
          style: LemeGlassStyle.chrome,
          shadow: true,
          child: SizedBox.square(
            dimension: _badgeSize,
            child: Center(
              child: RepaintBoundary(child: LemeWheel(size: 24, turns: turns)),
            ),
          ),
        ),
      );
    }
    return Semantics(
      label: refreshing ? 'Atualizando' : null,
      child: Container(
        width: _badgeSize,
        height: _badgeSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.elevado,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.linha),
          boxShadow: const [
            BoxShadow(color: AppColors.scrim, blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: RepaintBoundary(child: LemeWheel(size: 24, turns: turns)),
      ),
    );
  }
}
