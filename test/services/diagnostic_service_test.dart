import 'dart:convert';
import 'dart:io';

import 'package:ddl4megane/catalog/catalog.dart';
import 'package:ddl4megane/connection/connection_exceptions.dart';
import 'package:ddl4megane/connection/simulator/simulator_scenario.dart';
import 'package:ddl4megane/connection/simulator/simulator_transport.dart';
import 'package:ddl4megane/logging/exchange_log.dart';
import 'package:ddl4megane/services/diagnostic_models.dart';
import 'package:ddl4megane/services/diagnostic_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_protocol/obd_protocol.dart';

Catalog _loadCatalog() {
  final text = File('assets/catalogo/x84_megane2.json').readAsStringSync();
  return Catalog.fromJson(jsonDecode(text) as Map<String, dynamic>);
}

/// Encaminha tudo para [inner], so guardando cada comando enviado - usado
/// pra provar que a sessao nao e reaberta sem necessidade.
class _CommandRecordingTransport implements ObdTransport {
  _CommandRecordingTransport(this.inner);

  final ObdTransport inner;
  final List<String> sent = [];

  @override
  Future<String> sendRaw(String command, {Duration timeout = const Duration(seconds: 2)}) {
    sent.add(command);
    return inner.sendRaw(command, timeout: timeout);
  }

  @override
  Future<void> close() => inner.close();
}

/// Simula uma conexao que cai de verdade: toda chamada depois de
/// [failAfter] comandos lanca uma excecao (igual a porta serial faria se
/// o Bluetooth sumisse no meio de uma escrita).
class _ThrowingTransport implements ObdTransport {
  _ThrowingTransport(this.inner, {required this.failAfter});

  final ObdTransport inner;
  int failAfter;
  int _count = 0;

  @override
  Future<String> sendRaw(String command, {Duration timeout = const Duration(seconds: 2)}) async {
    _count++;
    if (_count > failAfter) {
      throw ConnectionLostException('Conexao caiu (simulado no teste).');
    }
    return inner.sendRaw(command, timeout: timeout);
  }

  @override
  Future<void> close() => inner.close();
}

/// Simula uma central que responde com algo que o programa nao
/// reconhece (ex: "WRONG RESPONSE") assim que o tx configurado bate com
/// [txAlvo] - usado pra provar que esse texto bruto fica gravado no log,
/// e nao so "sem resposta".
class _UnrecognizedResponseTransport implements ObdTransport {
  _UnrecognizedResponseTransport(this.inner, {required this.txAlvo, this.textoBruto = 'WRONG RESPONSE'});

  final ObdTransport inner;
  final String txAlvo;
  final String textoBruto;
  String? _tx;

  @override
  Future<String> sendRaw(String command, {Duration timeout = const Duration(seconds: 2)}) async {
    final upper = command.toUpperCase();
    if (upper.startsWith('ATSH')) _tx = upper.substring(4);
    final ehPedidoDeDado = !upper.startsWith('AT');
    if (_tx == txAlvo && ehPedidoDeDado) {
      return '$textoBruto\r\r>';
    }
    return inner.sendRaw(command, timeout: timeout);
  }

  @override
  Future<void> close() => inner.close();
}

void main() {
  final catalog = _loadCatalog();

  DiagnosticService buildService(SimulatorScenario scenario) {
    final driver = Elm327Driver(SimulatorTransport(scenario: scenario));
    return DiagnosticService(driver: driver, catalog: catalog, log: ExchangeLog());
  }

  group('sessao completa com o simulador (sem carro)', () {
    test('identifica as 5 centrais e le os codigos do motor/painel/direcao', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      await service.initializeAdapter();

      final idResults = await service.identifyEcus();
      expect(idResults, hasLength(7));
      expect(idResults.every((r) => r.respondeu), isTrue);

      final motor = idResults.firstWhere((r) => r.central.id == 'Motor');
      final dtc = await service.readDtc(motor.central);
      expect(dtc.sucesso, isTrue);
      expect(dtc.findings.map((f) => f.entry.code.code).toSet(), {
        'P0120',
        'P0638',
        'P0530',
        'P0460',
        'P0500',
      });
      // Cada achado tem a descricao do catalogo (fonte: Manual Renault S3000).
      for (final finding in dtc.findings) {
        expect(finding.catalogo, isNotNull);
        expect(finding.catalogo!.fonte, 'Manual Renault S3000');
      }

      final painel = idResults.firstWhere((r) => r.central.id == 'Painel');
      final dtcPainel = await service.readDtc(painel.central);
      expect(dtcPainel.findings.single.entry.code.code, 'B1402');
      expect(dtcPainel.findings.single.catalogo!.descricao, contains('boia do tanque'));
    });

    test('o registro acumula uma linha por comando', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      await service.initializeAdapter();
      await service.testAdapter();
      expect(service.log.entries, isNotEmpty);
      expect(service.log.exportAsText(), contains('ATZ'));
    });
  });

  group('cenario com uma central sem resposta', () {
    test('painel fica sem velocidade, as outras continuam', () async {
      final service = buildService(SimulatorScenario.painelNaoResponde);
      final idResults = await service.identifyEcus();

      final painel = idResults.firstWhere((r) => r.central.id == 'Painel');
      expect(painel.respondeu, isFalse);

      final outras = idResults.where((r) => r.central.id != 'Painel');
      expect(outras.every((r) => r.respondeu), isTrue);
    });
  });

  group('cenario clone com limitacoes (reproduz o problema real)', () {
    test('leitura da direcao falha com mensagem, sem travar o app', () async {
      final service = buildService(SimulatorScenario.cloneComLimitacoes);
      await service.identifyEcus();
      final eps = catalog.buscarCentral('EPS')!;
      final dtc = await service.readDtc(eps);
      expect(dtc.sucesso, isFalse);
      expect(dtc.erro, isNotNull);
      expect(dtc.rawResponse, contains('WRONG RESPONSE'));
    });
  });

  group('ultimosResultadosPorCentral (achados por modulo, para a tela de Relatorio)', () {
    test('comeca vazio e acumula um resultado por central lida', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      expect(service.ultimosResultadosPorCentral, isEmpty);

      final motor = catalog.buscarCentral('Motor')!;
      await service.readDtc(motor);
      expect(service.ultimosResultadosPorCentral.keys, ['Motor']);
      expect(service.ultimosResultadosPorCentral['Motor']!.findings, isNotEmpty);

      final painel = catalog.buscarCentral('Painel')!;
      await service.readDtc(painel);
      expect(service.ultimosResultadosPorCentral.keys, containsAll(['Motor', 'Painel']));
    });

    test('guarda tambem o resultado de erro quando a leitura falha', () async {
      final service = buildService(SimulatorScenario.cloneComLimitacoes);
      final eps = catalog.buscarCentral('EPS')!;
      await service.readDtc(eps);
      expect(service.ultimosResultadosPorCentral['EPS']!.sucesso, isFalse);
    });

    test('um novo readDtc substitui o resultado anterior da mesma central', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final motor = catalog.buscarCentral('Motor')!;
      await service.readDtc(motor);
      await service.readDtc(motor);
      expect(service.ultimosResultadosPorCentral.length, 1);
    });
  });

  group('apagar codigos', () {
    test('apaga os codigos do motor com sucesso pelo simulador', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.eraseDtc(catalog.buscarCentral('Motor')!);
      expect(result.sucesso, isTrue, reason: result.erro);
      expect(result.rawResponse, contains('54FF00'));
    });
  });

  group('calibracao da EPS', () {
    test('executa a calibracao e consulta o status, ambos terminando OK no simulador', () async {
      final service = buildService(SimulatorScenario.tudoNormal);

      final executar = await service.calibrateEpsAngle();
      expect(executar.sucesso, isTrue, reason: executar.erro);
      expect(executar.status, EpsRoutineStatus.terminadaOk);

      final consultar = await service.checkEpsCalibrationStatus();
      expect(consultar.sucesso, isTrue, reason: consultar.erro);
      expect(consultar.status, EpsRoutineStatus.terminadaOk);
    });

    test('nao reabre a sessao entre calibrar e consultar (correcao do bug relatado no carro real)', () async {
      final transport = _CommandRecordingTransport(SimulatorTransport());
      final service = DiagnosticService(driver: Elm327Driver(transport), catalog: catalog, log: ExchangeLog());

      await service.calibrateEpsAngle();
      final comandosAposCalibrar = transport.sent.length;

      await service.checkEpsCalibrationStatus();
      final comandosSoDaConsulta = transport.sent.skip(comandosAposCalibrar).toList();

      // So devia ter ido o pedido "310101" em si - nada de ATSP/ATSH/ATCRA/10C0
      // de novo, porque a sessao da EPS ainda estava valida.
      expect(comandosSoDaConsulta, ['310101']);
    });
  });

  group('dados ao vivo', () {
    test('quadro da EPS vem decodificado, incluindo status de calibracao', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readEpsLiveFrame();
      expect(result.sucesso, isTrue, reason: result.erro);

      final calibracao = result.leituras.firstWhere((l) => l.field.nome == 'Status de calibracao');
      expect(calibracao.valorCategorico, 'Calibrado e inicializado');

      final angulo = result.leituras.firstWhere((l) => l.field.nome == 'Angulo do sensor');
      expect(angulo.valorNumerico, closeTo(5.0, 0.001));
    });

    test('quadro do motor vem decodificado', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readMotorLiveFrame();
      expect(result.sucesso, isTrue, reason: result.erro);

      final rpm = result.leituras.firstWhere((l) => l.field.nome == 'Rotacao do motor');
      expect(rpm.valorNumerico, closeTo(800.0, 0.001));

      final tempAgua = result.leituras.firstWhere((l) => l.field.nome == 'Temperatura do liquido de arrefecimento');
      expect(tempAgua.valorNumerico, closeTo(90.0, 0.001));
    });

    test('status flex-fuel do motor', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readMotorFlexStatus();
      expect(result.sucesso, isTrue, reason: result.erro);
      final concluido = result.leituras.firstWhere((l) => l.field.nome == 'Aprendizado do teor de alcool ja concluido');
      expect(concluido.valorCategorico, 'Sim');
    });

    test('resumo de status do airbag', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readAirbagStatusSummary();
      expect(result.sucesso, isTrue, reason: result.erro);
      final crash = result.leituras.firstWhere((l) => l.field.nome == 'Crash detectado');
      expect(crash.valorCategorico, 'Nao');
    });

    test('telegrama de crash do airbag (sem crash registrado)', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readAirbagCrashTelegram(numero: 1);
      expect(result.sucesso, isTrue, reason: result.erro);
      final crash = result.leituras.firstWhere((l) => l.field.nome == 'Crash detectado (antes deste registro)');
      expect(crash.valorCategorico, 'Nao');
    });

    test('velocidade das rodas (ABS/ESP)', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readAbsEspSpeeds();
      expect(result.sucesso, isTrue, reason: result.erro);
      expect(result.leituras.every((l) => l.valorNumerico == 0.0), isTrue);
    });

    test('status do ABS/ESP: tensao e disponibilidade', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readAbsEspSystemStatus();
      expect(result.sucesso, isTrue, reason: result.erro);
      final tensao = result.leituras.firstWhere((l) => l.field.nome == 'Tensao de alimentacao');
      expect(tensao.valorNumerico, closeTo(14.0, 0.001));
      final esp = result.leituras.firstWhere((l) => l.field.nome == 'Estado ESP (so ESP)');
      expect(esp.valorCategorico, 'Disponivel');
    });

    test('dinamica do ESP: angulo do volante reto', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readEspDynamics();
      expect(result.sucesso, isTrue, reason: result.erro);
      final angulo = result.leituras.firstWhere((l) => l.field.nome == 'Angulo do volante');
      expect(angulo.valorNumerico, closeTo(0.0, 0.001));
    });

    test('variante do veiculo no ABS/ESP confirma motor K4M', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.readAbsEspVehicleVariant();
      expect(result.sucesso, isTrue, reason: result.erro);
      expect(result.leituras.single.valorCategorico, contains('K4M'));
    });

    test('configuracao e dados ao vivo do ar-condicionado', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final config = await service.readAcConfig();
      expect(config.sucesso, isTrue, reason: config.erro);

      final info1 = await service.readAcInfo1();
      expect(info1.sucesso, isTrue, reason: info1.erro);
      final tempExternaAc = info1.leituras.firstWhere((l) => l.field.nome == 'Temperatura externa');
      expect(tempExternaAc.valorNumerico, closeTo(24.0, 0.001));

      final info2 = await service.readAcInfo2();
      expect(info2.sucesso, isTrue, reason: info2.erro);
      final compressor = info2.leituras.firstWhere((l) => l.field.nome == 'Compressor');
      expect(compressor.valorCategorico, 'Desligado');
    });

    test('contexto da falha do motor (contadores + snapshot) traz o DTC associado', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final contadores = await service.readMotorContextCounters();
      expect(contadores.sucesso, isTrue, reason: contadores.erro);
      expect(contadores.codigoFalha?.code, 'P0120');

      final snapshot = await service.readMotorContextSnapshot(MotorContextSnapshotMoment.agora);
      expect(snapshot.sucesso, isTrue, reason: snapshot.erro);
      expect(snapshot.codigoFalha?.code, 'P0120');
      final rpm = snapshot.leituras.firstWhere((l) => l.field.nome == 'Rotacao do motor');
      expect(rpm.valorNumerico, closeTo(800.0, 0.001));
    });
  });

  group('conexao cai de verdade no meio (bug real relatado pelo usuario)', () {
    test('identifyEcus nao propaga excecao - central com erro so fica sem resposta', () async {
      // Cada central gasta 4 comandos para conectar (ATSP/ATSH/ATCRA/
      // sessao) - deixa o motor (as 4 primeiras) conectar e trava a
      // conexao bem no meio da tentativa da EPS (5a-8a chamada).
      final transport = _ThrowingTransport(SimulatorTransport(), failAfter: 7);
      final service = DiagnosticService(driver: Elm327Driver(transport), catalog: catalog, log: ExchangeLog());

      final results = await service.identifyEcus();
      expect(results, hasLength(7));
      // O motor conectou antes do limite; as centrais depois (EPS em
      // diante) nao - mas a lista inteira e devolvida, sem lancar excecao.
      expect(results.any((r) => r.respondeu), isTrue);
      expect(results.any((r) => !r.respondeu), isTrue);
    });

    test('readDtc nao propaga excecao quando a conexao cai - devolve erro', () async {
      final transport = _ThrowingTransport(SimulatorTransport(), failAfter: 0);
      final service = DiagnosticService(driver: Elm327Driver(transport), catalog: catalog, log: ExchangeLog());

      final result = await service.readDtc(catalog.buscarCentral('Motor')!);
      expect(result.sucesso, isFalse);
      expect(result.erro, contains('Erro de conexao'));
    });

    test('depois de um erro de conexao, a proxima chamada tenta reconectar do zero', () async {
      // Sem throwing depois da primeira falha - simula a conexao
      // "voltando" (ex: usuario reconectou o Bluetooth).
      final simulador = SimulatorTransport();
      final transport = _ThrowingTransport(simulador, failAfter: 0);
      final service = DiagnosticService(driver: Elm327Driver(transport), catalog: catalog, log: ExchangeLog());

      final falha = await service.readDtc(catalog.buscarCentral('Motor')!);
      expect(falha.sucesso, isFalse);

      // "Reconecta": agora deixa passar.
      transport.failAfter = 999;
      final sucesso = await service.readDtc(catalog.buscarCentral('Motor')!);
      expect(sucesso.sucesso, isTrue, reason: sucesso.erro);
    });
  });

  group('resposta bruta vai pro log mesmo quando o programa nao a reconhece', () {
    test('identifyEcus grava o texto bruto da central (nao so "sem resposta")', () async {
      final transport = _UnrecognizedResponseTransport(SimulatorTransport(), txAlvo: '7E0');
      final service = DiagnosticService(driver: Elm327Driver(transport), catalog: catalog, log: ExchangeLog());

      final results = await service.identifyEcus();
      final motor = results.firstWhere((r) => r.central.id == 'Motor');
      expect(motor.respondeu, isFalse);

      final entradaMotor = service.log.entries.firstWhere((e) => e.command.startsWith('conectar Motor'));
      expect(entradaMotor.rawResponse, contains('WRONG RESPONSE'));
    });

    test('reconectar (dentro de um pedido normal) tambem grava o texto bruto quando falha', () async {
      final transport = _UnrecognizedResponseTransport(
        SimulatorTransport(),
        txAlvo: '7E0',
        textoBruto: 'GARBLED 7F 21 31',
      );
      final service = DiagnosticService(driver: Elm327Driver(transport), catalog: catalog, log: ExchangeLog());

      final result = await service.readDtc(catalog.buscarCentral('Motor')!);
      expect(result.sucesso, isFalse);
      expect(result.rawResponse, contains('GARBLED 7F 21 31'));

      final entrada = service.log.entries.firstWhere((e) => e.interpretation == 'sem resposta ao reabrir sessao');
      expect(entrada.rawResponse, contains('GARBLED 7F 21 31'));
    });
  });

  group('reset de aprendizados do motor', () {
    test('reseta com sucesso pelo simulador', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      final result = await service.resetMotorLearnings();
      expect(result.sucesso, isTrue, reason: result.erro);
    });
  });

  group('candidatos experimentais de leitura de DTC do Airbag', () {
    test('passa pela trava e chega ao transporte (simulador nao reconhece, mas nao trava)', () async {
      final service = buildService(SimulatorScenario.tudoNormal);
      for (final c in DiagnosticService.kAirbagDtcReadCandidates) {
        final result = await service.tryAirbagDtcReadCandidate(c.$1);
        expect(result.sucesso, isFalse, reason: 'simulador nao implementa ${c.$1}, so o carro real poderia aceitar');
      }
    });
  });
}
