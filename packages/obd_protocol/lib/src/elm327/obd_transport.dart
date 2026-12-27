/// Interface de transporte de baixo nivel: manda uma linha de texto (um
/// comando AT ou um pedido em hexadecimal) e devolve o texto bruto que o
/// adaptador respondeu, ate o prompt `>` ou o fim do prazo.
///
/// Implementada por quem conecta de verdade (porta COM / Bluetooth
/// classico) e pelo simulador. Esta camada de protocolo nao sabe (nem
/// precisa saber) como os bytes chegam ao adaptador.
abstract class ObdTransport {
  Future<String> sendRaw(String command, {Duration timeout});

  /// Libera qualquer recurso de verdade (porta serial, etc). Chame
  /// sempre que for parar de usar este transporte - nunca deixe uma
  /// porta aberta sem fechar, ou a proxima tentativa de conectar pode
  /// falhar porque o sistema ainda acha que ela esta em uso.
  Future<void> close();
}
