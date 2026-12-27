import 'package:obd_protocol/obd_protocol.dart';

import '../connection_exceptions.dart';
import 'simulator_scenario.dart';

/// Implementacao de [ObdTransport] que nao fala com hardware nenhum -
/// devolve respostas gravadas, para o aplicativo inteiro poder ser usado
/// e testado sem o carro (item 8 das regras de qualidade da etapa 1).
class SimulatorTransport implements ObdTransport {
  SimulatorTransport({this.scenario = SimulatorScenario.tudoNormal});

  final SimulatorScenario scenario;

  String? _tx;
  String? _rx;
  int _commandCount = 0;

  /// Endereco de envio (tx) -> id da central, igual ao catalogo
  /// (assets/catalogo/x84_megane2.json).
  static const Map<String, String> _ecuByTxAddress = {
    '7E0': 'Motor',
    '742': 'EPS',
    '752': 'Airbag',
    '745': 'Painel',
    '744': 'ArCondicionado',
    '740': 'AbsEsp',
    '74D': 'USM',
  };

  /// Endereco de resposta (rx) esperado para cada endereco de envio -
  /// usado so para conferir que quem chamou configurou o filtro (ATCRA)
  /// certo antes de pedir algo, como um ELM327 de verdade exigiria.
  static const Map<String, String> _rxByTxAddress = {
    '7E0': '7E8',
    '742': '762',
    '752': '772',
    '745': '765',
    '744': '764',
    '740': '760',
    '74D': '76D',
  };

  static const int _dropAfterCommands = 30;

  @override
  Future<void> close() async {}

  @override
  Future<String> sendRaw(String command, {Duration timeout = const Duration(seconds: 2)}) async {
    _commandCount++;
    await Future<void>.delayed(const Duration(milliseconds: 15));

    if (scenario == SimulatorScenario.quedaDeConexao && _commandCount > _dropAfterCommands) {
      throw ConnectionLostException('Conexao Bluetooth caiu (simulado).');
    }

    final upper = command.toUpperCase().trim();
    if (upper.isEmpty) {
      // Linha vazia: usada pelo driver para "ler de novo" apos um 78
      // (resposta pendente). Devolve o que estiver pendente - aqui nunca
      // ha pendente real agendado, entao devolve NO DATA.
      return 'NO DATA\r\r>';
    }

    if (upper.startsWith('AT')) {
      return _handleAt(upper);
    }

    return _handleHexRequest(upper);
  }

  static const String _ok = 'OK\r\r>';
  static const String _unsupported = '?\r\r>';

  String _handleAt(String cmd) {
    if (cmd == 'ATZ' || cmd == 'ATI') return 'ELM327 v1.5\r\r>';
    if (cmd == 'AT@1') return 'OBD Advanced\r\r>';
    if (cmd == 'ATRV') return '12.6V\r\r>';
    if (cmd == 'ATDP') return 'AUTO, ISO 15765-4 (CAN 11/500)\r\r>';

    if (cmd.startsWith('ATSH')) {
      _tx = cmd.substring(4);
      return _ok;
    }
    if (cmd.startsWith('ATCRA')) {
      _rx = cmd.substring(5);
      return _ok;
    }

    if (scenario == SimulatorScenario.cloneComLimitacoes) {
      const rejectedByClone = {'ATCFC1', 'ATFCSM1', 'ATAL'};
      if (rejectedByClone.contains(cmd)) return _unsupported;
    }

    return _ok;
  }

  String _handleHexRequest(String hexUpper) {
    final ecuId = _tx == null ? null : _ecuByTxAddress[_tx];

    if (ecuId == null) {
      return 'UNABLE TO CONNECT\r\r>';
    }

    if (_rx != _rxByTxAddress[_tx]) {
      // Filtro de resposta (ATCRA) nao foi configurado para este tx -
      // um ELM327 de verdade nao devolveria nada util nesse caso.
      return 'NO DATA\r\r>';
    }

    if (ecuId == 'Painel' && scenario == SimulatorScenario.painelNaoResponde) {
      return ''; // sem resposta nenhuma, em qualquer pedido
    }

    if (hexUpper == '10C0') {
      return '50C0\r\r>';
    }

    if (hexUpper == '2180') {
      // Identificacao de exemplo (bytes inventados para o simulador, bem
      // marcados como tal - nunca sao enviados ao carro de verdade).
      return '6180${'00' * 10}\r\r>';
    }

    if (hexUpper == '17FF00') {
      return _readDtcResponse(ecuId);
    }

    if (hexUpper == '14FF00') {
      return '54FF00\r\r>'; // ClearDiagnosticInformation - positiva
    }

    if (hexUpper == '310100' && ecuId == 'EPS') {
      // SRBLID - Angle Calibration (execucao). Status 2 = "Routine
      // terminated OK".
      return '710102\r\r>';
    }

    if (hexUpper == '310101' && ecuId == 'EPS') {
      // SRBLID - Calibration Status (consulta).
      return '710102\r\r>';
    }

    if (hexUpper == '11FF' && ecuId == 'Motor') {
      // ECUReset - Reinit des Apprentissages. Status 0 = ok.
      return '5100\r\r>';
    }

    if (hexUpper == '2101' && ecuId == 'EPS') {
      return '${bytesToHex([
        0x61,
        0x01, 0x0C, 0x00, // LID + Voltage = 12.0V
        0x0F, // Torque = 1.5 N.m
        0x00, 0x32, // Angle = 5.0 graus
        0x00, 0x00, // Velocity steering = 0
        0x05, // Power assistance = 5A
        0x05, // Consigned power = 5A
        0x0F, // Consigned torque = 1.5 N.m
        0x23, // EPAS temperature = 35C
        0x00, // Derating level = 0%
        0x00, 0x00, // Vehicle speed = 0
        0x38, // fault=0, engine=2 (girando), calib=3 (calibrado), reverse=0
      ])}\r\r>';
    }

    if (hexUpper == '21A0' && ecuId == 'Motor') {
      return '${bytesToHex([
        0x61,
        0xA0, // LID
        188, // tensao bateria -> 14.0V
        0x00,
        104, // temp ar -> 25C
        0x3A, 0x98, // pressao coletor
        27, // depressao altimetrica
        0x03, 0x20, // regime motor = 800 rpm
        0x03, 0x20, // regime consigna ralenti = 800 rpm
        0x00, // correcao regime ralenti
        0x00, // velocidade veiculo = 0 (parado)
        0x00,
        0x3A, 0x98, // pressao sobrealimentacao
        90, // avanco ignicao
        0x00, // correcao avanco deteccao
        0x00, // comando wastegate
        0x00, // pressao climatizacao
        0x01, 0xA0, // temp agua = 90C
        0x00, // pwm eletrovalvula
        0x00, 0x00, // campo nao decodificado
        0x00, 0x00, // correcao adaptativa combustivel exotico
      ])}\r\r>';
    }

    if (hexUpper == '21A7' && ecuId == 'Motor') {
      // Byte 23 (indice 21): bit0=1 (com alcool), bit2=1 (aprendizado ja
      // concluido) -> 0x05. minbytes=23 -> 22 bytes de dado (indice 0-21).
      return _buildFrame(0x61, 22, const {21: 0x05}, lid: 0xA7);
    }

    if (hexUpper == '1200040000' && ecuId == 'Motor') {
      // Trame de contexte 1: 3 ocorrencias, 100km desde a memorizacao, 1
      // reset com motor girando, 2 resets a quente, DTC = P0120.
      // indice (= firstbyte-2): 2-3 apparitions, 4-5 km, 6-7 resets
      // girando, 8-9 resets a quente, 11-12 DTC. Total 13 bytes de dado.
      return _buildFrame(0x52, 13, {
        3: 0x03, // apparitions = 3
        5: 0x64, // km = 100
        7: 0x01, // resets com motor girando = 1
        9: 0x02, // resets a quente = 2
        11: 0x01, 12: 0x20, // DTC = P0120
      });
    }

    if ((hexUpper == '1201040000' || hexUpper == '1202040000' || hexUpper == '1203040000') && ecuId == 'Motor') {
      // Snapshot do motor (agora/-512ms/-1024ms) - mesmos valores de
      // exemplo nos 3, associados ao DTC P0120. Indices conforme
      // kMotorContextSnapshotFields (firstbyte-2). Total 26 bytes de dado.
      return _buildFrame(0x52, 26, {
        4: 104, // temperatura da agua = 25C
        5: 104, // temperatura do ar = 25C
        6: 188, // tensao da bateria = 14.016V
        7: 25, // rotacao = 800 rpm
        13: 90, // avanco cartografico = 10.125 graus
        14: 90, // avanco aplicado = 10.125 graus
        24: 0x01, 25: 0x20, // DTC = P0120
      });
    }

    if (hexUpper == '2102' && ecuId == 'Airbag') {
      // Synthese etat UCE: tudo zerado = sem crash, sem falhas.
      return _buildFrame(0x61, 23, const {}, lid: 0x02);
    }

    if ((hexUpper == '21A2' || hexUpper == '21A3') && ecuId == 'Airbag') {
      // Telegrama de crash: tudo zerado = nenhum crash registrado.
      final lid = hexUpper == '21A2' ? 0xA2 : 0xA3;
      return _buildFrame(0x61, 49, const {}, lid: lid);
    }

    if (hexUpper == '2104' && ecuId == 'AbsEsp') {
      // SpeedsFrame: carro parado, todas as rodas a 0 km/h.
      return _buildFrame(0x61, 11, const {}, lid: 0x04);
    }

    if (hexUpper == '2106' && ecuId == 'AbsEsp') {
      // SystemStatusFrame: 14.0V, pedal solto, ABS e EBV disponiveis,
      // MSR e ESP disponiveis, botao ESP solto.
      return _buildFrame(0x61, 3, const {1: 175, 2: 0x7C}, lid: 0x06);
    }

    if (hexUpper == '2107' && ecuId == 'AbsEsp') {
      // VehicleDynamicFrame: parado e reto (o "zero" fisico destes
      // campos com offset nao e o byte 0x00 - ver formulas em
      // abs_esp_live_frame.dart).
      return _buildFrame(0x61, 8, const {1: 0x7F, 2: 0xFF, 3: 0xC8, 4: 0x7F, 5: 0xFF, 6: 0x7F, 7: 0xFF}, lid: 0x07);
    }

    if (hexUpper == '2101' && ecuId == 'AbsEsp') {
      // VehicleConfiguration: variante 7 = Moteur K4M / Boite BVM.
      return _buildFrame(0x61, 2, const {1: 7}, lid: 0x01);
    }

    if (hexUpper == '21C0' && ecuId == 'ArCondicionado') {
      // Config: carroceria J84, com sonda de evaporador.
      return _buildFrame(0x61, 6, const {2: 1, 5: 1}, lid: 0xC0);
    }

    if (hexUpper == '21C1' && ecuId == 'ArCondicionado') {
      // Info 1: ~24C externa, ~25C agua/evaporador/interna, bateria ~14V.
      return _buildFrame(0x61, 12, const {2: 64, 4: 104, 6: 130, 7: 130, 8: 100, 10: 179}, lid: 0xC1);
    }

    if (hexUpper == '21C2' && ecuId == 'ArCondicionado') {
      // Info 2: parado, AC desligado, veletas no meio.
      return _buildFrame(0x61, 21, const {14: 104, 16: 128, 17: 128}, lid: 0xC2);
    }

    return 'NO DATA\r\r>';
  }

  /// Monta uma resposta positiva `sidPositivo` + [dataLength] bytes de
  /// dado (todos zero, exceto [overrides] e, se passado, [lid] no
  /// indice 0 - o identificador local ecoado que a maioria dos pedidos
  /// `0x21` devolve como primeiro byte de dado).
  String _buildFrame(int sidPositivo, int dataLength, Map<int, int> overrides, {int? lid}) {
    final data = List<int>.filled(dataLength, 0);
    if (lid != null) data[0] = lid;
    overrides.forEach((index, value) => data[index] = value);
    return '${bytesToHex([sidPositivo, ...data])}\r\r>';
  }

  String _readDtcResponse(String ecuId) {
    if (ecuId == 'EPS' && scenario == SimulatorScenario.cloneComLimitacoes) {
      // Reproduz o problema relatado pelo usuario com o adaptador real.
      return 'WRONG RESPONSE\r\r>';
    }

    final codes = _knownCodesByEcu[ecuId] ?? const [];
    if (codes.isEmpty) {
      return '57 00\r\r>'; // servico 0x17 + 0 falhas
    }

    final buffer = StringBuffer('57');
    buffer.write(codes.length.toRadixString(16).padLeft(2, '0').toUpperCase());
    for (final code in codes) {
      final (high, low) = code.toBytes();
      buffer.write(high.toRadixString(16).padLeft(2, '0').toUpperCase());
      buffer.write(low.toRadixString(16).padLeft(2, '0').toUpperCase());
      buffer.write('08'); // byte de status de exemplo (falha confirmada)
    }
    buffer.write('\r\r>');
    return buffer.toString();
  }

  static final Map<String, List<DtcCode>> _knownCodesByEcu = {
    'Motor': [
      DtcCode.fromDigits(DtcSystem.powertrain, 0, 1, 2, 0), // P0120
      DtcCode.fromDigits(DtcSystem.powertrain, 0, 6, 3, 8), // P0638
      DtcCode.fromDigits(DtcSystem.powertrain, 0, 5, 3, 0), // P0530
      DtcCode.fromDigits(DtcSystem.powertrain, 0, 4, 6, 0), // P0460
      DtcCode.fromDigits(DtcSystem.powertrain, 0, 5, 0, 0), // P0500
    ],
    'Painel': [DtcCode.fromRawHex('9402')], // B1402
    'EPS': [DtcCode.fromRawHex('5602')], // C1602
  };
}
