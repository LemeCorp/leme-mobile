import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Botão "?" do topo da sheet de credenciais: abre a explicação do que elas
/// fazem. Só explica, não mexe nas credenciais nem no token.
class OpenFinanceWebhookHelpButton extends StatelessWidget {
  const OpenFinanceWebhookHelpButton({super.key});

  static const tooltip = 'Para que servem as credenciais';

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: () => showOpenFinanceWebhookHelpSheet(context),
      icon: const Icon(
        Icons.help_outline_rounded,
        color: AppColors.textoSuave,
        size: 22,
      ),
    );
  }
}

Future<void> showOpenFinanceWebhookHelpSheet(BuildContext context) {
  return showLemeSheet<void>(
    context,
    builder: (_) => const OpenFinanceWebhookHelpSheet(),
  );
}

/// Explica, em linguagem simples, para que servem as credenciais do webhook:
/// o Pluggy usa a URL e o token para avisar o Leme de cada transação nova.
class OpenFinanceWebhookHelpSheet extends StatelessWidget {
  const OpenFinanceWebhookHelpSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Para que servem as credenciais',
      footer: LemePrimaryButton(
        label: 'Entendi',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'O Pluggy é quem busca as movimentações do seu banco. Com estas '
            'credenciais, ele avisa o Leme assim que chega uma transação nova.',
            style: AppTextStyles.body,
          ),
          SizedBox(height: 20),
          _HelpSection(
            title: 'O que você ganha',
            items: [
              _HelpItem(
                icon: Icons.notifications_active_outlined,
                title: 'Aviso na hora',
                text:
                    'Você recebe uma notificação, no celular e no app, a cada '
                    'gasto novo.',
              ),
              _HelpItem(
                icon: Icons.sync_rounded,
                title: 'Sem tocar em Sincronizar',
                text:
                    'O Leme traz o gasto sozinho, como se você sincronizasse a '
                    'conta. Vale para as contas com a sincronização ligada.',
              ),
            ],
          ),
          SizedBox(height: 20),
          _HelpSection(
            title: 'O que é cada item',
            items: [
              _HelpItem(
                icon: Icons.link_rounded,
                title: 'URL do webhook',
                text: 'O endereço do Leme que recebe o aviso do Pluggy.',
              ),
              _HelpItem(
                icon: Icons.vpn_key_outlined,
                title: 'Nome do header e token',
                text:
                    'A senha do aviso. Mostra ao Leme que ele veio do seu '
                    'Pluggy. Quem tem o token consegue mandar avisos para a '
                    'sua conta, então não o compartilhe.',
              ),
              _HelpItem(
                icon: Icons.bolt_outlined,
                title: 'Evento',
                text:
                    'O tipo de aviso. "transactions/created" quer dizer '
                    'transação nova.',
              ),
            ],
          ),
          SizedBox(height: 20),
          _HelpSection(
            title: 'Como usar',
            items: [
              _HelpItem(
                icon: Icons.content_paste_rounded,
                title: 'Cadastre no painel do Pluggy',
                text:
                    'Copie os quatro itens para um webhook no painel do '
                    'Pluggy. O passo a passo aparece ao ver as credenciais.',
              ),
              _HelpItem(
                icon: Icons.autorenew_rounded,
                title: 'Perdeu o token?',
                text:
                    'Ele só fica neste aparelho. Gere novas credenciais e '
                    'atualize o header no Pluggy. O token antigo para de '
                    'valer.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  final String title;
  final List<_HelpItem> items;

  const _HelpSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: AppTextStyles.cardTitle),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          items[i],
        ],
      ],
    );
  }
}

class _HelpItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _HelpItem({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ExcludeSemantics(
            child: Icon(icon, size: 20, color: AppColors.lataoClaro),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.rowValue.copyWith(fontSize: 14)),
              const SizedBox(height: 2),
              Text(text, style: AppTextStyles.body.copyWith(fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}
