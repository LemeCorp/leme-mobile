import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/storage/secure_storage_wipe.dart';
import '../../../../core/constants/legal_links.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../../ai_consent/domain/services/ai_consent_store.dart';
import '../../../ai_consent/presentation/ai_consent.dart';
import '../../../auth/domain/constants/auth_storage_keys.dart';
import '../../../auth/domain/services/auth_session_store.dart';
import '../../../auth/domain/usecases/biometric_login_usecases.dart';
import '../../../plans/domain/entities/plan_gate.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../plans/presentation/widgets/plan_lock_pill.dart';
import '../../../push_notifications/presentation/controllers/push_notifications_controller.dart';
import '../../../telemetry/presentation/telemetry.dart';
import '../widgets/biometric_password_sheet.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _storage = const FlutterSecureStorage();
  bool _notificationsEnabled = true;
  bool _biometricEnabled = false;
  bool _biometricBusy = false;
  bool _aiConsent = false;
  String _name = '';
  String _lastName = '';
  String _email = '';
  String? _avatar;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final name = await _storage.read(key: 'user_name') ?? '';
    final lastName = await _storage.read(key: 'user_lastName') ?? '';
    final email = await _storage.read(key: 'user_email') ?? '';
    final avatar = await _storage.read(key: AuthStorageKeys.userAvatar);
    final biometric = await AuthSessionStore(_storage).isBiometricEnabled();
    final aiConsent = await AiConsentStore(_storage).isGranted();
    if (!mounted) return;
    setState(() {
      _aiConsent = aiConsent;
      _biometricEnabled = biometric;
      _name = name;
      _lastName = lastName;
      _email = email;
      _avatar = avatar;
    });
  }

  String get _displayName {
    final full = '$_name $_lastName'.trim();
    return full.isEmpty ? 'Seu perfil' : full;
  }

  Future<void> _open(String route) async {
    await Navigator.pushNamed(context, route);
    if (route == AppRoutes.profile) _loadUser();
  }

  Future<void> _openPatrimony() async {
    if (!await ensurePlanAccess(context, PlanGate.patrimony)) return;
    if (!mounted) return;
    await _open(AppRoutes.patrimony);
  }

  Future<void> _toggleAiConsent(bool enable) async {
    final store = AiConsentStore(_storage);
    var granted = false;
    if (enable) {
      granted = await ensureAiConsent(context, store: store);
    } else {
      await store.revoke();
    }
    if (mounted) setState(() => _aiConsent = granted);
  }

  Future<void> _openPrivacyPolicy() async {
    final opened = await launchUrl(
      privacyPolicyUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      showLemeSnackBar(context, 'Não foi possível abrir o site.', error: true);
    }
  }

  Future<void> _toggleBiometric(bool enable) async {
    if (_biometricBusy) return;

    if (!enable) {
      await injector<DisableBiometricLoginUseCase>().execute();
      if (mounted) setState(() => _biometricEnabled = false);
      return;
    }

    final password = await showBiometricPasswordSheet(context);
    if (password == null || !mounted) return;

    setState(() => _biometricBusy = true);
    final result = await injector<EnableBiometricLoginUseCase>().execute(
      password: password,
    );
    if (!mounted) return;
    setState(() => _biometricBusy = false);

    result.fold(
      (error) => showLemeSnackBar(context, error, error: true),
      (_) {
        setState(() => _biometricEnabled = true);
        showLemeSnackBar(context, 'Entrada com biometria ativada');
      },
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Sair da conta?',
      message: 'Você precisará entrar de novo para ver suas finanças.',
      confirmLabel: 'Sair',
      destructive: true,
    );
    if (!confirmed) return;
    // Antes de apagar o login: a API para de mandar push para este aparelho.
    await injector<PushNotificationsController>().stop();
    // Os eventos que faltam vão ainda com o token de quem os gerou.
    await Telemetry.flush();
    await wipeSecureStorage(_storage);
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              LemeCard(
                padding: const EdgeInsets.all(16),
                onTap: () => _open(AppRoutes.profile),
                child: Row(
                  children: [
                    LemeAvatar(name: _name, size: 52, avatar: _avatar),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _email.isEmpty ? 'Editar perfil' : '$_email · Editar perfil',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.cinza, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const LemeChevron(),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const LemeGroupLabel('Finanças'),
              LemeGroup(
                children: [
                  LemeListTile(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Renda e metas',
                    subtitle: 'Salário, ciclo, limite e economia',
                    onTap: () => _open(AppRoutes.financeConfig),
                  ),
                  LemeListTile(
                    icon: Icons.trending_up_rounded,
                    title: 'Patrimônio',
                    subtitle: 'Investimentos e reservas',
                    trailing: const PlanLockPill(gate: PlanGate.patrimony),
                    onTap: _openPatrimony,
                  ),
                  LemeListTile(
                    icon: Icons.account_balance_outlined,
                    title: 'Empréstimos',
                    subtitle: 'Parcelas e saldo devedor',
                    onTap: () => _open(AppRoutes.loans),
                  ),
                  LemeListTile(
                    icon: Icons.donut_small_outlined,
                    title: 'Planejamento financeiro',
                    subtitle: 'Divida seu valor livre por categoria',
                    onTap: () => _open(AppRoutes.budget),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const LemeGroupLabel('Conexões'),
              LemeGroup(
                children: [
                  LemeListTile(
                    icon: Icons.sync_alt_rounded,
                    title: 'Open Finance',
                    subtitle: 'Conecte suas contas e cartões',
                    onTap: () => _open(AppRoutes.openFinance),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const LemeGroupLabel('Conta'),
              LemeGroup(
                children: [
                  LemeListTile(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Plano de assinatura',
                    onTap: () => _open(AppRoutes.mySubscription),
                  ),
                  LemeListTile(
                    icon: Icons.support_agent_rounded,
                    title: 'Suporte ao cliente',
                    subtitle: 'Fale com nosso time',
                    onTap: () => _open(AppRoutes.support),
                  ),
                  LemeListTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Alterar senha',
                    onTap: () => _open(AppRoutes.changePassword),
                  ),
                  LemeListTile(
                    icon: Icons.delete_outline_rounded,
                    iconColor: AppColors.error,
                    title: 'Excluir conta',
                    titleColor: AppColors.error,
                    subtitle: 'Apague sua conta e todos os seus dados',
                    onTap: () => _open(AppRoutes.deleteAccount),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const LemeGroupLabel('Preferências'),
              LemeGroup(
                children: [
                  LemeSwitchRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notificações',
                    subtitle: 'Vencimentos e resumo semanal',
                    value: _notificationsEnabled,
                    onChanged: (value) => setState(() => _notificationsEnabled = value),
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  ),
                  LemeSwitchRow(
                    icon: Icons.fingerprint_rounded,
                    title: 'Entrar com biometria',
                    subtitle: 'Ao abrir o app, confirme com a biometria do aparelho',
                    value: _biometricEnabled,
                    onChanged: _biometricBusy ? null : _toggleBiometric,
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  ),
                  LemeSwitchRow(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Compartilhar dados com a IA',
                    subtitle: 'Usado pelo Timão e pelas sugestões',
                    value: _aiConsent,
                    onChanged: _toggleAiConsent,
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  ),
                  const LemeListTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Tema',
                    trailing: Text(
                      'Escuro',
                      style: TextStyle(color: AppColors.cinza, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              LemeGroup(
                children: [
                  const LemeListTile(
                    icon: Icons.info_outline_rounded,
                    iconColor: AppColors.cinza,
                    title: 'Sobre o Leme',
                    trailing: Text(
                      'Versão 1.0.0',
                      style: TextStyle(color: AppColors.cinza, fontSize: 13),
                    ),
                  ),
                  LemeListTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Política de privacidade',
                    onTap: _openPrivacyPolicy,
                  ),
                  LemeListTile(
                    icon: Icons.logout_rounded,
                    iconColor: AppColors.error,
                    title: 'Sair da conta',
                    titleColor: AppColors.error,
                    showChevron: false,
                    onTap: _confirmLogout,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
