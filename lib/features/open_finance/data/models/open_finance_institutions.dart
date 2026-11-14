import '../../domain/services/open_finance_text.dart';

/// Bancos conhecidos, para dar nome e cor aos bancos que chegam pelo
/// MeuPluggy: ali o conector é o próprio MeuPluggy, e as contas trazem só a
/// razão social ("Nu Pagamentos S.A.") ou o nome do produto
/// ("ultraviolet-black").
///
/// As cores são as das marcas, em hex sem "#"; `null` quando não há uma
/// cor confiável, e a tela usa a cor do Leme.
typedef OpenFinanceInstitution = ({String name, String? color});

const _known = <(OpenFinanceInstitution, List<String>)>[
  (
    (name: 'Nubank', color: '820ad1'),
    ['nubank', 'nu pagamentos', 'nu financeira', 'nuconta', 'ultraviolet'],
  ),
  ((name: 'Itaú', color: 'ec7000'), ['itau', 'personnalite']),
  ((name: 'Bradesco', color: 'cc092f'), ['bradesco']),
  ((name: 'Santander', color: 'ec0000'), ['santander']),
  ((name: 'Banco do Brasil', color: 'fcfc30'), ['banco do brasil']),
  ((name: 'Caixa', color: '005ca9'), ['caixa economica']),
  ((name: 'Inter', color: 'ff7a00'), ['banco inter', 'inter&co']),
  ((name: 'C6 Bank', color: '242424'), ['c6 bank', 'banco c6']),
  ((name: 'PicPay', color: '21c25e'), ['picpay']),
  ((name: 'Mercado Pago', color: '00b1ea'), ['mercado pago', 'mercadopago']),
  ((name: 'BTG Pactual', color: null), ['btg pactual']),
  ((name: 'XP', color: null), ['xp investimentos', 'banco xp']),
  ((name: 'Sicredi', color: '3fa110'), ['sicredi']),
  ((name: 'Sicoob', color: '003641'), ['sicoob']),
];

String _normalize(String text) => normalizeForMatching(text);

/// Conectores que trazem contas de outros bancos, como o MeuPluggy.
bool isAggregatorConnector(String connectorName) =>
    _normalize(connectorName).replaceAll(' ', '').contains('meupluggy');

/// O primeiro banco conhecido citado em [names].
OpenFinanceInstitution? knownInstitutionIn(Iterable<String> names) {
  final normalized = names.map(_normalize).toList();
  for (final (institution, aliases) in _known) {
    final cited = aliases.any(
      (alias) => normalized.any((name) => name.contains(alias)),
    );
    if (cited) return institution;
  }
  return null;
}

/// "Banco Exemplo S.A. - Instituição de Pagamento" → "Banco Exemplo".
String? companyShortName(String name) {
  final short = name
      .split(' - ')
      .first
      .replaceAll(
        RegExp(r'\bS\.?/?A\.?(?=\s|$|,)|\bLTDA\.?', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'institui[çc][ãa]o de pagamento', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'[\s,.\-]+$'), '')
      .trim();
  return short.isEmpty ? null : short;
}
