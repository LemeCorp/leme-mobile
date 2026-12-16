import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Pede a senha da conta quando o aparelho não tem biometria nem bloqueio.
/// [verify] devolve `null` se a senha confere ou o texto do erro; a sheet fica
/// aberta mostrando o erro. Devolve `true` só quando a senha confere.
Future<bool> showOpenFinanceWebhookPasswordSheet(
  BuildContext context,
  Future<String?> Function(String password) verify,
) async {
  final ok = await showLemeSheet<bool>(
    context,
    builder: (_) => OpenFinanceWebhookPasswordSheet(verify: verify),
  );
  return ok == true;
}

class OpenFinanceWebhookPasswordSheet extends StatefulWidget {
  final Future<String?> Function(String password) verify;

  const OpenFinanceWebhookPasswordSheet({super.key, required this.verify});

  @override
  State<OpenFinanceWebhookPasswordSheet> createState() =>
      _OpenFinanceWebhookPasswordSheetState();
}

class _OpenFinanceWebhookPasswordSheetState
    extends State<OpenFinanceWebhookPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _checking = false;
  String? _requestError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    _requestError = null;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _checking = true);

    final error = await widget.verify(_controller.text);
    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _checking = false;
      _requestError = error;
    });
    _formKey.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Confirme sua senha',
      footer: LemePrimaryButton(
        label: 'Continuar',
        loading: _checking,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Este aparelho não tem biometria nem bloqueio de tela. Digite a '
              'senha da sua conta para ver as credenciais do webhook.',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 20),
            LemeTextField(
              label: 'Senha',
              controller: _controller,
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscure,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onChanged: (_) => _requestError = null,
              onSubmitted: (_) => _submit(),
              validator: (value) {
                if (_requestError != null) return _requestError;
                if (value == null || value.isEmpty) return 'Digite a senha';
                return null;
              },
              suffix: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: IconButton(
                  tooltip: _obscure ? 'Mostrar senha' : 'Ocultar senha',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: AppColors.cinza,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
