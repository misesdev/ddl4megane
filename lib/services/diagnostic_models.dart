import 'package:obd_protocol/obd_protocol.dart';

import '../catalog/catalog.dart';

/// Resultado de tentar conectar a uma central durante a identificacao.
class EcuIdentificationResult {
  const EcuIdentificationResult({required this.central, required this.speedFound});

  final CentralInfo central;

  /// `null` quando a central nao respondeu em nenhuma velocidade
  /// sondada - isso nao impede a identificacao de continuar nas outras.
  final CanBusSpeed? speedFound;

  bool get respondeu => speedFound != null;
}

/// Um codigo de falha lido, com a descricao do catalogo ao lado (ou
/// `null` se o catalogo nao tiver esse codigo - a tela deve mostrar "sem
/// descricao", nunca um palpite).
class DtcFinding {
  const DtcFinding({required this.entry, required this.catalogo});

  final DtcEntry entry;
  final CodigoDtcInfo? catalogo;
}

/// Resultado de ler os codigos de falha de uma central.
class DtcReadResult {
  const DtcReadResult({required this.central, required this.findings, required this.rawResponse, this.erro});

  final CentralInfo central;
  final List<DtcFinding> findings;
  final String rawResponse;

  /// Mensagem de erro em portugues quando a leitura nao deu certo (a tela
  /// deve mostrar isto junto com [rawResponse], nunca so um deles).
  final String? erro;

  bool get sucesso => erro == null;
}

/// Resultado generico de enviar um unico comando (apagar, calibrar,
/// resetar aprendizados) e interpretar a resposta - sem decodificar o
/// significado especifico, que cada chamador faz por cima disto.
class RoutineResult {
  const RoutineResult({required this.sucesso, required this.rawResponse, required this.data, this.erro});

  final bool sucesso;
  final String rawResponse;

  /// Bytes de dados da resposta positiva (vazio se nao teve sucesso).
  final List<int> data;

  final String? erro;
}

/// Resultado de apagar os codigos de uma central.
class EraseDtcResult {
  const EraseDtcResult({required this.central, required this.sucesso, required this.rawResponse, this.erro});

  final CentralInfo central;
  final bool sucesso;
  final String rawResponse;
  final String? erro;
}

/// Status possiveis da rotina de calibracao da EPS (`SRBLID - Angle
/// Calibration` / `SRBLID - Calibration Status`, servico `0x31`,
/// `DAE_X84_Serie_V1.json`).
enum EpsRoutineStatus {
  naoAtivada,
  emAndamento,
  terminadaOk,
  terminadaComFalha,
  terminadaComProblemaGeral,
  desconhecida,
}

extension EpsRoutineStatusLabel on EpsRoutineStatus {
  String get rotulo => switch (this) {
        EpsRoutineStatus.naoAtivada => 'Rotina nao ativada',
        EpsRoutineStatus.emAndamento => 'Rotina em andamento',
        EpsRoutineStatus.terminadaOk => 'Rotina terminada OK',
        EpsRoutineStatus.terminadaComFalha => 'Rotina terminada com falha',
        EpsRoutineStatus.terminadaComProblemaGeral => 'Rotina terminada com problema geral',
        EpsRoutineStatus.desconhecida => 'Status desconhecido',
      };
}

/// Resultado de executar ou consultar a calibracao da EPS.
class EpsCalibrationResult {
  const EpsCalibrationResult({required this.sucesso, required this.rawResponse, this.status, this.erro});

  final bool sucesso;
  final String rawResponse;
  final EpsRoutineStatus? status;
  final String? erro;
}

/// Resultado de resetar os aprendizados do motor.
class MotorLearningResetResult {
  const MotorLearningResetResult({required this.sucesso, required this.rawResponse, this.erro});

  final bool sucesso;
  final String rawResponse;
  final String? erro;
}

/// Resultado de ler um quadro de dados ao vivo (`21 01` da EPS, `21 A0`
/// do motor).
class LiveFrameResult {
  const LiveFrameResult({required this.sucesso, required this.rawResponse, this.leituras = const [], this.erro});

  final bool sucesso;
  final String rawResponse;
  final List<FrameFieldReading> leituras;
  final String? erro;
}

/// Resultado de ler a identificacao (`21 80`) de uma central.
class IdentificationResult {
  const IdentificationResult({required this.sucesso, required this.rawResponse, this.info, this.erro});

  final bool sucesso;
  final String rawResponse;
  final IdentificationInfo? info;
  final String? erro;
}

/// Em qual instante o snapshot do motor foi tirado, em relacao ao
/// momento em que a falha foi registrada.
enum MotorContextSnapshotMoment { agora, antes512ms, antes1024ms }

/// Resultado de ler um quadro de contexto do motor ("freeze frame"
/// proprietario Renault, servico `0x12`) - os campos numericos/
/// categoricos ao lado do codigo de falha associado a esse contexto.
class ContextFrameResult {
  const ContextFrameResult({
    required this.sucesso,
    required this.rawResponse,
    this.leituras = const [],
    this.codigoFalha,
    this.erro,
  });

  final bool sucesso;
  final String rawResponse;
  final List<FrameFieldReading> leituras;
  final DtcCode? codigoFalha;
  final String? erro;
}
