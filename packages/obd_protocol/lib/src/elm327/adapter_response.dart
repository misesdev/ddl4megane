/// Classificacao de uma resposta bruta do adaptador ELM327.
///
/// As strings de erro reconhecidas (`NO DATA`, `CAN ERROR`, `BUFFER FULL`,
/// `UNABLE TO CONNECT`, `STOPPED`, `?`, `RX ERROR`) sao as mesmas usadas por
/// qualquer adaptador ELM327 (documentadas na folha de dados publica do
/// chip ELM327, nao especificas da Renault nem copiadas do DDT4ALL).
enum AdapterErrorKind {
  /// A central respondeu "sem dados" para o pedido.
  noData,

  /// Erro generico de barramento CAN.
  canError,

  /// Erro de inicializacao/erro de onibus.
  busError,

  /// O buffer do adaptador encheu antes de terminar a resposta.
  bufferFull,

  /// Nao foi possivel estabelecer o barramento com a central.
  unableToConnect,

  /// A operacao foi interrompida (ex: por outro comando chegando).
  stopped,

  /// O adaptador nao reconheceu o comando (`?`).
  unsupported,

  /// Erro de recepcao reportado pelo proprio adaptador.
  rxError,

  /// Nenhuma resposta chegou dentro do prazo configurado.
  timeout,

  /// Erro nao reconhecido por nenhum dos padroes conhecidos.
  unknown,
}

/// Resultado de uma troca com o adaptador: ou dados validos, ou um erro
/// classificado.
sealed class AdapterResponse {
  const AdapterResponse(this.raw);

  /// Texto bruto recebido do adaptador (sem o prompt `>`).
  final String raw;
}

/// Resposta com uma ou mais linhas de dados (hexadecimal).
final class AdapterData extends AdapterResponse {
  const AdapterData(super.raw, this.lines);

  final List<String> lines;
}

/// Resposta classificada como erro.
final class AdapterError extends AdapterResponse {
  const AdapterError(super.raw, this.kind);

  final AdapterErrorKind kind;
}

/// Interpreta o texto bruto devolvido pelo ELM327 (antes de remover apenas
/// o prompt `>` e espacos de borda) e decide se e dado ou erro.
AdapterResponse parseAdapterResponse(String rawFromAdapter) {
  final cleaned = rawFromAdapter.replaceAll('>', '').trim();
  final upper = cleaned.toUpperCase();

  const patterns = <String, AdapterErrorKind>{
    'UNABLE TO CONNECT': AdapterErrorKind.unableToConnect,
    'BUFFER FULL': AdapterErrorKind.bufferFull,
    'NO DATA': AdapterErrorKind.noData,
    'CAN ERROR': AdapterErrorKind.canError,
    'BUS ERROR': AdapterErrorKind.busError,
    'BUS INIT: ERROR': AdapterErrorKind.busError,
    'RX ERROR': AdapterErrorKind.rxError,
    'STOPPED': AdapterErrorKind.stopped,
  };

  for (final entry in patterns.entries) {
    if (upper.contains(entry.key)) {
      return AdapterError(cleaned, entry.value);
    }
  }

  if (upper == '?') {
    return const AdapterError('?', AdapterErrorKind.unsupported);
  }

  if (cleaned.isEmpty) {
    return const AdapterError('', AdapterErrorKind.timeout);
  }

  final lines = cleaned
      .split(RegExp(r'[\r\n]+'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  if (lines.isEmpty) {
    return const AdapterError('', AdapterErrorKind.unknown);
  }

  final reassembled = _reassembleMultiFrameCan(lines);
  if (reassembled != null) {
    return AdapterData(cleaned, [reassembled]);
  }

  return AdapterData(cleaned, lines);
}

/// Reagrupa o formato de varios quadros CAN do ELM327: uma primeira linha
/// so com a contagem total de bytes em hexadecimal, seguida de uma linha
/// por quadro no formato `<indice>:<dados em hex>` (indice 0, 1, 2...),
/// onde o ultimo quadro normalmente vem preenchido com bytes de
/// preenchimento alem da contagem total (documentado na folha de dados
/// publica do chip ELM327 para respostas CAN com mais de 7 bytes de
/// dados, nao especifico da Renault). Devolve `null` se [lines] nao bater
/// com esse formato exato, para nao arriscar remontar algo errado.
String? _reassembleMultiFrameCan(List<String> lines) {
  if (lines.length < 2) return null;

  final headerMatch = RegExp(r'^[0-9A-Fa-f]+$').hasMatch(lines.first);
  if (!headerMatch) return null;

  final frameRegex = RegExp(r'^([0-9A-Fa-f]+):([0-9A-Fa-f]+)$');
  final frames = <int, String>{};
  for (final line in lines.skip(1)) {
    final match = frameRegex.firstMatch(line);
    if (match == null) return null;
    frames[int.parse(match.group(1)!, radix: 16)] = match.group(2)!;
  }

  final indices = frames.keys.toList()..sort();
  for (var i = 0; i < indices.length; i++) {
    if (indices[i] != i) return null;
  }

  final totalBytes = int.parse(lines.first, radix: 16);
  final combined = indices.map((i) => frames[i]!).join();
  final neededHexChars = totalBytes * 2;
  if (combined.length < neededHexChars) return null;

  return combined.substring(0, neededHexChars);
}
