import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_bank.dart';

extension OpenFinanceAccountTypeStyle on OpenFinanceAccountType {
  String get label => switch (this) {
    OpenFinanceAccountType.checking => 'Conta corrente',
    OpenFinanceAccountType.savings => 'Poupança',
    OpenFinanceAccountType.creditCard => 'Cartão de crédito',
    OpenFinanceAccountType.other => 'Conta',
  };

  IconData get icon => switch (this) {
    OpenFinanceAccountType.checking => Icons.account_balance_rounded,
    OpenFinanceAccountType.savings => Icons.savings_outlined,
    OpenFinanceAccountType.creditCard => Icons.credit_card_rounded,
    OpenFinanceAccountType.other => Icons.account_balance_wallet_outlined,
  };
}

extension OpenFinanceAccountStyle on OpenFinanceAccount {
  /// Nome da conta para a tela; o tipo ("Conta corrente") quando o banco
  /// manda só a razão social.
  String get title => productName.isEmpty ? type.label : productName;

  String get balanceLabel => isCreditCard ? 'Fatura atual' : 'Saldo disponível';

  /// "Conta corrente · 12345-6" ou "Cartão de crédito · •••• 4321".
  /// Quando o [title] já é o tipo, fica só o número: "Nº 05257977-1".
  String get summary {
    final shown = isCreditCard
        ? (lastDigits.isEmpty ? '' : '•••• $lastDigits')
        : (number.isEmpty ? '' : 'Nº $number');
    if (title == type.label) return shown.isEmpty ? type.label : shown;
    return shown.isEmpty ? type.label : '${type.label} · $shown';
  }
}

extension OpenFinanceBankStyle on OpenFinanceBank {
  /// Cor da marca; clareada quando é escura demais para o fundo carvão.
  Color get accent {
    final color = colorFromHex(primaryColor ?? '', fallback: AppColors.latao);
    return color.computeLuminance() < 0.04
        ? Color.lerp(color, AppColors.marfim, 0.45)!
        : color;
  }

  /// Cor do texto sobre a [accent].
  Color get onAccent => accent.computeLuminance() > 0.45
      ? AppColors.background
      : AppColors.marfim;

  String get statusLabel => switch (status) {
    null || 'UPDATED' => 'Atualizado',
    'UPDATING' => 'Atualizando',
    'LOGIN_ERROR' => 'Erro de login',
    'WAITING_USER_INPUT' => 'Aguardando ação',
    'OUTDATED' => 'Desatualizado',
    final other => other,
  };

  LemeTone get statusTone => switch (status) {
    null || 'UPDATED' => LemeTone.success,
    'UPDATING' => LemeTone.neutral,
    'LOGIN_ERROR' => LemeTone.error,
    _ => LemeTone.warning,
  };

  String get accountsCountLabel =>
      accounts.length == 1 ? '1 conta' : '${accounts.length} contas';
}

String _two(int n) => n.toString().padLeft(2, '0');

/// "13/11/2026 às 09:30", no fuso do aparelho.
String formatOpenFinanceDateTime(DateTime at) {
  final local = at.toLocal();
  return '${formatDate(local)} às ${_two(local.hour)}:${_two(local.minute)}';
}

/// "Atualizado às 09:30" hoje, "Atualizado em 12/11/2026" antes.
String formatSyncLabel(DateTime? at) {
  if (at == null) return 'Sem data de atualização';
  final local = at.toLocal();
  final now = DateTime.now();
  final sameDay =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  return sameDay
      ? 'Atualizado às ${_two(local.hour)}:${_two(local.minute)}'
      : 'Atualizado em ${formatDate(local)}';
}

/// Monograma do banco na cor da marca.
class OpenFinanceBankMark extends StatelessWidget {
  final OpenFinanceBank bank;
  final double size;

  const OpenFinanceBankMark({super.key, required this.bank, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final name = bank.name.trim();
    final accent = bank.accent;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.32),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent, Color.lerp(accent, AppColors.background, 0.35)!],
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.28),
              blurRadius: size * 0.4,
              offset: Offset(0, size * 0.12),
            ),
          ],
        ),
        child: Text(
          name.isEmpty ? '?' : name[0].toUpperCase(),
          style: TextStyle(
            color: bank.onAccent,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Brilho da cor da marca vindo do canto de cima, atrás do conteúdo.
class OpenFinanceGlow extends StatelessWidget {
  final Color color;
  final double strength;

  const OpenFinanceGlow({super.key, required this.color, this.strength = 0.2});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.95, -1.15),
            radius: 1.25,
            colors: [
              color.withValues(alpha: strength),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
