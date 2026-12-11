import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand/brand.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';
import '../../../telemetry/presentation/telemetry.dart';
import '../controllers/register_controller.dart';

class _CpfInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length > 11) return old;

    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 3 || i == 6) buf.write('.');
      if (i == 9) buf.write('-');
      buf.write(digits[i]);
    }

    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length > 11) return old;

    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 0) buf.write('(');
      if (i == 2) buf.write(') ');
      if (i == 7) buf.write('-');
      buf.write(digits[i]);
    }

    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cpfController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _codeController = TextEditingController();
  final _registerController = GetIt.instance<RegisterController>();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  int _currentStep = 0;

  static const _stepLabels = [
    'Dados pessoais',
    'Dados de acesso',
    'Validação do e-mail',
  ];
  static const _lastStep = 2;

  // Email para o qual o código digitado vale; trocar o email descarta o código.
  String? _codeEmail;

  @override
  void dispose() {
    _registerController.dispose();
    _codeController.dispose();
    _nameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cpfController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showError([String fallback = 'Erro ao criar conta']) {
    showLemeSnackBar(
      context,
      _registerController.errorMessage ?? fallback,
      error: true,
    );
  }

  String _cleanCpf(String cpf) => cpf.replaceAll(RegExp(r'[^\d]'), '');

  String _cleanPhone(String phone) => phone.replaceAll(RegExp(r'[^\d]'), '');

  // Só os campos da etapa atual estão montados, então o Form valida apenas eles.
  bool get _currentStepValid => _formKey.currentState?.validate() ?? false;

  void _nextStep() {
    if (!_currentStepValid) return;
    setState(() => _currentStep++);
  }

  void _previousStep() => setState(() => _currentStep--);

  /// Etapa de acesso -> validação: o código é enviado antes de avançar.
  Future<void> _onSendCode() async {
    if (_registerController.isLoading || !_currentStepValid) return;

    final email = _emailController.text.trim();
    final sent = await _registerController.sendEmailCode(email);
    if (!mounted) return;
    if (!sent) return _showError('Não foi possível enviar o código.');

    final normalized = email.toLowerCase();
    if (_codeEmail != normalized) _codeController.clear();
    _codeEmail = normalized;
    setState(() => _currentStep = _lastStep);
  }

  Future<void> _onResendCode() async {
    final sent = await _registerController.resendEmailCode(
      _emailController.text.trim(),
    );
    if (!mounted) return;
    if (!sent) return _showError('Não foi possível enviar o código.');

    _codeController.clear();
    showLemeSnackBar(context, 'Enviamos um novo código para o seu e-mail.');
  }

  /// Valida o código (se o email ainda não foi validado) e cria a conta.
  Future<void> _onRegister() async {
    if (_registerController.isLoading) return;

    final email = _emailController.text.trim();
    if (!_registerController.isEmailVerified(email)) {
      if (!_currentStepValid) return;

      final verified = await _registerController.verifyEmailCode(
        email: email,
        code: _codeController.text,
      );
      if (!mounted) return;
      if (!verified) return _showError('Não foi possível validar o código.');
    }

    final created = await _registerController.register(
      name: _nameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: email,
      phone: _cleanPhone(_phoneController.text),
      cpf: _cleanCpf(_cpfController.text),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!created) return _showError();

    Telemetry.signupCompleted();
    showLemeSnackBar(context, 'Conta criada. Entre para começar.');
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);

    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _previousStep();
      },
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                24,
                math.max(56, insets.top + 16),
                24,
                math.max(32, insets.bottom + 16),
              ),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: LemeLogo(),
                      ),
                      const SizedBox(height: 40),
                      _buildHeader(),
                      const SizedBox(height: 24),
                      _buildStepIndicator(),
                      const SizedBox(height: 28),
                      if (_currentStep == 0) _buildPersonalStep(),
                      if (_currentStep == 1) _buildAccessStep(),
                      if (_currentStep == _lastStep) _buildVerificationStep(),
                      const SizedBox(height: 28),
                      if (_currentStep == 0)
                        LemePrimaryButton(label: 'Continuar', onPressed: _nextStep)
                      else
                        _buildStepButtons(),
                      const SizedBox(height: 24),
                      const Spacer(),
                      _buildLoginLink(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final subtitle = switch (_currentStep) {
      0 => 'Leva menos de um minuto. Comece pelos seus dados.',
      1 => 'Agora, defina como você vai entrar.',
      _ => 'Falta pouco. Confirme que o e-mail é seu.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: const Text(
            'Criar conta',
            style: TextStyle(
              color: AppColors.marfim,
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(subtitle, style: AppTextStyles.body.copyWith(fontSize: 16)),
      ],
    );
  }

  Widget _buildStepIndicator() {
    final label = _stepLabels[_currentStep];
    return Semantics(
      label: 'Etapa ${_currentStep + 1} de ${_stepLabels.length}, $label',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < _stepLabels.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _currentStep
                          ? AppColors.lataoClaro
                          : AppColors.linha,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Etapa ${_currentStep + 1} de ${_stepLabels.length} · $label',
            style: AppTextStyles.label,
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalStep() {
    return Column(
      children: [
        LemeTextField(
          label: 'Nome',
          controller: _nameController,
          hint: 'Ana',
          prefixIcon: Icons.person_outline_rounded,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.givenName],
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'Nome é obrigatório';
            return null;
          },
        ),
        const SizedBox(height: 18),
        LemeTextField(
          label: 'Sobrenome',
          controller: _lastNameController,
          hint: 'Souza',
          prefixIcon: Icons.person_outline_rounded,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.familyName],
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Sobrenome é obrigatório';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        LemeTextField(
          label: 'CPF',
          controller: _cpfController,
          hint: '000.000.000-00',
          prefixIcon: Icons.badge_outlined,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [_CpfInputFormatter()],
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'CPF é obrigatório';
            if (_cleanCpf(value).length != 11) return 'CPF deve ter 11 dígitos';
            return null;
          },
        ),
        const SizedBox(height: 18),
        LemeTextField(
          label: 'Telefone',
          controller: _phoneController,
          hint: '(11) 99999-9999',
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          inputFormatters: [_PhoneInputFormatter()],
          autofillHints: const [AutofillHints.telephoneNumber],
          onSubmitted: (_) => _nextStep(),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Telefone é obrigatório';
            }
            if (_cleanPhone(value).length < 10) return 'Telefone inválido';
            return null;
          },
        ),
      ],
    );
  }

  Widget _visibilityToggle({required bool obscured, required VoidCallback onTap}) {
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

  Widget _buildAccessStep() {
    return Column(
      children: [
        LemeTextField(
          label: 'E-mail',
          controller: _emailController,
          hint: 'voce@email.com',
          prefixIcon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'E-mail é obrigatório';
            if (!value.contains('@')) return 'Digite um e-mail válido';
            return null;
          },
        ),
        const SizedBox(height: 18),
        LemeTextField(
          label: 'Senha',
          controller: _passwordController,
          hint: 'Mínimo de 6 caracteres',
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          suffix: _visibilityToggle(
            obscured: _obscurePassword,
            onTap: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Senha é obrigatória';
            if (value.length < 6) {
              return 'A senha deve ter pelo menos 6 caracteres';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        LemeTextField(
          label: 'Confirmar senha',
          controller: _confirmPasswordController,
          hint: 'Repita a senha',
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: _obscureConfirmPassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSendCode(),
          suffix: _visibilityToggle(
            obscured: _obscureConfirmPassword,
            onTap: () => setState(
              () => _obscureConfirmPassword = !_obscureConfirmPassword,
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Confirme a senha';
            if (value != _passwordController.text) return 'Senhas não conferem';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildVerificationStep() {
    return ListenableBuilder(
      listenable: _registerController,
      builder: (context, _) {
        final email = _emailController.text.trim();
        final verified = _registerController.isEmailVerified(email);
        final secondsLeft = _registerController.resendSecondsLeft;

        if (verified) {
          return Row(
            children: [
              const Icon(
                Icons.verified_outlined,
                size: 20,
                color: AppColors.lataoClaro,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'E-mail confirmado: $email',
                  style: AppTextStyles.body,
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enviamos um código de 6 dígitos para $email. '
              'Ele vale por ${RegisterController.codeValidity.inMinutes} minutos.',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 18),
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
                if (value.length == 6) _onRegister();
              },
              onSubmitted: (_) => _onRegister(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Digite o código recebido';
                }
                if (value.length != 6) return 'O código tem 6 dígitos';
                return null;
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    secondsLeft > 0
                        ? 'Reenviar em 0:${secondsLeft.toString().padLeft(2, '0')}'
                        : 'Não recebeu o código?',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.cinza,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _registerController.canResend ? _onResendCode : null,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.lataoClaro,
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Reenviar código'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildStepButtons() {
    final isCodeStep = _currentStep == _lastStep;
    return ListenableBuilder(
      listenable: _registerController,
      builder: (context, _) {
        final isLoading = _registerController.isLoading;
        return Column(
          children: [
            LemePrimaryButton(
              label: isCodeStep ? 'Criar conta' : 'Continuar',
              loading: isLoading,
              onPressed: isCodeStep ? _onRegister : _onSendCode,
            ),
            const SizedBox(height: 12),
            LemeSecondaryButton(
              label: 'Voltar',
              onPressed: isLoading ? null : _previousStep,
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoginLink() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Já tem conta? ',
          style: TextStyle(color: AppColors.cinza, fontSize: 15),
        ),
        TextButton(
          onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.login),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Entrar'),
        ),
      ],
    );
  }
}
