/// Codificacao/decodificacao ISO-TP (ISO 15765-2) para mensagens CAN com
/// mais de 7 bytes de dados uteis.
///
/// Este modulo implementa apenas o padrao publico ISO-TP (quadro unico,
/// primeiro quadro, quadros consecutivos e quadro de controle de fluxo) -
/// nao e copia de nenhum codigo do DDT4ALL, apenas a mesma especificacao
/// publica que qualquer ferramenta OBD precisa seguir.
library;

/// Um quadro CAN de ate 8 bytes, pronto para ser enviado como texto
/// hexadecimal ao ELM327.
typedef CanFrameBytes = List<int>;

const int _singleFrameType = 0x0;
const int _firstFrameType = 0x1;
const int _consecutiveFrameType = 0x2;
const int _flowControlFrameType = 0x3;

/// Monta os quadros CAN (ISO-TP) necessarios para enviar [payload].
///
/// Se [payload] couber em 7 bytes, devolve um unico "quadro unico".
/// Caso contrario devolve um "primeiro quadro" seguido dos "quadros
/// consecutivos" necessarios (sem incluir o quadro de controle de fluxo,
/// que vem da outra ponta).
class IsoTpEncoder {
  const IsoTpEncoder();

  List<CanFrameBytes> encode(List<int> payload) {
    if (payload.length <= 7) {
      return [_singleFrame(payload)];
    }
    return _multiFrame(payload);
  }

  CanFrameBytes _singleFrame(List<int> payload) {
    final frame = <int>[(_singleFrameType << 4) | payload.length, ...payload];
    return _pad(frame);
  }

  List<CanFrameBytes> _multiFrame(List<int> payload) {
    final frames = <CanFrameBytes>[];
    final totalLength = payload.length;

    final firstFrame = <int>[
      (_firstFrameType << 4) | ((totalLength >> 8) & 0xF),
      totalLength & 0xFF,
      ...payload.take(6),
    ];
    frames.add(_pad(firstFrame));

    var remaining = payload.skip(6).toList();
    var sequence = 1;
    while (remaining.isNotEmpty) {
      final chunk = remaining.take(7).toList();
      remaining = remaining.skip(7).toList();
      final frame = <int>[
        (_consecutiveFrameType << 4) | (sequence & 0xF),
        ...chunk,
      ];
      frames.add(_pad(frame));
      sequence++;
    }
    return frames;
  }

  /// Quadro de controle de fluxo ("pode continuar") que deve ser enviado
  /// apos receber um "primeiro quadro" da outra ponta.
  CanFrameBytes flowControlFrame({int blockSize = 0, int separationTimeMs = 0}) {
    return _pad([
      (_flowControlFrameType << 4) | 0x0, // 0x0 = Clear To Send
      blockSize & 0xFF,
      separationTimeMs & 0xFF,
    ]);
  }

  CanFrameBytes _pad(List<int> frame, {int padByte = 0x00}) {
    if (frame.length >= 8) return frame.sublist(0, 8);
    return [...frame, ...List.filled(8 - frame.length, padByte)];
  }
}

/// Remonta uma mensagem ISO-TP a partir dos quadros CAN recebidos, na
/// ordem em que chegaram.
class IsoTpDecoder {
  final List<int> _buffer = [];
  int? _expectedLength;
  int _nextSequence = 1;

  /// Processa um quadro recebido. Devolve o payload completo quando a
  /// mensagem termina, ou `null` se ainda faltam quadros consecutivos.
  ///
  /// Lanca [IsoTpException] se a sequencia dos quadros consecutivos vier
  /// fora de ordem.
  List<int>? addFrame(CanFrameBytes frame) {
    if (frame.isEmpty) {
      throw IsoTpException('Quadro CAN vazio');
    }
    final frameType = (frame[0] >> 4) & 0xF;
    switch (frameType) {
      case _singleFrameType:
        final length = frame[0] & 0xF;
        return frame.sublist(1, 1 + length);

      case _firstFrameType:
        final length = ((frame[0] & 0xF) << 8) | frame[1];
        _expectedLength = length;
        _buffer
          ..clear()
          ..addAll(frame.sublist(2, frame.length));
        _nextSequence = 1;
        return _completeIfReady();

      case _consecutiveFrameType:
        final sequence = frame[0] & 0xF;
        if (_expectedLength == null) {
          throw IsoTpException('Quadro consecutivo recebido sem primeiro quadro');
        }
        if (sequence != _nextSequence % 16) {
          throw IsoTpException(
              'Sequencia ISO-TP fora de ordem: esperado ${_nextSequence % 16}, recebido $sequence');
        }
        _buffer.addAll(frame.sublist(1, frame.length));
        _nextSequence++;
        return _completeIfReady();

      case _flowControlFrameType:
        // Quadro de controle de fluxo: nao faz parte dos dados, ignorado
        // pelo lado que esta montando a resposta recebida.
        return null;

      default:
        throw IsoTpException('Tipo de quadro ISO-TP desconhecido: $frameType');
    }
  }

  List<int>? _completeIfReady() {
    final expected = _expectedLength;
    if (expected != null && _buffer.length >= expected) {
      final result = _buffer.sublist(0, expected);
      _buffer.clear();
      _expectedLength = null;
      return result;
    }
    return null;
  }
}

class IsoTpException implements Exception {
  IsoTpException(this.message);

  final String message;

  @override
  String toString() => 'IsoTpException: $message';
}
