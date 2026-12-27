/// A conexao caiu no meio da sessao (ex: Bluetooth saiu de alcance, porta
/// COM foi removida). Quem chamou deve mostrar isso ao usuario e deixar
/// claro que precisa reconectar - nunca tentar adivinhar o que a central
/// teria respondido.
class ConnectionLostException implements Exception {
  ConnectionLostException(this.message);

  final String message;

  @override
  String toString() => 'ConnectionLostException: $message';
}
