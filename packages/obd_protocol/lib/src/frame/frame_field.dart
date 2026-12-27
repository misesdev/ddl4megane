/// Decodificacao generica de "quadros" de dados do servico `0x21`
/// (ReadDataByLocalIdentifier) no formato usado pelos arquivos de central
/// Renault do DDT4ALL: um campo e descrito por `firstbyte` (posicao do
/// byte na resposta, contando o SID como byte 1), `bitoffset`/`bitscount`
/// (quando o campo ocupa so alguns bits dentro de um byte) e uma formula
/// opcional (`step`/`divideby`/`offset`) para converter o valor bruto em
/// unidade fisica.
///
/// Esta classe so sabe extrair e converter bytes - os campos de cada
/// central (quais existem, em que posicao, com que formula) ficam em
/// `eps_live_frame.dart` e `motor_live_frame.dart`, cada um citando o
/// arquivo de origem no DDT4ALL.
library;

/// Um campo dentro de um quadro de dados.
class FrameField {
  const FrameField({
    required this.nome,
    required this.firstByte,
    this.bitOffset = 0,
    required this.bitsCount,
    this.signed = false,
    this.step,
    this.divideBy,
    this.offset,
    this.unidade,
    this.lista,
  });

  final String nome;

  /// Posicao do byte na resposta, 1-indexada, contando o SID (primeiro
  /// byte da resposta) como byte 1 - mesma convencao do DDT4ALL.
  final int firstByte;

  /// Deslocamento em bits dentro do byte de `firstByte`, usado quando o
  /// campo ocupa so parte de um byte (ex: 2 bits).
  final int bitOffset;

  final int bitsCount;
  final bool signed;

  /// Formula de conversao: `valor = bruto * (step ?? 1) / (divideBy ?? 1)
  /// + (offset ?? 0)`. Quando nenhum dos tres esta definido (e o campo
  /// nao e categorico), o valor bruto e mostrado como esta - marcado
  /// como "sem fator de escala confirmado" pelo chamador, nunca com uma
  /// formula inventada.
  final double? step;
  final double? divideBy;
  final double? offset;

  final String? unidade;

  /// Para campos categoricos (ex: status de calibracao): valor bruto ->
  /// texto. Quando preenchido, [valorNumerico] de [FrameFieldReading] e
  /// sempre nulo.
  final Map<int, String>? lista;

  bool get categorico => lista != null;

  /// Se a formula de conversao para unidade fisica esta documentada na
  /// fonte (ou o campo e categorico, que dispensa formula numerica).
  bool get escalaConfirmada => categorico || step != null || divideBy != null || offset != null;
}

/// Resultado de ler um [FrameField] a partir dos bytes de uma resposta.
class FrameFieldReading {
  const FrameFieldReading({required this.field, required this.rawValue, this.valorNumerico, this.valorCategorico});

  final FrameField field;
  final int rawValue;
  final double? valorNumerico;
  final String? valorCategorico;
}

/// Extrai o valor bruto (inteiro) de um campo a partir de [data] - os
/// bytes da resposta **sem** o SID (ou seja, `data[0]` e o primeiro byte
/// depois do SID: para um pedido `0x21`, isso e o identificador local
/// ecoado).
int extractRawField(
  List<int> data, {
  required int firstByte,
  int bitOffset = 0,
  required int bitsCount,
}) {
  final startIndex = firstByte - 2; // SID nao esta em `data`.
  if (bitOffset == 0 && bitsCount % 8 == 0) {
    final byteCount = bitsCount ~/ 8;
    var raw = 0;
    for (var i = 0; i < byteCount; i++) {
      raw = (raw << 8) | data[startIndex + i];
    }
    return raw;
  }
  // Campo dentro de um unico byte, com deslocamento de bits.
  final byte = data[startIndex];
  final mask = (1 << bitsCount) - 1;
  return (byte >> bitOffset) & mask;
}

int _applySignedness(int raw, int bitsCount) {
  final signBit = 1 << (bitsCount - 1);
  if (raw & signBit != 0) {
    return raw - (1 << bitsCount);
  }
  return raw;
}

/// Le um unico campo.
FrameFieldReading readField(FrameField field, List<int> data) {
  final rawUnsigned = extractRawField(
    data,
    firstByte: field.firstByte,
    bitOffset: field.bitOffset,
    bitsCount: field.bitsCount,
  );
  final raw = field.signed ? _applySignedness(rawUnsigned, field.bitsCount) : rawUnsigned;

  if (field.lista != null) {
    return FrameFieldReading(
      field: field,
      rawValue: raw,
      valorCategorico: field.lista![raw] ?? 'desconhecido ($raw)',
    );
  }

  // Formula do DDT4ALL: valor = (bruto * step + offset) / divideBy - a
  // ordem importa quando um campo tem step/offset/divideBy ao mesmo
  // tempo (ex: angulo do volante do ESP: (bruto - 32767) / 10).
  double valor = raw.toDouble();
  if (field.step != null) valor *= field.step!;
  if (field.offset != null) valor += field.offset!;
  if (field.divideBy != null) valor /= field.divideBy!;

  return FrameFieldReading(field: field, rawValue: raw, valorNumerico: valor);
}

/// Le todos os campos de [fields] a partir de [data].
List<FrameFieldReading> readFrame(List<FrameField> fields, List<int> data) {
  return fields.map((f) => readField(f, data)).toList();
}
