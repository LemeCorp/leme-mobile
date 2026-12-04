import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/mask_input_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../auth/domain/constants/auth_storage_keys.dart';
import '../../../auth/domain/usecases/update_profile_usecase.dart';
import '../widgets/avatar_picker_sheet.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _storage = const FlutterSecureStorage();
  bool _isLoading = false;
  String? _userId;

  /// Avatar escolhido (`avatar:<id>`); nulo usa a inicial do nome.
  String? _avatar;

  /// Só manda o avatar para a API quando o usuário trocou nesta tela.
  bool _avatarChanged = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    _userId = await _storage.read(key: 'user_id');
    _nameController.text = await _storage.read(key: 'user_name') ?? '';
    _lastNameController.text = await _storage.read(key: 'user_lastName') ?? '';
    _emailController.text = await _storage.read(key: 'user_email') ?? '';
    _phoneController.text = MaskInputFormatter.phone.apply(
      await _storage.read(key: 'user_phone') ?? '',
    );
    final avatar = await _storage.read(key: AuthStorageKeys.userAvatar);
    _avatar = (avatar == null || avatar.isEmpty) ? null : avatar;
    if (mounted) setState(() {});
  }

  Future<void> _chooseAvatar() async {
    final pick = await showLemeSheet<AvatarPick>(
      context,
      builder: (_) => AvatarPickerSheet(selected: _avatar),
    );
    if (pick == null || !mounted) return;
    final value = pick.preset?.value;
    if (value == _avatar) return;
    setState(() {
      _avatar = value;
      _avatarChanged = true;
    });
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label é obrigatório';
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'E-mail é obrigatório';
    if (!value.contains('@')) return 'E-mail inválido';
    return null;
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final userId = _userId;
    if (userId == null) {
      showLemeSnackBar(context, 'Sessão expirada. Entre novamente.', error: true);
      return;
    }

    setState(() => _isLoading = true);
    final messenger = ScaffoldMessenger.of(context);

    final useCase = GetIt.instance<UpdateProfileUseCase>();
    final result = await useCase.execute(
      id: userId,
      name: _nameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: onlyDigits(_phoneController.text),
      avatar: _avatarChanged ? _avatar : null,
      clearAvatar: _avatarChanged && _avatar == null,
    );

    await result.fold(
      (error) async => showLemeSnackBarOn(messenger, error, error: true),
      (user) async {
        await _storage.write(key: 'user_name', value: user.name);
        await _storage.write(key: 'user_lastName', value: user.lastName);
        await _storage.write(key: 'user_email', value: user.email);
        if (user.phone != null) {
          await _storage.write(key: 'user_phone', value: user.phone!);
        }
        // A resposta da API é a fonte da verdade do avatar.
        await _storage.write(
          key: AuthStorageKeys.userAvatar,
          value: user.avatar ?? '',
        );
        if (mounted) {
          setState(() {
            _avatar = user.avatar;
            _avatarChanged = false;
          });
        }
        showLemeSnackBarOn(messenger, 'Perfil atualizado');
      },
    );

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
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
                        Center(
                          child: Semantics(
                            button: true,
                            label: 'Alterar avatar do perfil',
                            excludeSemantics: true,
                            child: InkWell(
                              onTap: _chooseAvatar,
                              borderRadius: BorderRadius.circular(28),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ValueListenableBuilder(
                                    valueListenable: _nameController,
                                    builder: (_, value, _) => LemeAvatar(
                                      name: value.text,
                                      size: 88,
                                      avatar: _avatar,
                                    ),
                                  ),
                                  const Positioned(
                                    right: -6,
                                    bottom: -6,
                                    child: _EditBadge(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: TextButton(
                            onPressed: _chooseAvatar,
                            child: const Text('Alterar avatar'),
                          ),
                        ),
                        if (_avatarChanged)
                          const Text(
                            'Toque em Salvar alterações para usar o novo avatar.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption,
                          ),
                        const SizedBox(height: 12),
                        LemeTextField(
                          label: 'Nome',
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: (v) => _validateRequired(v, 'Nome'),
                        ),
                        const SizedBox(height: 18),
                        LemeTextField(
                          label: 'Sobrenome',
                          controller: _lastNameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 18),
                        LemeTextField(
                          label: 'E-mail',
                          controller: _emailController,
                          prefixIcon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 18),
                        LemeTextField(
                          label: 'Celular',
                          hint: '(11) 99999-9999',
                          controller: _phoneController,
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          inputFormatters: const [MaskInputFormatter.phone],
                          autofillHints: const [AutofillHints.telephoneNumber],
                          validator: (value) {
                            final digits = onlyDigits(value ?? '');
                            if (digits.isNotEmpty && digits.length < 10) {
                              return 'Telefone inválido';
                            }
                            return null;
                          },
                          textInputAction: TextInputAction.done,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: LemePrimaryButton(
                      label: 'Salvar alterações',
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

/// Selinho de lápis no canto do avatar, indicando que dá para trocar.
class _EditBadge extends StatelessWidget {
  const _EditBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: AppColors.lataoClaro,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.background, width: 3),
      ),
      child: const Icon(
        Icons.edit_rounded,
        size: 14,
        color: AppColors.background,
      ),
    );
  }
}
