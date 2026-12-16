/// Compras que o backend recusou de forma definitiva (conflito, produto
/// desconhecido...). Guardadas para o app NÃO reenviar a mesma compra a cada
/// abertura: o erro seria o mesmo. O "Restaurar compras" limpa a lista e tenta
/// de novo de propósito.
abstract class IapRejectedStore {
  Future<Set<String>> load();
  Future<void> add(String transactionId);
  Future<void> clear();
}

/// Só em memória (testes e padrão do controller).
class MemoryIapRejectedStore implements IapRejectedStore {
  final Set<String> _ids = {};

  @override
  Future<Set<String>> load() async => {..._ids};

  @override
  Future<void> add(String transactionId) async => _ids.add(transactionId);

  @override
  Future<void> clear() async => _ids.clear();
}
