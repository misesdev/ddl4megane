import 'package:obd_protocol/obd_protocol.dart';

import '../catalog/catalog.dart';
import '../logging/exchange_log.dart';
import '../security/diagnostic_level.dart';
import '../security/security_lock.dart';
import 'diagnostic_models.dart';

/// Orquestra uma sessao de diagnostico completa: inicializa o adaptador,
/// testa a capacidade dele, identifica as centrais do catalogo, le os
/// codigos de falha das que responderam e executa as rotinas de
/// manutencao implementadas (apagar codigos, calibrar a EPS, resetar
/// aprendizados do motor).
///
/// Todo comando passa pela [SecurityLock] antes de ir para o
/// [Elm327Driver] - esta classe nunca monta nem envia um comando que a
/// trava recusou.
class DiagnosticService {
  DiagnosticService({
    required this.driver,
    required this.catalog,
    required this.log,
    this.securityLock = const SecurityLock(),
    this.logFilePath,
  });

  final Elm327Driver driver;
  final Catalog catalog;
  final ExchangeLog log;
  final SecurityLock securityLock;

  /// Caminho do arquivo onde cada comando/resposta desta sessao esta
  /// sendo gravado em tempo real (ver `SessionFileLogger`), ou `null` se
  /// nao foi configurado. Mostrado na tela de relatorio.
  final String? logFilePath;

  /// Qual central esta selecionada agora no adaptador (cabecalho/filtro
  /// CAN + sessao de diagnostico aberta), e quando foi o ultimo pedido
  /// que deu certo nela.
  ///
  /// Reabrir a sessao de diagnostico (`10 C0`) antes de cada comando
  /// parecia mais seguro, mas reabrir sessao no meio de uma rotina em
  /// andamento (ex: calibracao da EPS) faz a central "esquecer" o estado
  /// da rotina - o proprio DDT4ALL evita reabrir sessao a toa pelo mesmo
  /// motivo (variavel `self.currentsession` em `param_widget.py`). Por
  /// isso so reconectamos quando trocamos de central ou quando a sessao
  /// pode ter expirado por inatividade.
  String? _activeEcuId;
  DateTime? _lastExchangeAt;
  static const Duration _sessionAssumedValidFor = Duration(seconds: 4);

  /// Ultimo resultado de leitura de codigos (sucesso ou erro) de cada
  /// central visitada nesta sessao, indexado pelo id da central - usado
  /// pela tela de Relatorio para mostrar as falhas encontradas em cada
  /// modulo sem precisar ler a central de novo.
  final Map<String, DtcReadResult> _ultimosResultadosPorCentral = {};
  Map<String, DtcReadResult> get ultimosResultadosPorCentral => Map.unmodifiable(_ultimosResultadosPorCentral);

  /// Libera a conexao de verdade (porta serial, etc). Chame ao
  /// desconectar - sem isso, a porta pode continuar "ocupada" para o
  /// sistema e a proxima tentativa de conectar falha.
  Future<void> dispose() => driver.close();

  Future<void> initializeAdapter() async {
    await driver.resetAndBasicInit();
    log.add('ATZ + inicializacao basica', 'ver teste do adaptador para detalhes por comando');
  }

  Future<List<AtCommandTestResult>> testAdapter() async {
    final results = await driver.testAdapter();
    for (final r in results) {
      log.add(r.command.command, r.rawResponse, interpretation: _outcomeLabel(r.outcome));
    }
    return results;
  }

  String _outcomeLabel(AtCommandOutcome outcome) => switch (outcome) {
        AtCommandOutcome.accepted => 'aceito',
        AtCommandOutcome.rejected => 'recusado pelo adaptador',
        AtCommandOutcome.noResponse => 'sem resposta',
      };

  /// Identifica cada central do catalogo, uma por vez. Uma central sem
  /// resposta nao impede as outras de serem testadas.
  Future<List<EcuIdentificationResult>> identifyEcus({Duration timeout = const Duration(seconds: 3)}) async {
    final results = <EcuIdentificationResult>[];
    for (final central in catalog.centrais) {
      final decision = securityLock.checkCommand(
        commandHex: central.sessaoAbertura,
        level: DiagnosticLevel.ler,
        ecuId: central.id,
      );
      if (!decision.allowed) {
        log.add('conectar ${central.id}', 'recusado pela trava', interpretation: decision.reason);
        results.add(EcuIdentificationResult(central: central, speedFound: null));
        continue;
      }

      CanBusSpeed? speed;
      final tentativas = <String>[];
      try {
        speed = await driver.connectToCanEcu(
          txId: central.enderecoEnvio,
          rxId: central.enderecoResposta,
          sessionRequestHex: central.sessaoAbertura,
          timeout: timeout,
          onAttempt: (velocidade, resultado) => tentativas.add('${_speedLabel(velocidade)}: ${resultado.rawResponse}'),
        );
        log.add(
          'conectar ${central.id} (${central.enderecoEnvio}->${central.enderecoResposta})',
          // Mesmo quando nenhuma velocidade funciona, grava a resposta
          // bruta de cada tentativa - "sem resposta" sozinho nao diz se
          // foi timeout de verdade ou uma resposta que o programa nao
          // reconheceu (ex: "WRONG RESPONSE", "UNABLE TO CONNECT").
          speed == null ? (tentativas.isEmpty ? 'sem resposta' : tentativas.join(' | ')) : 'conectado em ${_speedLabel(speed)}',
        );
      } catch (e) {
        // Um erro de conexao de verdade (ex: porta caiu) nao pode travar
        // a identificacao das outras centrais.
        log.add('conectar ${central.id}', tentativas.isEmpty ? 'erro de conexao' : tentativas.join(' | '), interpretation: '$e');
        speed = null;
      }
      if (speed != null) {
        _activeEcuId = central.id;
        _lastExchangeAt = DateTime.now();
      }
      results.add(EcuIdentificationResult(central: central, speedFound: speed));
    }
    return results;
  }

  String _speedLabel(CanBusSpeed speed) => switch (speed) {
        CanBusSpeed.kbps500 => '500 kbps',
        CanBusSpeed.kbps250 => '250 kbps',
      };

  static const String _readDtcHex = '17FF00';
  static const String _eraseDtcHex = '14FF00';
  static const String _identificationHex = '2180';
  static const String _epsAngleCalibrationHex = '310100';
  static const String _epsCalibrationStatusHex = '310101';
  static const String _motorResetLearningsHex = '11FF';

  Future<DtcReadResult> readDtc(CentralInfo central) async {
    final result = await _runCommand(
      central: central,
      commandHex: _readDtcHex,
      level: DiagnosticLevel.ler,
      acaoLabel: 'ler codigos ${central.id}',
    );

    if (!result.sucesso) {
      final falha = DtcReadResult(central: central, findings: const [], rawResponse: result.rawResponse, erro: result.erro);
      _ultimosResultadosPorCentral[central.id] = falha;
      return falha;
    }

    final entries = parseReadDtcResponseData(result.data);
    final findings = entries
        .map((e) => DtcFinding(entry: e, catalogo: catalog.buscarCodigo(e.code.code, central: central.id)))
        .toList();
    final sucesso = DtcReadResult(central: central, findings: findings, rawResponse: result.rawResponse, erro: null);
    _ultimosResultadosPorCentral[central.id] = sucesso;
    return sucesso;
  }

  /// Candidatos EXPERIMENTAIS para leitura de codigos do Airbag - o
  /// pedido padrao `17 FF 00` devolve "servico nao suportado" so nesta
  /// central (ver docs/protocolo.md, secao 14). Servicos KWP2000/ISO
  /// 14230-3 publicos para o mesmo proposito, ainda nao confirmados para
  /// esta central - usados so pela tela de diagnostico experimental.
  static const List<(String hex, String descricao)> kAirbagDtcReadCandidates = [
    ('13', 'ReadDiagnosticTroubleCodes (0x13), sem parametro'),
    ('13FF00', 'ReadDiagnosticTroubleCodes (0x13), sentinela FF00'),
    ('1802FF00', 'ReadDiagnosticTroubleCodesByStatus (0x18), PID 02 "Stored DTC"'),
    ('1803FF00', 'ReadDiagnosticTroubleCodesByStatus (0x18), PID 03 "Supported DTC"'),
    ('18FF00', 'ReadDiagnosticTroubleCodesByStatus (0x18), formato curto'),
  ];

  /// Tenta um dos [kAirbagDtcReadCandidates] contra a central Airbag -
  /// so leitura, nunca grava nada. Devolve o resultado cru (sem tentar
  /// decodificar como se fosse o formato do `17 FF 00`, que pode nao se
  /// aplicar a outro servico) para o usuario comparar manualmente.
  Future<RoutineResult> tryAirbagDtcReadCandidate(String commandHex) {
    final airbag = catalog.buscarCentral('Airbag');
    if (airbag == null) {
      return Future.value(const RoutineResult(sucesso: false, rawResponse: '', data: [], erro: 'Central Airbag nao esta no catalogo.'));
    }
    return _runCommand(
      central: airbag,
      commandHex: commandHex,
      level: DiagnosticLevel.ler,
      acaoLabel: 'testar leitura alternativa Airbag ($commandHex)',
    );
  }

  /// Apaga todos os codigos de falha guardados numa central
  /// (ClearDiagnosticInformation, grupo "todos" - `14 FF 00`, confirmado
  /// em 4 arquivos diferentes do DDT4ALL, ver docs/protocolo.md).
  Future<EraseDtcResult> eraseDtc(CentralInfo central) async {
    final result = await _runCommand(
      central: central,
      commandHex: _eraseDtcHex,
      level: DiagnosticLevel.apagar,
      acaoLabel: 'apagar codigos ${central.id}',
    );
    return EraseDtcResult(
      central: central,
      sucesso: result.sucesso,
      rawResponse: result.rawResponse,
      erro: result.erro,
    );
  }

  /// Le a identificacao (`21 80`) de uma central: numero de peca,
  /// hardware, software, fornecedor, etc. Formato padrao Renault,
  /// confirmado igual no motor e na EPS - ver
  /// `packages/obd_protocol/lib/src/identification/identification_info.dart`.
  Future<IdentificationResult> readIdentification(CentralInfo central) async {
    final result = await _runCommand(
      central: central,
      commandHex: _identificationHex,
      level: DiagnosticLevel.ler,
      acaoLabel: 'identificacao ${central.id}',
    );
    if (!result.sucesso) {
      return IdentificationResult(sucesso: false, rawResponse: result.rawResponse, erro: result.erro);
    }
    try {
      final info = parseIdentification(result.data);
      return IdentificationResult(sucesso: true, rawResponse: result.rawResponse, info: info);
    } on RangeError {
      return IdentificationResult(
        sucesso: false,
        rawResponse: result.rawResponse,
        erro: 'A resposta veio mais curta do que o esperado para decodificar a identificacao.',
      );
    }
  }

  /// Le o status do aprendizado de alcool/gasolina do Hi-Flex (`21 A7`) -
  /// este motor nao tem sensor fisico de etanol, so inferencia por
  /// software via sonda lambda.
  Future<LiveFrameResult> readMotorFlexStatus() async {
    return _readLiveFrame(
      ecuId: 'Motor',
      commandHex: kMotorFlexFrameRequestHex,
      fields: kMotorFlexFrameFields,
      acaoLabel: 'status flex-fuel do motor',
    );
  }

  /// Le os contadores do contexto de uma falha do motor (`12 00 04 00
  /// 00`) - quantas vezes ocorreu, ha quantos km, quantos resets desde
  /// entao, e qual o codigo de falha associado.
  Future<ContextFrameResult> readMotorContextCounters() async {
    return _readContextFrame(
      commandHex: kMotorContextCountersRequestHex,
      fields: kMotorContextCountersFields,
      dtcFirstByte: kMotorContextCountersDtcFirstByte,
      acaoLabel: 'contexto da falha (contadores) - motor',
    );
  }

  /// Le o snapshot do motor no instante de uma falha (`12 01 04 00 00`),
  /// 512ms antes (`12 02 04 00 00`) ou 1024ms antes (`12 03 04 00 00`).
  Future<ContextFrameResult> readMotorContextSnapshot(MotorContextSnapshotMoment momento) async {
    final commandHex = switch (momento) {
      MotorContextSnapshotMoment.agora => kMotorContextSnapshotNowRequestHex,
      MotorContextSnapshotMoment.antes512ms => kMotorContextSnapshot512msRequestHex,
      MotorContextSnapshotMoment.antes1024ms => kMotorContextSnapshot1024msRequestHex,
    };
    return _readContextFrame(
      commandHex: commandHex,
      fields: kMotorContextSnapshotFields,
      dtcFirstByte: kMotorContextSnapshotDtcFirstByte,
      acaoLabel: 'contexto da falha (snapshot ${momento.name}) - motor',
    );
  }

  Future<ContextFrameResult> _readContextFrame({
    required String commandHex,
    required List<FrameField> fields,
    required int dtcFirstByte,
    required String acaoLabel,
  }) async {
    final motor = catalog.buscarCentral('Motor');
    if (motor == null) {
      return const ContextFrameResult(sucesso: false, rawResponse: '', erro: 'Central Motor nao esta no catalogo.');
    }

    final result = await _runCommand(central: motor, commandHex: commandHex, level: DiagnosticLevel.ler, acaoLabel: acaoLabel);
    if (!result.sucesso) {
      return ContextFrameResult(sucesso: false, rawResponse: result.rawResponse, erro: result.erro);
    }

    try {
      final leituras = readFrame(fields, result.data);
      final dtcRaw = extractRawField(result.data, firstByte: dtcFirstByte, bitsCount: 16);
      final codigoFalha = DtcCode.fromBytes((dtcRaw >> 8) & 0xFF, dtcRaw & 0xFF);
      return ContextFrameResult(sucesso: true, rawResponse: result.rawResponse, leituras: leituras, codigoFalha: codigoFalha);
    } on RangeError {
      return ContextFrameResult(
        sucesso: false,
        rawResponse: result.rawResponse,
        erro: 'A resposta veio mais curta do que o esperado para decodificar o quadro.',
      );
    }
  }

  /// Executa a rotina de calibracao do angulo da EPS (`SRBLID - Angle
  /// Calibration`, `31 01 00`, `DAE_X84_Serie_V1.json`) - o procedimento
  /// que o manual tecnico da Renault associa a correcao do DF053/C1602
  /// ("configuracao da central, calibracao nao feita").
  Future<EpsCalibrationResult> calibrateEpsAngle() async {
    return _runEpsRoutine(_epsAngleCalibrationHex, 'calibrar EPS (executar)');
  }

  /// Consulta o status da calibracao da EPS (`SRBLID - Calibration
  /// Status`, `31 01 01`), sem disparar a rotina de novo.
  Future<EpsCalibrationResult> checkEpsCalibrationStatus() async {
    return _runEpsRoutine(_epsCalibrationStatusHex, 'calibrar EPS (consultar status)');
  }

  Future<EpsCalibrationResult> _runEpsRoutine(String commandHex, String acaoLabel) async {
    final eps = catalog.buscarCentral('EPS');
    if (eps == null) {
      return const EpsCalibrationResult(
        sucesso: false,
        rawResponse: '',
        erro: 'Central EPS nao esta no catalogo.',
      );
    }

    final result = await _runCommand(central: eps, commandHex: commandHex, level: DiagnosticLevel.gravar, acaoLabel: acaoLabel);
    if (!result.sucesso) {
      return EpsCalibrationResult(sucesso: false, rawResponse: result.rawResponse, erro: result.erro);
    }

    final status = result.data.length >= 2 ? _parseEpsRoutineStatus(result.data[1]) : EpsRoutineStatus.desconhecida;
    return EpsCalibrationResult(sucesso: true, rawResponse: result.rawResponse, status: status);
  }

  /// Tabela de status da rotina (`DAE_X84_Serie_V1.json`, dataitem
  /// "Routine Status"): `0`=nao ativada, `1`=em andamento, `2`=terminada
  /// OK, `4`=terminada com falha, `8`=terminada com problema geral.
  EpsRoutineStatus _parseEpsRoutineStatus(int statusByte) => switch (statusByte) {
        0 => EpsRoutineStatus.naoAtivada,
        1 => EpsRoutineStatus.emAndamento,
        2 => EpsRoutineStatus.terminadaOk,
        4 => EpsRoutineStatus.terminadaComFalha,
        8 => EpsRoutineStatus.terminadaComProblemaGeral,
        _ => EpsRoutineStatus.desconhecida,
      };

  /// Le o quadro de dados ao vivo da EPS (`21 01`, "RDBLI - System
  /// Frame") - angulo, torque, status de calibracao/indexacao e mais,
  /// ver `docs/protocolo.md`. So leitura, nivel LER - nao executa nem
  /// repete a calibracao.
  Future<LiveFrameResult> readEpsLiveFrame() async {
    return _readLiveFrame(ecuId: 'EPS', commandHex: kEpsLiveFrameRequestHex, fields: kEpsLiveFrameFields, acaoLabel: 'dados ao vivo EPS');
  }

  /// Le o quadro de dados ao vivo do motor (`21 A0`, "Trame 01:
  /// Parametres generaux") - rotacao, temperaturas, pressoes, etc. Este
  /// motor nao responde a PIDs OBD-II padrao (modo 01) - so a este
  /// formato proprietario Renault.
  Future<LiveFrameResult> readMotorLiveFrame() async {
    return _readLiveFrame(ecuId: 'Motor', commandHex: kMotorLiveFrameRequestHex, fields: kMotorLiveFrameFields, acaoLabel: 'dados ao vivo motor');
  }

  /// Le o resumo rapido de status do airbag (`21 02`, "Synthese etat
  /// UCE"): se ja disparou, se a central precisa ser trocada, contadores
  /// de falha e quilometragem de acendimento/apagamento da luz.
  Future<LiveFrameResult> readAirbagStatusSummary() async {
    return _readLiveFrame(
      ecuId: 'Airbag',
      commandHex: kAirbagStatusSummaryRequestHex,
      fields: kAirbagStatusSummaryFields,
      acaoLabel: 'resumo de status do airbag',
    );
  }

  /// Le o telegrama de colisao 1 (`21 A2`) ou 2 (`21 A3`, mesmo layout) -
  /// velocidade/frenagem antes do crash, quilometragem e hora.
  Future<LiveFrameResult> readAirbagCrashTelegram({required int numero}) async {
    final commandHex = numero == 1 ? kAirbagCrashTelegram1RequestHex : kAirbagCrashTelegram2RequestHex;
    return _readLiveFrame(
      ecuId: 'Airbag',
      commandHex: commandHex,
      fields: kAirbagCrashTelegramFields,
      acaoLabel: 'telegrama de crash $numero do airbag',
    );
  }

  /// Le a velocidade de cada roda e do veiculo (`21 04`, ABS/ESP).
  Future<LiveFrameResult> readAbsEspSpeeds() async {
    return _readLiveFrame(ecuId: 'AbsEsp', commandHex: kAbsEspSpeedsRequestHex, fields: kAbsEspSpeedsFields, acaoLabel: 'velocidade das rodas');
  }

  /// Le o status geral do ABS/ESP (`21 06`): tensao, pedal de freio,
  /// disponibilidade do ABS/EBV e, se o carro tiver ESP, do ESP/MSR.
  Future<LiveFrameResult> readAbsEspSystemStatus() async {
    return _readLiveFrame(
      ecuId: 'AbsEsp',
      commandHex: kAbsEspSystemStatusRequestHex,
      fields: kAbsEspSystemStatusFields,
      acaoLabel: 'status do ABS/ESP',
    );
  }

  /// Le a dinamica do veiculo (`21 07`): angulo do volante, aceleracoes e
  /// velocidade de guinada. So existe se o carro tiver ESP - se nao
  /// tiver, a central nao responde (tratado como qualquer outra central
  /// sem resposta, nao e erro).
  Future<LiveFrameResult> readEspDynamics() async {
    return _readLiveFrame(ecuId: 'AbsEsp', commandHex: kEspDynamicsRequestHex, fields: kEspDynamicsFields, acaoLabel: 'dinamica do veiculo (ESP)');
  }

  /// Le a variante do veiculo configurada no ABS/ESP (`21 01`) - so para
  /// confirmar motor/cambio.
  Future<LiveFrameResult> readAbsEspVehicleVariant() async {
    return _readLiveFrame(
      ecuId: 'AbsEsp',
      commandHex: kAbsEspVehicleVariantRequestHex,
      fields: kAbsEspVehicleVariantFields,
      acaoLabel: 'variante do veiculo (ABS/ESP)',
    );
  }

  /// Le a configuracao do ar-condicionado (`21 C0`): tipo de carroceria,
  /// se tem sonda de evaporador.
  Future<LiveFrameResult> readAcConfig() async {
    return _readLiveFrame(ecuId: 'ArCondicionado', commandHex: kAcConfigRequestHex, fields: kAcConfigFields, acaoLabel: 'configuracao do ar-condicionado');
  }

  /// Le as temperaturas e tensao do ar-condicionado (`21 C1`).
  Future<LiveFrameResult> readAcInfo1() async {
    return _readLiveFrame(ecuId: 'ArCondicionado', commandHex: kAcInfo1RequestHex, fields: kAcInfo1Fields, acaoLabel: 'dados ao vivo do ar-condicionado (1)');
  }

  /// Le o status de funcionamento do ar-condicionado (`21 C2`):
  /// ventilador, compressor, demanda de AC, posicao das veletas.
  Future<LiveFrameResult> readAcInfo2() async {
    return _readLiveFrame(ecuId: 'ArCondicionado', commandHex: kAcInfo2RequestHex, fields: kAcInfo2Fields, acaoLabel: 'dados ao vivo do ar-condicionado (2)');
  }

  Future<LiveFrameResult> _readLiveFrame({
    required String ecuId,
    required String commandHex,
    required List<FrameField> fields,
    required String acaoLabel,
  }) async {
    final central = catalog.buscarCentral(ecuId);
    if (central == null) {
      return LiveFrameResult(sucesso: false, rawResponse: '', erro: 'Central $ecuId nao esta no catalogo.');
    }

    final result = await _runCommand(central: central, commandHex: commandHex, level: DiagnosticLevel.ler, acaoLabel: acaoLabel);
    if (!result.sucesso) {
      return LiveFrameResult(sucesso: false, rawResponse: result.rawResponse, erro: result.erro);
    }

    try {
      final leituras = readFrame(fields, result.data);
      return LiveFrameResult(sucesso: true, rawResponse: result.rawResponse, leituras: leituras);
    } on RangeError {
      return LiveFrameResult(
        sucesso: false,
        rawResponse: result.rawResponse,
        erro: 'A resposta veio mais curta do que o esperado para decodificar o quadro.',
      );
    }
  }

  /// Reseta TODOS os aprendizados do motor (`ECUReset - Reinit des
  /// Apprentissages`, `11 FF`, modo 255 "tous les apprentissages" -
  /// confirmado em 3 arquivos do motor K4M). Nao existe, nos arquivos
  /// consultados, um comando dedicado so a borboleta - este reseta
  /// tambem marcha lenta, adaptativos de mistura e couplemetro.
  Future<MotorLearningResetResult> resetMotorLearnings() async {
    final motor = catalog.buscarCentral('Motor');
    if (motor == null) {
      return const MotorLearningResetResult(sucesso: false, rawResponse: '', erro: 'Central Motor nao esta no catalogo.');
    }

    final result = await _runCommand(
      central: motor,
      commandHex: _motorResetLearningsHex,
      level: DiagnosticLevel.aprender,
      acaoLabel: 'resetar aprendizados do motor',
    );
    return MotorLearningResetResult(sucesso: result.sucesso, rawResponse: result.rawResponse, erro: result.erro);
  }

  /// Garante que a central certa esta selecionada no adaptador. So manda
  /// `AT SP/SH/CRA` + reabre a sessao de diagnostico se a central mudou
  /// ou se ja faz tempo (mais que [_sessionAssumedValidFor]) desde o
  /// ultimo pedido que deu certo - caso contrario reaproveita a sessao
  /// que ja esta aberta, para nao atrapalhar uma rotina em andamento.
  /// Devolve `null` se a central ja estava conectada (ou acabou de
  /// conectar agora). Se nao conseguiu, devolve um texto com a resposta
  /// bruta de cada velocidade tentada - para quem chamar poder logar o
  /// que realmente veio, nao so "sem resposta".
  Future<String?> _ensureConnected(CentralInfo central) async {
    final agora = DateTime.now();
    final sessaoProvavelmenteValida = _activeEcuId == central.id &&
        _lastExchangeAt != null &&
        agora.difference(_lastExchangeAt!) < _sessionAssumedValidFor;
    if (sessaoProvavelmenteValida) return null;

    final tentativas = <String>[];
    final speed = await driver.connectToCanEcu(
      txId: central.enderecoEnvio,
      rxId: central.enderecoResposta,
      sessionRequestHex: central.sessaoAbertura,
      onAttempt: (velocidade, resultado) => tentativas.add('${_speedLabel(velocidade)}: ${resultado.rawResponse}'),
    );
    if (speed == null) {
      _activeEcuId = null;
      return tentativas.isEmpty ? 'sem resposta' : tentativas.join(' | ');
    }
    _activeEcuId = central.id;
    _lastExchangeAt = agora;
    return null;
  }

  /// Passa [commandHex] pela trava, garante que a central certa esta
  /// selecionada (ver [_ensureConnected]) e interpreta a resposta.
  Future<RoutineResult> _runCommand({
    required CentralInfo central,
    required String commandHex,
    required DiagnosticLevel level,
    required String acaoLabel,
  }) async {
    final decision = securityLock.checkCommand(commandHex: commandHex, level: level, ecuId: central.id);
    if (!decision.allowed) {
      log.add(acaoLabel, 'recusado pela trava', interpretation: decision.reason);
      return RoutineResult(sucesso: false, rawResponse: '', data: const [], erro: decision.reason);
    }

    try {
      final erroDeConexao = await _ensureConnected(central);
      if (erroDeConexao != null) {
        log.add(acaoLabel, erroDeConexao, interpretation: 'sem resposta ao reabrir sessao');
        return RoutineResult(
          sucesso: false,
          rawResponse: erroDeConexao,
          data: const [],
          erro: 'A central nao respondeu ao reabrir a sessao de diagnostico.',
        );
      }

      final result = await driver.sendKwpRequest(hexToBytes(commandHex));

      if (result is ObdExchangeTransportError) {
        // Nao confie mais nesta sessao - a proxima chamada reconecta do
        // zero antes de enviar algo.
        _activeEcuId = null;
        log.add(acaoLabel, result.rawResponse, interpretation: 'erro: ${result.kind.name}');
        return RoutineResult(
          sucesso: false,
          rawResponse: result.rawResponse,
          data: const [],
          erro: _describeTransportError(result.kind),
        );
      }

      _lastExchangeAt = DateTime.now();
      final ok = result as ObdExchangeOk;
      final kwp = ok.kwp;

      if (kwp is KwpPositiveResponse) {
        log.add(acaoLabel, ok.rawResponse, interpretation: 'resposta positiva');
        return RoutineResult(sucesso: true, rawResponse: ok.rawResponse, data: kwp.data);
      }

      if (kwp is KwpNegativeResponse) {
        final descricao = kwp.description;
        log.add(acaoLabel, ok.rawResponse, interpretation: 'resposta negativa 0x${_hex(kwp.nrc)}');
        return RoutineResult(
          sucesso: false,
          rawResponse: ok.rawResponse,
          data: const [],
          erro: descricao ?? 'Resposta negativa 0x${_hex(kwp.nrc)} (sem descricao confirmada para este codigo).',
        );
      }

      // KwpPending: o driver ja tentou de novo o numero de vezes combinado
      // e nao resolveu.
      log.add(acaoLabel, ok.rawResponse, interpretation: 'resposta pendente, sem conclusao');
      return RoutineResult(
        sucesso: false,
        rawResponse: ok.rawResponse,
        data: const [],
        erro: 'A central pediu mais tempo (resposta pendente) e nao respondeu de verdade a tempo.',
      );
    } catch (e) {
      // Qualquer erro de verdade na conexao (ex: Bluetooth caiu no meio
      // da escrita) cai aqui - nunca deixa a excecao subir sem tratar e
      // travar a tela. Marca a sessao como invalida para forcar
      // reconexao na proxima tentativa.
      _activeEcuId = null;
      log.add(acaoLabel, 'erro de conexao', interpretation: '$e');
      return RoutineResult(
        sucesso: false,
        rawResponse: '',
        data: const [],
        erro: 'Erro de conexao: $e',
      );
    }
  }

  String _hex(int value) => value.toRadixString(16).padLeft(2, '0').toUpperCase();

  String _describeTransportError(AdapterErrorKind kind) => switch (kind) {
        AdapterErrorKind.noData => 'Sem dados (NO DATA).',
        AdapterErrorKind.canError => 'Erro no barramento CAN.',
        AdapterErrorKind.busError => 'Erro ao iniciar o barramento.',
        AdapterErrorKind.bufferFull => 'Buffer do adaptador cheio (BUFFER FULL).',
        AdapterErrorKind.unableToConnect => 'Nao foi possivel conectar a central (UNABLE TO CONNECT).',
        AdapterErrorKind.stopped => 'Operacao interrompida (STOPPED).',
        AdapterErrorKind.unsupported => 'O adaptador nao reconheceu o comando ("?").',
        AdapterErrorKind.rxError => 'Erro de recepcao reportado pelo adaptador (RX ERROR).',
        AdapterErrorKind.timeout => 'Sem resposta dentro do prazo.',
        AdapterErrorKind.unknown => 'Resposta nao reconhecida pelo programa.',
      };
}
