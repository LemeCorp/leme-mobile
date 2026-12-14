import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../controllers/account_deletion_controller.dart';

/// Configurações > Excluir conta. Gera o token que o site pede, junto com o
/// código enviado por e-mail, para apagar a conta.
/// Página do site em que a exclusão é concluída.
final Uri _deleteAccountUrl = Uri.parse('https://leme.uno/excluir-conta');

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  // Factory: o token nunca sobrevive à tela.
  final _controller = GetIt.instance<AccountDeletionController>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onGenerate() async {
    final ok = await _controller.generate();
    if (ok || !mounted) return;
    showLemeSnackBar(
      context,
      _controller.errorMessage ?? 'Não foi possível gerar o token.',
      error: true,
    );
  }

  Future<void> _onOpenSite() async {
    final opened = await launchUrl(
      _deleteAccountUrl,
      mode: LaunchMode.externalApplication,
    );
    if (opened || !mounted) return;
    showLemeSnackBar(context, 'Não foi possível abrir o site.', error: true);
  }

  Future<void> _onCopy(String token) async {
    await Clipboard.setData(ClipboardData(text: token));
    if (!mounted) return;
    showLemeSnackBar(context, 'Token copiado');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Excluir conta')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        const _WarningCard(),
                        const SizedBox(height: 16),
                        const _StepsCard(),
                        const SizedBox(height: 16),
                        LemeSecondaryButton(
                          label: 'Abrir página Excluir conta',
                          icon: Icons.open_in_new_rounded,
                          onPressed: _onOpenSite,
                        ),
                      ],
                    ),
                  ),
                  // Fora da lista: o token vale só 2 minutos e precisa estar
                  // à vista assim que é gerado, sem o usuário rolar a tela.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: _TokenArea(controller: _controller, onCopy: _onCopy),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: LemePrimaryButton(
                      label: _controller.hasActiveToken
                          ? 'Gerar novo token'
                          : 'Gerar token',
                      icon: Icons.vpn_key_outlined,
                      loading: _controller.isLoading,
                      onPressed: _onGenerate,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard();

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      padding: const EdgeInsets.all(16),
      border: const BorderSide(color: AppColors.error),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Icon(Icons.warning_amber_rounded, color: AppColors.error),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'A exclusão é permanente. Seu perfil, suas finanças, cartões, '
              'metas, orçamentos e a assinatura (que será cancelada) serão '
              'apagados e não poderão ser recuperados.',
              style: AppTextStyles.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard();

  static const _steps = [
    'No site do Leme, abra a página Excluir conta e informe o e-mail da sua '
        'conta para receber um código de 4 dígitos.',
    'Quando o código chegar, toque em Gerar token aqui.',
    'Digite o código e o token no site em até 2 minutos e confirme.',
  ];

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Como funciona', style: AppTextStyles.cardTitle),
          const SizedBox(height: 12),
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}.',
                    style: const TextStyle(
                      color: AppColors.lataoClaro,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_steps[i], style: AppTextStyles.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TokenArea extends StatelessWidget {
  final AccountDeletionController controller;
  final ValueChanged<String> onCopy;

  const _TokenArea({required this.controller, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final token = controller.token;
    if (token != null) {
      return _ActiveToken(controller: controller, token: token, onCopy: onCopy);
    }
    if (controller.expired) {
      return const _Notice(
        icon: Icons.timer_off_outlined,
        color: AppColors.warning,
        message: 'O token expirou. Gere um novo para continuar.',
      );
    }
    if (controller.status == AccountDeletionStatus.error) {
      return _Notice(
        icon: Icons.error_outline_rounded,
        color: AppColors.error,
        message: controller.errorMessage ?? 'Não foi possível gerar o token.',
      );
    }
    return const SizedBox.shrink();
  }
}

class _ActiveToken extends StatelessWidget {
  final AccountDeletionController controller;
  final String token;
  final ValueChanged<String> onCopy;

  const _ActiveToken({
    required this.controller,
    required this.token,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    // Faltando pouco, a barra e o tempo avisam em vermelho.
    final urgent = controller.secondsLeft <= 20;
    final accent = urgent ? AppColors.error : AppColors.lataoClaro;
    final grouped = '${token.substring(0, 4)} ${token.substring(4)}';

    return LemeCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text('Seu token', style: AppTextStyles.label),
          const SizedBox(height: 10),
          Text(
            grouped,
            style: AppTextStyles.display.copyWith(
              fontFamily: 'monospace',
              letterSpacing: 4,
              color: AppColors.marfim,
            ),
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: controller.progress,
            minHeight: 6,
            color: accent,
            backgroundColor: AppColors.linha,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 8),
          Text(
            'Expira em ${controller.countdownLabel}',
            style: TextStyle(color: accent, fontSize: 13),
          ),
          const SizedBox(height: 14),
          LemeSecondaryButton(
            label: 'Copiar token',
            icon: Icons.copy_rounded,
            onPressed: () => onCopy(token),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;

  const _Notice({
    required this.icon,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
