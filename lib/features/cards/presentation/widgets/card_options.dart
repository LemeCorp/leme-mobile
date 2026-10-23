import 'package:flutter/material.dart';

/// Emissoras aceitas pela API, com o nome de exibição.
const cardIssuers = <String, String>{
  'NUBANK': 'Nubank',
  'ITAU': 'Itaú',
  'BRADESCO': 'Bradesco',
  'BANCO_DO_BRASIL': 'Banco do Brasil',
  'SANTANDER': 'Santander',
  'CAIXA': 'Caixa',
  'INTER': 'Inter',
  'C6_BANK': 'C6 Bank',
  'MERCADO_PAGO': 'Mercado Pago',
  'PICPAY': 'PicPay',
  'PAGSEGURO': 'PagSeguro',
  'ORIGINAL': 'Original',
  'BTG_PACTUAL': 'BTG Pactual',
  'WILL_BANK': 'Will Bank',
  'NEON': 'Neon',
  'AGIBANK': 'Agibank',
  'OUTRO': 'Outro',
};

/// Bandeiras aceitas pela API, com o nome de exibição.
const cardBrands = <String, String>{
  'VISA': 'Visa',
  'MASTERCARD': 'Mastercard',
  'ELO': 'Elo',
  'AMEX': 'American Express',
  'HIPERCARD': 'Hipercard',
  'DINERS': 'Diners Club',
  'DISCOVER': 'Discover',
  'JCB': 'JCB',
  'AURA': 'Aura',
  'CABAL': 'Cabal',
  'MAESTRO': 'Maestro',
  'OUTRA': 'Outra',
};

/// Cores que o usuário pode dar ao cartão (valor salvo na API) e seus nomes.
const cardColorChoices = <String, String>{
  '#4CAF50': 'Verde',
  '#2196F3': 'Azul',
  '#F44336': 'Vermelho',
  '#FF9800': 'Laranja',
  '#9C27B0': 'Roxo',
  '#00BCD4': 'Ciano',
  '#FF5722': 'Coral',
  '#607D8B': 'Cinza-azulado',
  '#795548': 'Marrom',
  '#E91E63': 'Rosa',
};

/// Ícones que o usuário pode dar ao cartão (valor salvo na API).
const cardIconChoices = <String, (IconData, String)>{
  'credit_card': (Icons.credit_card_outlined, 'Cartão'),
  'payments': (Icons.payments_outlined, 'Cédulas'),
  'account_balance_wallet': (Icons.account_balance_wallet_outlined, 'Carteira'),
  'savings': (Icons.savings_outlined, 'Cofrinho'),
  'local_atm': (Icons.local_atm_outlined, 'Saque'),
  'card_giftcard': (Icons.card_giftcard_outlined, 'Presente'),
};

String issuerLabel(String value) => cardIssuers[value] ?? _humanize(value);

String brandLabel(String value) => cardBrands[value] ?? _humanize(value);

IconData cardIcon(String value) =>
    (cardIconChoices[value] ?? cardIconChoices['credit_card']!).$1;

String _humanize(String value) => value
    .split('_')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0] + w.substring(1).toLowerCase())
    .join(' ');
