/// Uma linha do registro: um comando enviado, a resposta bruta recebida,
/// e opcionalmente a interpretacao (ex: nome da central, codigo
/// encontrado) para facilitar a leitura do relatorio exportado.
class LogEntry {
  const LogEntry({
    required this.timestamp,
    required this.command,
    required this.rawResponse,
    this.interpretation,
  });

  final DateTime timestamp;
  final String command;
  final String rawResponse;
  final String? interpretation;

  String _formatTimestamp() {
    String two(int n) => n.toString().padLeft(2, '0');
    String three(int n) => n.toString().padLeft(3, '0');
    return '${two(timestamp.hour)}:${two(timestamp.minute)}:${two(timestamp.second)}.${three(timestamp.millisecond)}';
  }

  String toLine() {
    final buffer = StringBuffer()
      ..writeln('[${_formatTimestamp()}] -> $command')
      ..writeln('           <- $rawResponse');
    if (interpretation != null) {
      buffer.writeln('           ($interpretation)');
    }
    return buffer.toString();
  }
}

/// Registro de tudo que foi enviado/recebido numa sessao de diagnostico.
/// Cada tela que fala com o adaptador deve registrar aqui, para o
/// relatorio final mostrar a sessao inteira.
///
/// Se [onEntry] for passado, cada entrada tambem e repassada para ele no
/// instante em que acontece - usado para gravar num arquivo em tempo
/// real (ver `session_file_logger.dart`), para nao perder nada se o app
/// travar ou a conexao cair no meio.
class ExchangeLog {
  ExchangeLog({this.onEntry});

  final void Function(LogEntry entry)? onEntry;

  final List<LogEntry> _entries = [];

  List<LogEntry> get entries => List.unmodifiable(_entries);

  void add(String command, String rawResponse, {String? interpretation}) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      command: command,
      rawResponse: rawResponse,
      interpretation: interpretation,
    );
    _entries.add(entry);
    onEntry?.call(entry);
  }

  void clear() => _entries.clear();

  /// Monta o relatorio em texto puro, pronto para salvar/compartilhar.
  String exportAsText({String? titulo}) {
    final buffer = StringBuffer();
    if (titulo != null) {
      buffer
        ..writeln(titulo)
        ..writeln('=' * titulo.length)
        ..writeln();
    }
    for (final entry in _entries) {
      buffer.write(entry.toLine());
    }
    return buffer.toString();
  }
}
