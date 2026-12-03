import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/formatters/mask_input_formatter.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../auth/domain/usecases/update_profile_usecase.dart';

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
  final _picker = ImagePicker();
  bool _isLoading = false;
  String? _userId;
  File? _avatarFile;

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
    if (mounted) setState(() {});
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source, maxWidth: 512);
    if (file != null) {
      setState(() => _avatarFile = File(file.path));
    }
  }

  void _showAvatarOptions() {
    showLemeActions(
      context,
      title: 'Foto do perfil',
      actions: [
        LemeSheetAction(
          icon: Icons.photo_camera_outlined,
          label: 'Tirar foto',
          onTap: () => _pickImage(ImageSource.camera),
        ),
        LemeSheetAction(
          icon: Icons.photo_library_outlined,
          label: 'Escolher da galeria',
          onTap: () => _pickImage(ImageSource.gallery),
        ),
        if (_avatarFile != null)
          LemeSheetAction(
            icon: Icons.delete_outline_rounded,
            label: 'Remover foto',
            destructive: true,
            onTap: () => setState(() => _avatarFile = null),
          ),
      ],
    );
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
                            label: 'Alterar foto do perfil',
                            excludeSemantics: true,
                            child: InkWell(
                              onTap: _showAvatarOptions,
                              borderRadius: BorderRadius.circular(28),
                              child: ValueListenableBuilder(
                                valueListenable: _nameController,
                                builder: (_, value, _) => LemeAvatar(
                                  name: value.text,
                                  size: 88,
                                  image: _avatarFile == null ? null : FileImage(_avatarFile!),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: TextButton(
                            onPressed: _showAvatarOptions,
                            child: const Text('Alterar foto'),
                          ),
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
