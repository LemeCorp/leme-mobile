import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/checkout_controller.dart';
import '../subscription_navigation.dart';

/// Tela 06: cobrança em andamento. Não deixa voltar enquanto processa.
class CheckoutProcessingPage extends StatefulWidget {
  const CheckoutProcessingPage({super.key});

  @override
  State<CheckoutProcessingPage> createState() => _CheckoutProcessingPageState();
}

class _CheckoutProcessingPageState extends State<CheckoutProcessingPage> {
  final _controller = injector<CheckoutController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _process());
  }

  Future<void> _process() async {
    await _controller.confirm();
    if (!mounted) return;

    switch (_controller.status) {
      case CheckoutStatus.success:
        Navigator.pushReplacementNamed(context, AppRoutes.checkoutSuccess);
      case CheckoutStatus.refused:
        Navigator.pushReplacementNamed(context, AppRoutes.checkoutRefused);
      case CheckoutStatus.error:
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        showLemeSnackBarOn(
          messenger,
          _controller.failure?.message ?? 'Não foi possível concluir',
          error: true,
        );
      case CheckoutStatus.pending ||
          CheckoutStatus.processing ||
          CheckoutStatus.idle:
        setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _controller.status == CheckoutStatus.pending;
    return PopScope(
      canPop: pending,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: pending ? const _Pending() : const _Processing(),
                  ),
                ),
                if (pending)
                  LemePrimaryButton(
                    label: 'Ver minha assinatura',
                    onPressed: () => openMySubscription(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Processing extends StatelessWidget {
  const _Processing();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: CircularProgressIndicator(
            strokeWidth: 6,
            color: AppColors.lataoClaro,
            backgroundColor: AppColors.linha,
            semanticsLabel: 'Carregando',
          ),
        ),
        SizedBox(height: 22),
        _Message(
          title: 'Processando pagamento',
          message:
              'Estamos confirmando com o seu banco. Isso leva alguns '
              'segundos, não feche o app.',
        ),
      ],
    );
  }
}

class _Pending extends StatelessWidget {
  const _Pending();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LemeIconBox(
          icon: Icons.hourglass_top_rounded,
          size: 72,
          iconSize: 34,
          radius: 24,
        ),
        SizedBox(height: 22),
        _Message(
          title: 'Pagamento em análise',
          message:
              'O banco ainda está confirmando a cobrança. Avisamos você '
              'assim que for aprovada.',
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String message;

  const _Message({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.marfim,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: AppTextStyles.body),
      ],
    );
  }
}
