import 'dtc_code.dart';

/// Uma entrada de falha lida pelo pedido `17 FF 00` (ReadDTCByStatus).
class DtcEntry {
  const DtcEntry(this.code, this.statusByte);

  final DtcCode code;

  /// Byte de status bruto (ex: ativo/pendente/confirmado). Mostrado sempre
  /// ao lado do codigo, sem traduzir bit a bit porque o significado de
  /// cada bit nao foi confirmado para as centrais do X84.
  final int statusByte;
}

/// Interpreta os dados de uma resposta positiva ao servico `0x17`
/// (ReadDiagnosticTroubleCodesByStatus).
///
/// Formato: `[numeroDeDTCs, (byteAlto, byteBaixo, status) x N]` - formato
/// padrao do servico 0x17 do KWP2000 (ISO 14230-3), compativel com os
/// campos `FirstDTC`/`NDTC`/`MoreDTC`/`DTC status` encontrados no arquivo
/// da central de direcao do X84 (`DAE_X84_Serie_V1.json`). Ainda assim,
/// sempre mostre os bytes brutos ao lado do resultado: a contagem exata
/// so fica confirmada comparando com a resposta real do carro.
List<DtcEntry> parseReadDtcResponseData(List<int> data) {
  if (data.isEmpty) return const [];
  final count = data[0];
  final entries = <DtcEntry>[];
  var offset = 1;
  for (var i = 0; i < count; i++) {
    if (offset + 3 > data.length) break;
    final high = data[offset];
    final low = data[offset + 1];
    final status = data[offset + 2];
    entries.add(DtcEntry(DtcCode.fromBytes(high, low), status));
    offset += 3;
  }
  return entries;
}
