import 'package:ddl4megane/connection/connection_exceptions.dart';
import 'package:ddl4megane/connection/simulator/simulator_scenario.dart';
import 'package:ddl4megane/connection/simulator/simulator_transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_protocol/obd_protocol.dart';

void main() {
  group('cenario tudoNormal', () {
    test('conecta ao motor e le os 5 codigos conhecidos', () async {
      final driver = Elm327Driver(SimulatorTransport());
      await driver.resetAndBasicInit();

      final speed = await driver.connectToCanEcu(txId: '7E0', rxId: '7E8');
      expect(speed, CanBusSpeed.kbps500);

      final result = await driver.sendKwpRequest(hexToBytes('17FF00'));
      expect(result, isA<ObdExchangeOk>());
      final positive = (result as ObdExchangeOk).kwp as KwpPositiveResponse;
      final entries = parseReadDtcResponseData(positive.data);
      expect(entries.map((e) => e.code.code).toSet(), {
        'P0120',
        'P0638',
        'P0530',
        'P0460',
        'P0500',
      });
    });

    test('ar-condicionado sem falhas devolve lista vazia', () async {
      final driver = Elm327Driver(SimulatorTransport());
      await driver.connectToCanEcu(txId: '744', rxId: '764');
      final result = await driver.sendKwpRequest(hexToBytes('17FF00'));
      final positive = (result as ObdExchangeOk).kwp as KwpPositiveResponse;
      expect(parseReadDtcResponseData(positive.data), isEmpty);
    });
  });

  group('cenario painelNaoResponde', () {
    test('painel nao conecta em nenhuma velocidade, sem travar', () async {
      final driver = Elm327Driver(
        SimulatorTransport(scenario: SimulatorScenario.painelNaoResponde),
      );
      final speed = await driver.connectToCanEcu(txId: '745', rxId: '765');
      expect(speed, isNull);
    });

    test('outra central continua respondendo normalmente', () async {
      final driver = Elm327Driver(
        SimulatorTransport(scenario: SimulatorScenario.painelNaoResponde),
      );
      final speed = await driver.connectToCanEcu(txId: '7E0', rxId: '7E8');
      expect(speed, CanBusSpeed.kbps500);
    });
  });

  group('cenario cloneComLimitacoes', () {
    test('adaptador recusa alguns comandos AT avancados', () async {
      final driver = Elm327Driver(
        SimulatorTransport(scenario: SimulatorScenario.cloneComLimitacoes),
      );
      final results = await driver.testAdapter(commands: const [
        AtCommand('ATCFC1', AtCommandCategory.controleDeFluxo, 'teste'),
        AtCommand('ATE0', AtCommandCategory.formatoResposta, 'teste'),
      ]);
      expect(results[0].outcome, AtCommandOutcome.rejected);
      expect(results[1].outcome, AtCommandOutcome.accepted);
    });

    test('direcao devolve erro nao reconhecido (reproduz WRONG RESPONSE)', () async {
      final driver = Elm327Driver(
        SimulatorTransport(scenario: SimulatorScenario.cloneComLimitacoes),
      );
      await driver.connectToCanEcu(txId: '742', rxId: '762');
      final result = await driver.sendKwpRequest(hexToBytes('17FF00'));
      expect(result, isA<ObdExchangeTransportError>());
    });
  });

  group('cenario quedaDeConexao', () {
    test('lanca ConnectionLostException apos varios comandos', () async {
      final transport = SimulatorTransport(scenario: SimulatorScenario.quedaDeConexao);
      for (var i = 0; i < 30; i++) {
        await transport.sendRaw('ATE0');
      }
      await expectLater(
        () => transport.sendRaw('ATE0'),
        throwsA(isA<ConnectionLostException>()),
      );
    });
  });
}
