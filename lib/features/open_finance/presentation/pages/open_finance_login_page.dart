import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/open_finance_credentials.dart';
import '../controllers/open_finance_login_controller.dart';

/// Entra no Pluggy com o Client ID e o Client Secret da aplicação.
///
/// Sem [initialCredentials], entra e abre a tela de contas. Com elas, abre
/// os campos preenchidos para editar o login e fecha devolvendo as novas
/// [OpenFinanceCredentials].
class OpenFinanceLoginPage extends StatefulWidget {
  final OpenFinanceCredentials? initialCredentials;

  const OpenFinanceLoginPage({super.key, this.initialCredentials});

  @override
  State<OpenFinanceLoginPage> createState() => _OpenFinanceLoginPageState();
}

class _OpenFinanceLoginPageState extends State<OpenFinanceLoginPage> {
  final _controller = injector<OpenFinanceLoginController>();
  final _formKey = GlobalKey<FormState>();
  late final _clientIdController = TextEditingController(
    text: widget.initialCredentials?.clientId,
  );
  late final _clientSecretController = TextEditingController(
    text: widget.initialCredentials?.clientSecret,
  );
  bool _obscureSecret = true;

  bool get _editing => widget.initialCredentials != null;

  @override
  void dispose() {
    _controller.dispose();
    _clientIdController.dispose();
    _clientSecretController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    if (_controller.status == OpenFinanceLoginStatus.loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final credentials = OpenFinanceCredentials(
      clientId: _clientIdController.text.trim(),
      clientSecret: _clientSecretController.text.trim(),
    );
    await _controller.login(credentials);
    if (!mounted) return;
    if (_controller.status != OpenFinanceLoginStatus.success) {
      showLemeSnackBar(
        context,
        _controller.errorMessage ?? 'Não foi possível entrar.',
        error: true,
      );
      return;
    }

    if (_editing) {
      Navigator.pop(context, credentials);
    } else {
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.openFinanceAccounts,
        arguments: credentials,
      );
    }
  }

  String? _required(String? value, String field) =>
      value == null || value.trim().isEmpty ? '$field é obrigatório' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar login' : 'Open Finance')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        Text(
                          _editing
                              ? 'Altere o Client ID e o Client Secret da sua aplicação no Pluggy. Os bancos vinculados do mesmo Client ID continuam na lista.'
                              : 'Entre com o Client ID e o Client Secret da sua aplicação no Pluggy para acessar suas contas.',
                          style: AppTextStyles.body,
                        ),
                        const SizedBox(height: 24),
                        LemeTextField(
                          label: 'Client ID',
                          controller: _clientIdController,
                          hint: 'Cole o seu Client ID',
                          prefixIcon: Icons.badge_outlined,
                          textInputAction: TextInputAction.next,
                          validator: (v) => _required(v, 'Client ID'),
                        ),
                        const SizedBox(height: 18),
                        LemeTextField(
                          label: 'Client Secret',
                          controller: _clientSecretController,
                          hint: 'Cole o seu Client Secret',
                          prefixIcon: Icons.key_outlined,
                          obscureText: _obscureSecret,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _onLogin(),
                          suffix: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 4),
                            child: IconButton(
                              tooltip: _obscureSecret
                                  ? 'Mostrar Client Secret'
                                  : 'Ocultar Client Secret',
                              onPressed: () => setState(
                                () => _obscureSecret = !_obscureSecret,
                              ),
                              icon: Icon(
                                _obscureSecret
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 20,
                                color: AppColors.cinza,
                              ),
                            ),
                          ),
                          validator: (v) => _required(v, 'Client Secret'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: ListenableBuilder(
                      listenable: _controller,
                      builder: (context, _) => LemePrimaryButton(
                        label: _editing ? 'Salvar' : 'Entrar',
                        loading:
                            _controller.status ==
                            OpenFinanceLoginStatus.loading,
                        onPressed: _onLogin,
                      ),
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
