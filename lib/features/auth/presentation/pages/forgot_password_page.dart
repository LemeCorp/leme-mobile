import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../controllers/forgot_password_controller.dart';

/// Fluxo "Esqueci a senha": email → código → nova senha → confirmação.
/// Recebe opcionalmente o email digitado no login como argumento da rota.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _controller = GetIt.instance<ForgotPasswordController>();
  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final email = ModalRoute.of(context)?.settings.arguments;
    if (email is String) _emailController.text = email;
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showError() {
    if (!mounted) return;
    showLemeSnackBar(
      context,
      _controller.errorMessage ?? 'Algo deu errado. Tente novamente.',
      error: true,
    );
  }

  Future<void> _onSendCode() async {
    if (!(_emailFormKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final ok = await _controller.sendCode(_emailController.text.trim());
    if (!ok) return _showError();
    _codeController.clear();
  }

  Future<void> _onResendCode() async {
    final ok = await _controller.resendCode();
    if (!mounted) return;
    if (!ok) return _showError();
    _codeController.clear();
    showLemeSnackBar(context, 'Enviamos um novo código');
  }

  Future<void> _onVerifyCode() async {
    final code = _codeController.text;
    if (code.length != 6) {
      showLemeSnackBar(context, 'Digite os 6 dígitos do código', error: true);
      return;
    }
    FocusScope.of(context).unfocus();

    final ok = await _controller.verifyCode(code);
    if (!ok) return _showError();
  }

  Future<void> _onResetPassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final ok = await _controller.resetPassword(_passwordController.text);
    if (!ok) return _showError();
    _passwordController.clear();
    _confirmController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final step = _controller.step;
        final canPop = step == ForgotPasswordStep.email ||
            step == ForgotPasswordStep.done;

        return PopScope(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _controller.back();
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: const Text('Redefinir senha'),
              automaticallyImplyLeading: step != ForgotPasswordStep.done,
            ),
            body: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(step),
                      child: switch (step) {
                        ForgotPasswordStep.email => _buildEmailStep(),
                        ForgotPasswordStep.code => _buildCodeStep(),
                        ForgotPasswordStep.newPassword =>
                          _buildNewPasswordStep(),
                        ForgotPasswordStep.done => _buildDoneStep(),
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepLayout({
    required String title,
    required String description,
    required List<Widget> children,
    required Widget action,
  }) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(title, style: AppTextStyles.pageTitle),
              const SizedBox(height: 8),
              Text(description, style: AppTextStyles.body),
              const SizedBox(height: 28),
              ...children,
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: action,
        ),
      ],
    );
  }

  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: _buildStepLayout(
        title: 'Esqueceu a senha?',
        description:
            'Informe o e-mail da sua conta. Vamos enviar um código para você criar uma nova senha.',
        children: [
          LemeTextField(
            label: 'E-mail',
            hint: 'voce@email.com',
            controller: _emailController,
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _onSendCode(),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) return 'E-mail é obrigatório';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Informe um e-mail válido';
              }
              return null;
            },
          ),
        ],
        action: LemePrimaryButton(
          label: 'Enviar código',
          loading: _controller.isLoading,
          onPressed: _onSendCode,
        ),
      ),
    );
  }

  Widget _buildCodeStep() {
    final secondsLeft = _controller.secondsLeft;
    final expired = _controller.codeExpired;

    return _buildStepLayout(
      title: 'Digite o código',
      description:
          'Enviamos um código de 6 dígitos para ${_controller.email}. Ele vale por 1 minuto.',
      children: [
        LemeTextField(
          label: 'Código',
          hint: '000000',
          controller: _codeController,
          prefixIcon: Icons.pin_outlined,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofocus: true,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: (value) {
            if (value.length == 6 && !_controller.isLoading) _onVerifyCode();
          },
          onSubmitted: (_) => _onVerifyCode(),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              expired ? Icons.timer_off_outlined : Icons.timer_outlined,
              size: 18,
              color: expired ? AppColors.error : AppColors.cinza,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                expired
                    ? 'Código expirado'
                    : 'Expira em 0:${secondsLeft.toString().padLeft(2, '0')}',
                style: AppTextStyles.caption.copyWith(
                  color: expired ? AppColors.error : AppColors.cinza,
                ),
              ),
            ),
            TextButton(
              onPressed:
                  expired && !_controller.isLoading ? _onResendCode : null,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.lataoClaro,
                minimumSize: const Size(0, 44),
              ),
              child: const Text('Reenviar código'),
            ),
          ],
        ),
      ],
      action: LemePrimaryButton(
        label: 'Validar código',
        loading: _controller.isLoading,
        onPressed: expired ? null : _onVerifyCode,
      ),
    );
  }

  Widget _passwordToggle(bool obscured, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: IconButton(
        tooltip: obscured ? 'Mostrar senha' : 'Ocultar senha',
        onPressed: onTap,
        icon: Icon(
          obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
          color: AppColors.cinza,
        ),
      ),
    );
  }

  Widget _buildNewPasswordStep() {
    return Form(
      key: _passwordFormKey,
      child: _buildStepLayout(
        title: 'Crie uma nova senha',
        description:
            'Use pelo menos 6 caracteres. Uma senha que você não usa em outros apps deixa sua conta mais segura.',
        children: [
          LemeTextField(
            label: 'Nova senha',
            controller: _passwordController,
            prefixIcon: Icons.lock_reset_rounded,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            suffix: _passwordToggle(
              _obscurePassword,
              () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Nova senha é obrigatória';
              if (v.length < 6) return 'Mínimo de 6 caracteres';
              return null;
            },
          ),
          const SizedBox(height: 18),
          LemeTextField(
            label: 'Confirmar nova senha',
            controller: _confirmController,
            prefixIcon: Icons.lock_reset_rounded,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _onResetPassword(),
            suffix: _passwordToggle(
              _obscureConfirm,
              () => setState(() => _obscureConfirm = !_obscureConfirm),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirmação é obrigatória';
              if (v != _passwordController.text) return 'Senhas não conferem';
              return null;
            },
          ),
        ],
        action: LemePrimaryButton(
          label: 'Salvar nova senha',
          loading: _controller.isLoading,
          onPressed: _onResetPassword,
        ),
      ),
    );
  }

  Widget _buildDoneStep() {
    return _buildStepLayout(
      title: 'Senha alterada',
      description:
          'Sua senha foi redefinida e enviamos uma confirmação para ${_controller.email}. Agora é só entrar com a nova senha.',
      children: const [
        Icon(
          Icons.check_circle_outline_rounded,
          size: 64,
          color: AppColors.success,
        ),
      ],
      action: LemePrimaryButton(
        label: 'Voltar para o login',
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
