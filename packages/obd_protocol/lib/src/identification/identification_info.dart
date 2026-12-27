/// Decodificacao da resposta de identificacao (`21 80`, "RDBLI - System
/// Identification RENAULT") - mesmo layout de byte confirmado em mais de
/// uma central (motor e EPS), entao tratado aqui como formato padrao
/// Renault, reutilizavel por qualquer central do X84.
///
/// Fonte: `S3000_AD_CAN_3_X84_FLEXFUEL.json` (motor), confirmado tambem
/// em `DAE_X84_Serie_V1.json` (EPS) com o mesmo layout de campos.
/// `minbytes: 24`.
library;

/// Identificadores (nao sao grandezas fisicas - mostrados como hex/texto
/// crus, nunca convertidos com uma formula).
class IdentificationInfo {
  const IdentificationInfo({
    required this.numeroPecaRenault,
    required this.numeroDiagnostico,
    required this.numeroFornecedor,
    required this.numeroHardware,
    required this.numeroPrograma,
    required this.numeroVersaoSoftware,
    required this.numeroCalibracao,
    required this.numeroCalibracaoAjusteFino,
    required this.numeroCalibracaoSistema,
  });

  final String numeroPecaRenault;
  final int numeroDiagnostico;
  final String numeroFornecedor;
  final String numeroHardware;
  final String numeroPrograma;
  final String numeroVersaoSoftware;
  final String numeroCalibracao;
  final int numeroCalibracaoAjusteFino;
  final int numeroCalibracaoSistema;
}

String _hexAt(List<int> data, int firstByte, int bytes) {
  final start = firstByte - 2;
  return data
      .sublist(start, start + bytes)
      .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join();
}

String _asciiAt(List<int> data, int firstByte, int bytes) {
  final start = firstByte - 2;
  return String.fromCharCodes(data.sublist(start, start + bytes));
}

int _intAt(List<int> data, int firstByte, int bytes) {
  final start = firstByte - 2;
  var value = 0;
  for (var i = 0; i < bytes; i++) {
    value = (value << 8) | data[start + i];
  }
  return value;
}

/// Decodifica [data] (bytes da resposta a `21 80`, sem o SID) no formato
/// padrao de identificacao Renault.
IdentificationInfo parseIdentification(List<int> data) {
  return IdentificationInfo(
    numeroPecaRenault: _hexAt(data, 3, 5),
    numeroDiagnostico: _intAt(data, 8, 1),
    numeroFornecedor: _asciiAt(data, 9, 3),
    numeroHardware: _hexAt(data, 12, 5),
    numeroPrograma: _hexAt(data, 17, 2),
    numeroVersaoSoftware: _hexAt(data, 19, 2),
    numeroCalibracao: _hexAt(data, 21, 2),
    numeroCalibracaoAjusteFino: _intAt(data, 23, 1),
    numeroCalibracaoSistema: _intAt(data, 24, 1),
  );
}
