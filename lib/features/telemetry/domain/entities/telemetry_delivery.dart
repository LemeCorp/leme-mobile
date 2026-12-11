/// O que aconteceu com um lote que chegou ao servidor.
enum TelemetryDelivery {
  /// Gravado: sai da fila.
  delivered,

  /// O servidor recusou e reenviar não muda nada (por exemplo, um backend
  /// ainda sem a rota): sai da fila sem insistir.
  dropped,
}
