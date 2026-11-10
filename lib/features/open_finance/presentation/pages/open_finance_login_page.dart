import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/open_finance_login_controller.dart';

class OpenFinanceLoginPage extends StatefulWidget {
  const OpenFinanceLoginPage({super.key});

  @override
  State<OpenFinanceLoginPage> createState() => _OpenFinanceLoginPageState();
}

class _OpenFinanceLoginPageState extends State<OpenFinanceLoginPage> {
  final _controller = OpenFinanceLoginController();
  final _formKey = GlobalKey<FormState>();
  final _clientIdController = TextEditingController();
  final _clientSecretController = TextEditingController();
  bool _obscureSecret = true;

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

    await _controller.login(
      clientId: _clientIdController.text,
      clientSecret: _clientSecretController.text,
    );
    if (!mounted) return;

    if (_controller.status == OpenFinanceLoginStatus.success) {
      Navigator.pushReplacementNamed(context, AppRoutes.openFinanceAccounts);
    }
  }

  String? _required(String? value, String field) =>
      value == null || value.trim().isEmpty ? '$field é obrigatório' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open Finance')),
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
                        const Text(
                          'Entre com o Client ID e o Client Secret da sua integração para acessar suas contas.',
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
                        label: 'Entrar',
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
