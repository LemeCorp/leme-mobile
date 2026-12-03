import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../auth/domain/services/auth_session_store.dart';
import '../../../auth/domain/usecases/change_password_usecase.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  final _storage = const FlutterSecureStorage();
  bool _isLoading = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final userId = await _storage.read(key: 'user_id');
    if (userId == null) {
      showLemeSnackBarOn(messenger, 'Usuário não autenticado', error: true);
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final useCase = GetIt.instance<ChangePasswordUseCase>();
    final result = await useCase.execute(
      id: userId,
      currentPassword: _currentController.text,
      newPassword: _newController.text,
    );

    if (!mounted) return;

    await result.fold(
      (error) async => showLemeSnackBarOn(messenger, error, error: true),
      (_) async {
        // Mantém o login automático por biometria funcionando com a senha nova.
        await AuthSessionStore(_storage).updateStoredPassword(_newController.text);
        showLemeSnackBarOn(messenger, 'Senha alterada');
        navigator.pop();
      },
    );

    if (mounted) setState(() => _isLoading = false);
  }

  Widget _toggle(bool obscured, VoidCallback onTap) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alterar senha')),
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
                          'Use pelo menos 6 caracteres. Uma senha que você não usa em outros apps deixa sua conta mais segura.',
                          style: AppTextStyles.body,
                        ),
                        const SizedBox(height: 24),
                        LemeTextField(
                          label: 'Senha atual',
                          controller: _currentController,
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscureCurrent,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.password],
                          suffix: _toggle(
                            _obscureCurrent,
                            () => setState(() => _obscureCurrent = !_obscureCurrent),
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Senha atual é obrigatória' : null,
                        ),
                        const SizedBox(height: 18),
                        LemeTextField(
                          label: 'Nova senha',
                          controller: _newController,
                          prefixIcon: Icons.lock_reset_rounded,
                          obscureText: _obscureNew,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          suffix: _toggle(
                            _obscureNew,
                            () => setState(() => _obscureNew = !_obscureNew),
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
                          onSubmitted: (_) => _onSave(),
                          suffix: _toggle(
                            _obscureConfirm,
                            () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Confirmação é obrigatória';
                            if (v != _newController.text) return 'Senhas não conferem';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: LemePrimaryButton(
                      label: 'Salvar nova senha',
                      loading: _isLoading,
                      onPressed: _onSave,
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
