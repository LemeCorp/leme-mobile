import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Pede a senha para ligar "Entrar com biometria". Devolve a senha digitada ou
/// `null` se o usuário fechar a sheet.
Future<String?> showBiometricPasswordSheet(BuildContext context) {
  return showLemeSheet<String>(
    context,
    builder: (_) => const _BiometricPasswordSheet(),
  );
}

class _BiometricPasswordSheet extends StatefulWidget {
  const _BiometricPasswordSheet();

  @override
  State<_BiometricPasswordSheet> createState() =>
      _BiometricPasswordSheetState();
}

class _BiometricPasswordSheetState extends State<_BiometricPasswordSheet> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _controller.text;
    if (password.isEmpty) return;
    Navigator.pop(context, password);
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Entrar com biometria',
      footer: SizedBox(
        height: 52,
        child: ElevatedButton(onPressed: _submit, child: const Text('Continuar')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Confirme sua senha. Depois, ao abrir o app, você entra só com a '
            'biometria do aparelho, sem digitar e-mail e senha.',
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
            onSubmitted: (_) => _submit(),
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
    );
  }
}
