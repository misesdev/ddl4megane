/// Sistema indicado pelos dois bits mais altos do primeiro byte de um DTC
/// (padrao SAE J2012 / ISO 15031-6, publico, nao especifico Renault).
enum DtcSystem {
  powertrain('P'),
  chassis('C'),
  body('B'),
  network('U');

  const DtcSystem(this.letter);

  final String letter;

  static DtcSystem fromBits(int twoBits) {
    switch (twoBits & 0x3) {
      case 0:
        return DtcSystem.powertrain;
      case 1:
        return DtcSystem.chassis;
      case 2:
        return DtcSystem.body;
      default:
        return DtcSystem.network;
    }
  }
}

/// Representa um codigo de falha (DTC) no formato SAE (ex: `P0120`,
/// `B1402`, `C1602`), convertido a partir dos dois bytes brutos lidos da
/// central.
///
/// Conversao: os 2 bits mais altos do primeiro byte definem a letra
/// (00=P, 01=C, 10=B, 11=U); os 2 bits seguintes sao o primeiro digito
/// (0-3); o nibble baixo do primeiro byte e o segundo digito; o byte
/// inteiro seguinte vira o terceiro e quarto digito. Exemplo confirmado
/// pelo usuario: bruto `9402` -> `B1402`, bruto `5602` -> `C1602`.
class DtcCode {
  const DtcCode._(this.system, this.digit1, this.digit2, this.digit3, this.digit4);

  factory DtcCode.fromBytes(int highByte, int lowByte) {
    final system = DtcSystem.fromBits(highByte >> 6);
    final digit1 = (highByte >> 4) & 0x3;
    final digit2 = highByte & 0xF;
    final digit3 = (lowByte >> 4) & 0xF;
    final digit4 = lowByte & 0xF;
    return DtcCode._(system, digit1, digit2, digit3, digit4);
  }

  /// Monta a partir de uma string hexadecimal de 4 caracteres (ex: `"9402"`).
  factory DtcCode.fromRawHex(String fourHexChars) {
    final value = int.parse(fourHexChars, radix: 16);
    return DtcCode.fromBytes((value >> 8) & 0xFF, value & 0xFF);
  }

  /// Monta diretamente a partir do sistema e dos 4 digitos do codigo SAE
  /// (ex: `DtcCode.fromDigits(DtcSystem.powertrain, 0, 1, 2, 0)` para
  /// `P0120`). Usado pelo simulador para montar respostas de exemplo a
  /// partir dos codigos do catalogo.
  factory DtcCode.fromDigits(DtcSystem system, int digit1, int digit2, int digit3, int digit4) {
    return DtcCode._(system, digit1 & 0x3, digit2 & 0xF, digit3 & 0xF, digit4 & 0xF);
  }

  final DtcSystem system;
  final int digit1;
  final int digit2;
  final int digit3;
  final int digit4;

  static String _hexDigit(int n) => n.toRadixString(16).toUpperCase();

  /// Codigo no formato SAE, ex: `B1402`.
  String get code =>
      '${system.letter}$digit1${_hexDigit(digit2)}${_hexDigit(digit3)}${_hexDigit(digit4)}';

  /// Reconstroi os dois bytes brutos originais (inverso de [fromBytes]).
  /// Usado pelo simulador para montar respostas de exemplo.
  (int highByte, int lowByte) toBytes() {
    final systemBits = DtcSystem.values.indexOf(system);
    final highByte = (systemBits << 6) | (digit1 << 4) | digit2;
    final lowByte = (digit3 << 4) | digit4;
    return (highByte, lowByte);
  }

  @override
  String toString() => code;

  @override
  bool operator ==(Object other) => other is DtcCode && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
