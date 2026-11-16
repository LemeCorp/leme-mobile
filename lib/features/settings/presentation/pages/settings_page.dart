import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../../plans/domain/entities/plan_gate.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../plans/presentation/widgets/plan_lock_pill.dart';
import '../../../push_notifications/presentation/controllers/push_notifications_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _storage = const FlutterSecureStorage();
  bool _notificationsEnabled = true;
  String _name = '';
  String _lastName = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final name = await _storage.read(key: 'user_name') ?? '';
    final lastName = await _storage.read(key: 'user_lastName') ?? '';
    final email = await _storage.read(key: 'user_email') ?? '';
    if (!mounted) return;
    setState(() {
      _name = name;
      _lastName = lastName;
      _email = email;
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
    await _storage.deleteAll();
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
                    LemeAvatar(name: _name, size: 52),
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
                    icon: Icons.lock_outline_rounded,
                    title: 'Alterar senha',
                    onTap: () => _open(AppRoutes.changePassword),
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
