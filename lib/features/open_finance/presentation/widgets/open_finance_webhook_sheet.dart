import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../controllers/open_finance_webhook_controller.dart';
import 'open_finance_webhook_help_sheet.dart';
import 'open_finance_webhook_password_sheet.dart';

/// Abre a sheet das credenciais do webhook. Quem chama cria o [controller] e
/// o descarta quando a sheet fecha (o token some da memória junto).
Future<void> showOpenFinanceWebhookSheet(
  BuildContext context,
  OpenFinanceWebhookController controller,
) {
  return showLemeSheet<void>(
    context,
    builder: (_) => OpenFinanceWebhookSheet(controller: controller),
  );
}

/// O "?" do topo: aparece em todos os estados da sheet.
const _helpActions = <Widget>[OpenFinanceWebhookHelpButton()];

class OpenFinanceWebhookSheet extends StatefulWidget {
  final OpenFinanceWebhookController controller;

  const OpenFinanceWebhookSheet({super.key, required this.controller});

  @override
  State<OpenFinanceWebhookSheet> createState() =>
      _OpenFinanceWebhookSheetState();
}

class _OpenFinanceWebhookSheetState extends State<OpenFinanceWebhookSheet> {
  OpenFinanceWebhookController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  Future<bool> _askPassword() =>
      showOpenFinanceWebhookPasswordSheet(context, _controller.verifyPassword);

  void _report(bool ok, String successMessage) {
    if (!mounted) return;
    final message = _controller.message;
    if (ok) {
      showLemeSnackBar(context, successMessage);
    } else if (message != null) {
      showLemeSnackBar(context, message, error: true);
    }
  }

  Future<void> _generate() async {
    final ok = await _controller.generate();
    _report(ok, 'Credenciais geradas');
  }

  Future<void> _regenerate() async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Gerar novas credenciais?',
      message:
          'O token atual deixa de funcionar. Depois de gerar, atualize o valor '
          'do header no painel do Pluggy.',
      confirmLabel: 'Gerar novas',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await _controller.regenerate(_askPassword);
    _report(ok, 'Novas credenciais geradas');
  }

  Future<void> _view() async {
    await _controller.view(_askPassword);
    if (!mounted) return;
    final message = _controller.message;
    if (message != null) showLemeSnackBar(context, message, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final reveal = _controller.reveal;
        final busy = _controller.busy;
        return switch (_controller.status) {
          _ when reveal != null => LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            footer: LemePrimaryButton(
              label: 'Concluir',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            child: _RevealedCredentials(
              reveal: reveal,
              onRegenerate: busy ? null : _regenerate,
            ),
          ),
          OpenFinanceWebhookStatus.loading => const LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: LemeLoader()),
            ),
          ),
          OpenFinanceWebhookStatus.noLogin => LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            child: LemeEmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Entre no Open Finance',
              message: _controller.message,
            ),
          ),
          OpenFinanceWebhookStatus.error => LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            child: LemeErrorState(
              message: _controller.message ?? 'Tente novamente.',
              onRetry: _controller.load,
            ),
          ),
          OpenFinanceWebhookStatus.noCredentials => LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            footer: LemePrimaryButton(
              label: 'Gerar credenciais',
              icon: Icons.vpn_key_outlined,
              loading: busy,
              onPressed: _generate,
            ),
            child: const Text(
              'O webhook avisa o Leme na hora em que o Pluggy recebe um gasto '
              'novo. Gere as credenciais e copie para o painel do Pluggy. O '
              'token é mostrado uma vez e fica guardado só neste aparelho.',
              style: AppTextStyles.body,
            ),
          ),
          OpenFinanceWebhookStatus.ready => LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            footer: LemePrimaryButton(
              label: 'Visualizar credenciais',
              icon: Icons.visibility_outlined,
              loading: busy,
              onPressed: _view,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Suas credenciais estão guardadas neste aparelho. Para ver '
                  'o token, confirme que é você.',
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 16),
                LemeSecondaryButton(
                  label: 'Gerar novas credenciais',
                  icon: Icons.autorenew_rounded,
                  onPressed: busy ? null : _regenerate,
                ),
              ],
            ),
          ),
          OpenFinanceWebhookStatus.lostToken => LemeSheet(
            title: 'Credenciais do webhook',
            actions: _helpActions,
            footer: LemePrimaryButton(
              label: 'Gerar novas credenciais',
              icon: Icons.autorenew_rounded,
              loading: busy,
              onPressed: _regenerate,
            ),
            child: const _Warning(
              'Essas credenciais foram geradas em outro aparelho ou o app foi '
              'reinstalado. Por segurança elas não podem ser recuperadas.',
            ),
          ),
        };
      },
    );
  }
}

class _Warning extends StatelessWidget {
  final String text;

  const _Warning(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          size: 20,
          color: AppColors.warning,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ],
    );
  }
}

class _RevealedCredentials extends StatefulWidget {
  final OpenFinanceWebhookReveal reveal;
  final VoidCallback? onRegenerate;

  const _RevealedCredentials({required this.reveal, this.onRegenerate});

  @override
  State<_RevealedCredentials> createState() => _RevealedCredentialsState();
}

class _RevealedCredentialsState extends State<_RevealedCredentials> {
  bool _showToken = false;

  static const _hidden = '••••••••••••••••••••••••';

  @override
  Widget build(BuildContext context) {
    final reveal = widget.reveal;
    final url = reveal.webhookUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LemeGroup(
          children: [
            if (url != null)
              _CopyRow(label: 'URL do webhook', value: url)
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: _Warning('Endereço público da API indisponível'),
              ),
            _CopyRow(label: 'Nome do header', value: reveal.headerName),
            _CopyRow(label: 'Evento', value: reveal.event),
            _CopyRow(
              label: 'Token',
              value: reveal.token,
              display: _showToken ? reveal.token : _hidden,
              trailing: IconButton(
                tooltip: _showToken ? 'Ocultar token' : 'Mostrar token',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _showToken = !_showToken),
                icon: Icon(
                  _showToken
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.cinza,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Como configurar no Pluggy', style: AppTextStyles.cardTitle),
        const SizedBox(height: 8),
        _Step(1, 'Acesse dashboard.pluggy.ai.'),
        const _Step(
          2,
          'Vá em Applications, escolha sua aplicação, Configure e Webhooks.',
        ),
        _Step(3, 'Crie um webhook para o evento ${reveal.event}.'),
        const _Step(4, 'Cole a URL do webhook.'),
        _Step(
          5,
          'Adicione o header ${reveal.headerName} com o valor do token.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Só o dono (Owner) da conta do Pluggy consegue editar o header.',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 16),
        LemeSecondaryButton(
          label: 'Gerar novas credenciais',
          icon: Icons.autorenew_rounded,
          onPressed: widget.onRegenerate,
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text('$number.', style: AppTextStyles.label),
          ),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}

/// Linha que copia [value] ao toque, mesmo quando [display] o esconde.
class _CopyRow extends StatelessWidget {
  final String label;
  final String value;
  final String? display;
  final Widget? trailing;

  const _CopyRow({
    required this.label,
    required this.value,
    this.display,
    this.trailing,
  });

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    showLemeSnackBar(context, '$label copiado');
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: 'Toque para copiar',
      child: InkWell(
        onTap: () => _copy(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTextStyles.label),
                    const SizedBox(height: 3),
                    Text(
                      display ?? value,
                      style: AppTextStyles.rowValue.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              ?trailing,
              const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.copy_rounded,
                  size: 16,
                  color: AppColors.seta,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
